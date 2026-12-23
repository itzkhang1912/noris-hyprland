#!/usr/bin/env python3
"""Desktop carousel - GTK3 layer-shell desktop switcher.

Previous / current / next desktop as cards, each previewing the windows on
that desktop. Left/Right browse, Enter switches, Esc closes. Clicking a side
card browses, clicking the center card switches.

Colors come from the matugen rofi palette. Single instance.
"""

import fcntl
import json
import os
import re
import subprocess
import sys

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GLib, Gtk, GtkLayerShell

HOME = os.path.expanduser("~")
PALETTE = os.path.join(HOME, ".config/rofi/themes/palette.rasi")
LOCK = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "desktop-carousel.lock")

CENTER_W, CENTER_H = 360, 260
SIDE_W, SIDE_H = 240, 190
SIDE_OPACITY = 0.45
MAX_TITLES = 6


def load_palette():
    colors = {
        "base": "#131313", "text": "#e2e2e2", "blue": "#ffffff",
        "surface0": "#1f1f1f", "overlay0": "#919191", "red": "#ffb4ab",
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


def hyprctl(*args):
    return subprocess.check_output(["hyprctl", *args], text=True, stderr=subprocess.DEVNULL)


def desktops():
    """[{id, windows: [titles...]}, ...] sorted by desktop number."""
    try:
        spaces = json.loads(hyprctl("workspaces", "-j"))
        clients = json.loads(hyprctl("clients", "-j"))
    except Exception:
        return [{"id": 1, "windows": []}]
    by_ws = {}
    for c in clients:
        by_ws.setdefault(c.get("workspace", {}).get("id", 0), []).append(
            c.get("title") or c.get("class") or "?")
    out = []
    for w in sorted(spaces, key=lambda w: w.get("id", 0)):
        wid = w.get("id", 0)
        if wid < 1:
            continue
        out.append({"id": wid, "windows": by_ws.get(wid, [])})
    return out or [{"id": 1, "windows": []}]


class DesktopCarousel(Gtk.Window):
    def __init__(self):
        super().__init__(type=Gtk.WindowType.TOPLEVEL)
        self.colors = load_palette()
        self.desktops = desktops()
        self.index = 0
        self._card_index = {}
        try:
            active = int(hyprctl("activeworkspace", "-j").split('"id":')[1].split(",")[0])
            for i, d in enumerate(self.desktops):
                if d["id"] == active:
                    self.index = i
                    break
        except Exception:
            pass

        GtkLayerShell.init_for_window(self)
        GtkLayerShell.set_namespace(self, "desktop-carousel")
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

    def _load_css(self):
        c = self.colors
        css = """
        window { background-color: transparent; }
        #card {
            background-color: %(base)s;
            border: 2px solid %(surface0)s;
            border-radius: 26px;
            padding: 18px 22px;
        }
        #title { font-family: "Dancing Script"; font-size: 34px; color: %(text)s; }
        #hint { font-size: 11px; color: %(overlay0)s; }
        button {
            background-color: %(surface0)s; color: %(text)s; border: none;
            border-radius: 999px; padding: 6px 16px; font-size: 12px;
        }
        button:hover { background-color: %(blue)s; color: %(base)s; }
        .card {
            background-color: %(surface0)s;
            border: 2px solid transparent;
            border-radius: 18px;
            padding: 12px;
        }
        .card.current { border-color: %(blue)s; }
        .num { font-family: "Dancing Script"; font-size: 52px; color: %(text)s; }
        .card.current .num { font-size: 72px; color: %(blue)s; }
        .count { font-size: 11px; color: %(overlay0)s; }
        .titles { font-size: 11px; color: %(text)s; }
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

        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        title = Gtk.Label(label="Desktop")
        title.set_name("title")
        header.pack_start(title, False, False, 4)
        esc = Gtk.Button(label="ESC")
        esc.connect("clicked", lambda *_: Gtk.main_quit())
        header.pack_end(esc, False, False, 0)
        card.pack_start(header, False, False, 0)

        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=14)
        row.set_valign(Gtk.Align.CENTER)
        self.prev = self._card(SIDE_W, SIDE_H, SIDE_OPACITY, -1)
        self.cur = self._card(CENTER_W, CENTER_H, 1.0, 0)
        self.next = self._card(SIDE_W, SIDE_H, SIDE_OPACITY, +1)
        for box, _ in (self.prev, self.cur, self.next):
            box.set_valign(Gtk.Align.CENTER)
        row.pack_start(self.prev[0], True, False, 0)
        row.pack_start(self.cur[0], False, False, 0)
        row.pack_start(self.next[0], True, False, 0)
        card.pack_start(row, False, False, 0)

        hint = Gtk.Label(label="←/→ browse · Enter switch · Esc close")
        hint.set_name("hint")
        card.pack_start(hint, False, False, 0)

    def _card(self, w, h, opacity, delta):
        box = Gtk.EventBox()
        inner = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        inner.set_size_request(w, h)
        inner.get_style_context().add_class("card")
        num = Gtk.Label()
        num.get_style_context().add_class("num")
        count = Gtk.Label()
        count.get_style_context().add_class("count")
        titles = Gtk.Label()
        titles.get_style_context().add_class("titles")
        titles.set_line_wrap(True)
        titles.set_max_width_chars(28)
        for widget in (num, count, titles):
            inner.pack_start(widget, False, False, 0)
        box.add(inner)
        box.set_opacity(opacity)
        box.connect("button-press-event", self.on_card_click)
        return box, (num, count, titles, inner)

    def _wrap(self, i):
        return i % len(self.desktops)

    def _refresh(self, animate=True):
        n = len(self.desktops)
        self.index = self._wrap(self.index)

        if n == 1:
            layout = [(self.cur, 0, (CENTER_W, CENTER_H), 1.0)]
            self.prev[0].hide()
            self.next[0].hide()
            self.cur[0].show()
        elif n == 2:
            # Both desktops, lowest on the left, same size.
            layout = [(self.cur, 0, (300, 230), 1.0), (self.next, 1, (300, 230), 1.0)]
            self.prev[0].hide()
            self.cur[0].show()
            self.next[0].show()
        else:
            layout = [
                (self.prev, self._wrap(self.index - 1), (SIDE_W, SIDE_H), SIDE_OPACITY),
                (self.cur, self.index, (CENTER_W, CENTER_H), 1.0),
                (self.next, self._wrap(self.index + 1), (SIDE_W, SIDE_H), SIDE_OPACITY),
            ]
            for entry in (self.prev, self.cur, self.next):
                entry[0].show()

        for box, idx, (w, h), target in layout:
            num, count, titles, inner = box[1]
            d = self.desktops[idx]
            inner.set_size_request(w, h)
            ctx = inner.get_style_context()
            if idx == self.index:
                ctx.add_class("current")
            else:
                ctx.remove_class("current")
            num.set_text(str(d["id"]))
            cnt = len(d["windows"])
            count.set_text("%d window%s" % (cnt, "" if cnt == 1 else "s"))
            limit = MAX_TITLES if idx == self.index else 3
            titles.set_text("\n".join(
                (t if len(t) <= 30 else t[:29] + "…") for t in d["windows"][:limit])
                or "empty")
            self._card_index[box[0]] = idx
            if animate:
                self._fade(box[0], target)

    _anim = {}

    def _fade(self, widget, target, steps=8, interval=12):
        if widget in self._anim:
            GLib.source_remove(self._anim.pop(widget))
        start = widget.get_opacity()
        state = {"n": 0}

        def step():
            state["n"] += 1
            widget.set_opacity(start + (target - start) * state["n"] / steps)
            if state["n"] >= steps:
                self._anim.pop(widget, None)
                return False
            return True

        if abs(start - target) > 0.01:
            self._anim[widget] = GLib.timeout_add(interval, step)

    def on_key(self, _widget, event):
        if event.keyval == Gdk.KEY_Left:
            self.index -= 1
            self._refresh()
        elif event.keyval == Gdk.KEY_Right:
            self.index += 1
            self._refresh()
        elif event.keyval in (Gdk.KEY_Return, Gdk.KEY_KP_Enter):
            self.switch()
        elif event.keyval == Gdk.KEY_Escape:
            Gtk.main_quit()
        return True

    def on_card_click(self, box, _event):
        idx = self._card_index.get(box, self.index)
        if idx == self.index:
            self.switch()
        else:
            self.index = idx
            self._refresh()
        return True

    def switch(self):
        wid = self.desktops[self._wrap(self.index)]["id"]
        subprocess.run(
            ["hyprctl", "eval",
             'hl.dispatch(hl.dsp.focus({ workspace = %d }))' % wid],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
        Gtk.main_quit()


def acquire_lock():
    handle = open(LOCK, "w")
    try:
        fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        sys.exit(0)
    return handle


def main():
    lock = acquire_lock()  # noqa: F841 - held for the process lifetime
    win = DesktopCarousel()
    win.connect("destroy", Gtk.main_quit)
    win.show_all()
    Gtk.main()


if __name__ == "__main__":
    main()
