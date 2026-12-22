#!/usr/bin/env python3
"""Wallpaper carousel - GTK3 layer-shell picker.

Three previews: previous / current / next. Left/Right (or clicking a side
image) moves with a short fade, Enter or Set applies by running theme.sh,
Esc closes. Buttons: add wallpapers, remove all (to trash, with a confirm
click).

Colors come from the matugen-generated rofi palette, so it follows the
wallpaper like everything else.
"""

import fcntl
import glob
import os
import re
import shutil
import subprocess
import sys

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GdkPixbuf", "2.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GdkPixbuf, GLib, Gtk, GtkLayerShell

HOME = os.path.expanduser("~")
WALL_DIR = os.path.join(HOME, "wallpapers")
THEME_SH = os.path.join(HOME, ".config/hypr/theme.sh")
PALETTE = os.path.join(HOME, ".config/rofi/themes/palette.rasi")
LOCK = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "wallpaper-carousel.lock")
EXTS = ("*.jpg", "*.jpeg", "*.png", "*.webp")

COLLECTIONS = (os.path.join(HOME, "wallpaper"), WALL_DIR)

CENTER_W, CENTER_H = 480, 270
SIDE_W, SIDE_H = 220, 124
SIDE_OPACITY = 0.45
MAX_CACHE = 60


def load_palette():
    colors = {
        "base": "#111318",
        "text": "#e1e2e9",
        "blue": "#a8c8ff",
        "surface0": "#1d2024",
        "overlay0": "#8e9099",
        "red": "#ffb4ab",
    }
    try:
        text = open(PALETTE).read()
    except OSError:
        return colors
    for key in list(colors):
        m = re.search(r"\b%s:\s*#([0-9a-fA-F]{6})" % key, text)
        if m:
            colors[key] = "#" + m.group(1)
    return colors


def list_wallpapers():
    files = []
    for root in (os.path.join(HOME, "wallpaper"), WALL_DIR,
                 os.path.join(HOME, "Pictures")):
        for ext in EXTS:
            files.extend(glob.glob(os.path.join(root, ext)))
    files = sorted(set(files))
    if not files and os.path.exists(os.path.join(HOME, "wallpaper.jpg")):
        files = [os.path.join(HOME, "wallpaper.jpg")]
    return files


def load_pixbuf(path, w, h):
    """Decode straight to the preview size instead of decoding 4K then scaling."""
    try:
        loader = GdkPixbuf.PixbufLoader()

        def on_size_prepared(_loader, width, height):
            scale = min(w / width, h / height, 1.0)
            _loader.set_size(max(1, round(width * scale)), max(1, round(height * scale)))

        loader.connect("size-prepared", on_size_prepared)
        with open(path, "rb") as handle:
            loader.write(handle.read())
        loader.close()
        return loader.get_pixbuf()
    except Exception:
        return None


class Carousel(Gtk.Window):
    def __init__(self):
        super().__init__(type=Gtk.WindowType.TOPLEVEL)
        self.colors = load_palette()
        self.files = list_wallpapers()
        self.index = 0
        self._cache = {}
        self._anim = {}

        GtkLayerShell.init_for_window(self)
        GtkLayerShell.set_namespace(self, "wallpaper-carousel")
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.OVERLAY)
        GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.EXCLUSIVE)
        for edge in (GtkLayerShell.Edge.TOP, GtkLayerShell.Edge.LEFT,
                     GtkLayerShell.Edge.RIGHT, GtkLayerShell.Edge.BOTTOM):
            GtkLayerShell.set_anchor(self, edge, True)

        self.set_app_paintable(True)
        self.set_events(Gdk.EventMask.KEY_PRESS_MASK)
        self.connect("key-press-event", self.on_key)
        self._load_css()
        self._build()
        self._refresh(animate=False)

    # ---------------------------------------------------------------- UI
    def _load_css(self):
        c = self.colors
        css = """
        window { background-color: transparent; }
        #card {
            background-color: %(base)s;
            border: 2px solid %(surface0)s;
            border-radius: 26px;
            padding: 20px 24px;
        }
        #title { font-family: "Dancing Script"; font-size: 36px; color: %(text)s; }
        #counter { font-size: 12px; color: %(overlay0)s; }
        button {
            background-color: %(surface0)s;
            color: %(text)s;
            border: none;
            border-radius: 999px;
            padding: 8px 18px;
            font-family: "JetBrainsMono Nerd Font";
            font-size: 12px;
        }
        button:hover { background-color: %(blue)s; color: %(base)s; }
        #esc { padding: 6px 14px; }
        #remove:hover { background-color: %(red)s; color: %(base)s; }
        #hint { font-size: 11px; color: %(overlay0)s; }
        """ % c
        provider = Gtk.CssProvider()
        provider.load_from_data(css.encode())
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

    def _build(self):
        card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        card.set_name("card")
        card.set_halign(Gtk.Align.CENTER)
        card.set_valign(Gtk.Align.CENTER)
        self.add(card)

        # header
        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        title = Gtk.Label(label="Wallpaper")
        title.set_name("title")
        header.pack_start(title, False, False, 0)
        self.counter = Gtk.Label()
        self.counter.set_name("counter")
        self.counter.set_valign(Gtk.Align.END)
        header.pack_start(self.counter, False, False, 4)
        esc = Gtk.Button(label="ESC")
        esc.set_name("esc")
        esc.connect("clicked", lambda *_: Gtk.main_quit())
        header.pack_end(esc, False, False, 0)
        card.pack_start(header, False, False, 0)

        # carousel
        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=14)
        row.set_valign(Gtk.Align.CENTER)
        self.prev = self._preview(SIDE_W, SIDE_H, SIDE_OPACITY, -1)
        self.cur = self._preview(CENTER_W, CENTER_H, 1.0, 0)
        self.next = self._preview(SIDE_W, SIDE_H, SIDE_OPACITY, +1)
        for box, _ in (self.prev, self.cur, self.next):
            box.set_valign(Gtk.Align.CENTER)
        row.pack_start(self.prev[0], True, False, 0)
        row.pack_start(self.cur[0], False, False, 0)
        row.pack_start(self.next[0], True, False, 0)
        card.pack_start(row, False, False, 0)

        # footer
        footer = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        add = Gtk.Button(label="Add")
        add.connect("clicked", self.on_add)
        remove_current = Gtk.Button(label="Remove current")
        remove_current.set_name("remove")
        remove_current.connect("clicked", self.on_remove_current)
        remove_all = Gtk.Button(label="Remove all")
        remove_all.set_name("remove")
        remove_all.connect("clicked", self.on_remove_all)
        apply_btn = Gtk.Button(label="Set wallpaper")
        apply_btn.connect("clicked", lambda *_: self.on_apply())
        hint = Gtk.Label(label="←/→ browse · Enter set · Esc close")
        hint.set_name("hint")
        footer.pack_start(add, False, False, 0)
        footer.pack_start(remove_current, False, False, 0)
        footer.pack_start(remove_all, False, False, 0)
        footer.pack_start(hint, False, False, 0)
        footer.pack_end(apply_btn, False, False, 0)
        card.pack_start(footer, False, False, 0)

    def _preview(self, w, h, opacity, delta):
        box = Gtk.EventBox()
        img = Gtk.Image()
        img.set_size_request(w, h)
        img.set_valign(Gtk.Align.CENTER)
        box.add(img)
        box.set_opacity(opacity)
        if delta:
            box.connect("button-press-event", self.on_side_click, delta)
        return box, img

    # ------------------------------------------------------------- state
    def _wrap(self, i):
        return i % len(self.files) if self.files else 0

    def _thumb(self, path, w, h):
        """Scaled pixbuf, cached by path+size+mtime (a 4K photo decodes once)."""
        try:
            key = (path, w, h, os.path.getmtime(path))
        except OSError:
            return None
        if key not in self._cache:
            if len(self._cache) >= MAX_CACHE:
                self._cache.clear()
            self._cache[key] = load_pixbuf(path, w, h)
        return self._cache[key]

    def _fade(self, widget, target, steps=8, interval=12):
        """Cheap opacity animation driven by GLib timeouts."""
        if widget in self._anim:
            GLib.source_remove(self._anim.pop(widget))
        start = widget.get_opacity()
        state = {"n": 0}

        def step():
            state["n"] += 1
            frac = state["n"] / steps
            widget.set_opacity(start + (target - start) * frac)
            if state["n"] >= steps:
                self._anim.pop(widget, None)
                return False
            return True

        if abs(start - target) > 0.01:
            self._anim[widget] = GLib.timeout_add(interval, step)

    def _refresh(self, animate=True):
        if not self.files:
            for box, _ in (self.prev, self.cur, self.next):
                box.get_child().clear()
            self.counter.set_text("No wallpapers - use Add")
            return

        self.index = self._wrap(self.index)
        for box, img, idx, size, target in (
            (self.prev[0], self.prev[1], self._wrap(self.index - 1), (SIDE_W, SIDE_H), SIDE_OPACITY),
            (self.cur[0], self.cur[1], self.index, (CENTER_W, CENTER_H), 1.0),
            (self.next[0], self.next[1], self._wrap(self.index + 1), (SIDE_W, SIDE_H), SIDE_OPACITY),
        ):
            pb = self._thumb(self.files[idx], *size)
            if pb:
                img.set_from_pixbuf(pb)
            else:
                img.clear()
            if animate:
                self._fade(box, target)

        self.counter.set_text("%d / %d" % (self.index + 1, len(self.files)))

    # ------------------------------------------------------------ events
    def on_key(self, _widget, event):
        key = event.keyval
        if key == Gdk.KEY_Left:
            self.index -= 1
            self._refresh()
        elif key == Gdk.KEY_Right:
            self.index += 1
            self._refresh()
        elif key in (Gdk.KEY_Return, Gdk.KEY_KP_Enter):
            self.on_apply()
        elif key == Gdk.KEY_Escape:
            Gtk.main_quit()
        return True

    def on_side_click(self, _box, _event, delta):
        self.index += delta
        self._refresh()
        return True

    def on_apply(self):
        if not self.files:
            return
        subprocess.Popen([THEME_SH, self.files[self.index]],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        Gtk.main_quit()

    def on_add(self):
        os.makedirs(WALL_DIR, exist_ok=True)
        dialog = Gtk.FileChooserDialog(
            title="Add wallpapers", transient_for=self,
            action=Gtk.FileChooserAction.OPEN,
            buttons=("Cancel", Gtk.ResponseType.CANCEL,
                     "Add", Gtk.ResponseType.ACCEPT))
        dialog.set_select_multiple(True)
        filt = Gtk.FileFilter()
        filt.set_name("Images")
        for mime in ("image/jpeg", "image/png", "image/webp"):
            filt.add_mime_type(mime)
        dialog.add_filter(filt)
        added = []
        if dialog.run() == Gtk.ResponseType.ACCEPT:
            for path in dialog.get_filenames():
                dest = os.path.join(WALL_DIR, os.path.basename(path))
                if not os.path.exists(dest):
                    try:
                        os.link(path, dest)          # same filesystem: instant
                    except OSError:
                        shutil.copy2(path, dest)     # anything else: copy
                added.append(dest)
        dialog.destroy()
        if added:
            self.files = list_wallpapers()
            if added[0] in self.files:
                self.index = self.files.index(added[0])
            self._refresh()

    def _current_wallpaper(self):
        """The wallpaper last applied, as recorded by theme.sh."""
        try:
            path = open(os.path.join(HOME, ".cache/current-wallpaper")).read().strip()
        except OSError:
            return ""
        if not os.path.isfile(path):
            return ""
        return path if any(path.startswith(d + "/") for d in COLLECTIONS) else ""

    def _reload(self):
        self.files = list_wallpapers()
        self.index = 0
        self._refresh(animate=False)

    def on_remove_current(self):
        current = self._current_wallpaper()
        if current:
            subprocess.run(["gio", "trash", current], check=False)
        else:
            notify = Gtk.MessageDialog(
                transient_for=self, modal=True, message_type=Gtk.MessageType.INFO,
                buttons=Gtk.ButtonsType.OK,
                text="The current wallpaper is not a file in ~/wallpaper or ~/wallpapers.")
            notify.run()
            notify.destroy()
        self._reload()

    def on_remove_all(self):
        current = self._current_wallpaper()
        dialog = Gtk.MessageDialog(
            transient_for=self, modal=True, message_type=Gtk.MessageType.WARNING,
            buttons=Gtk.ButtonsType.OK_CANCEL,
            text="Remove all wallpapers?")
        dialog.format_secondary_text(
            "Every wallpaper in ~/wallpaper and ~/wallpapers goes to the trash"
            + (" except the current one." if current else "."))
        if dialog.run() == Gtk.ResponseType.OK:
            for root in COLLECTIONS:
                for path in glob.glob(os.path.join(root, "*")):
                    if path == current:
                        continue
                    if path.lower().endswith((".jpg", ".jpeg", ".png", ".webp")):
                        subprocess.run(["gio", "trash", path], check=False)
        dialog.destroy()
        self._reload()


def acquire_lock():
    handle = open(LOCK, "w")
    try:
        fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        sys.exit(0)
    return handle


def main():
    lock = acquire_lock()  # noqa: F841 - held for the process lifetime
    win = Carousel()
    win.connect("destroy", Gtk.main_quit)
    win.show_all()
    Gtk.main()


if __name__ == "__main__":
    main()
