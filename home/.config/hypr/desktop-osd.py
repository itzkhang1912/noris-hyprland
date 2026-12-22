#!/usr/bin/env python3
"""Small centered OSD for Alt+Tab desktop cycling.

Shows the text from ~/.cache/desktop-osd.txt at the top-center for a moment.
If it is already running, alt-tab.sh sends SIGUSR1: the text is re-read and
the hide timer restarts, so rapid cycling reuses one process.
"""

import fcntl
import os
import signal
import sys

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GLib, Gtk, GtkLayerShell

TEXT_FILE = os.path.expanduser("~/.cache/desktop-osd.txt")
LOCK = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "desktop-osd.lock")
SHOW_MS = 1100

CSS = b"""
window { background-color: transparent; }
#osd {
    background-color: rgba(19, 19, 19, 0.92);
    border: 1px solid rgba(255, 255, 255, 0.16);
    border-radius: 14px;
    padding: 10px 26px;
    color: #e2e2e2;
    font-family: "JetBrainsMono Nerd Font";
    font-size: 20px;
    font-weight: bold;
    text-shadow: 0 2px 6px rgba(0, 0, 0, 0.6);
}
"""


class Osd(Gtk.Window):
    def __init__(self):
        super().__init__(type=Gtk.WindowType.TOPLEVEL)
        GtkLayerShell.init_for_window(self)
        GtkLayerShell.set_namespace(self, "desktop-osd")
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.OVERLAY)
        GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.NONE)
        for edge in (GtkLayerShell.Edge.TOP, GtkLayerShell.Edge.LEFT,
                     GtkLayerShell.Edge.RIGHT):
            GtkLayerShell.set_anchor(self, edge, True)
        GtkLayerShell.set_margin(self, GtkLayerShell.Edge.TOP, 46)
        GtkLayerShell.set_exclusive_zone(self, -1)

        self.set_accept_focus(False)
        self.set_app_paintable(True)

        self.label = Gtk.Label()
        self.label.set_name("osd")
        self.label.set_halign(Gtk.Align.CENTER)
        self.add(self.label)

        provider = Gtk.CssProvider()
        provider.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

        self._timeout = None
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR1, self.refresh)
        self.refresh()

    def refresh(self, *_):
        try:
            text = open(TEXT_FILE).read().strip()
        except OSError:
            text = ""
        self.label.set_text(text or "Desktop")
        self.show_all()
        if self._timeout:
            GLib.source_remove(self._timeout)
        self._timeout = GLib.timeout_add(SHOW_MS, Gtk.main_quit)
        return True


def main():
    handle = open(LOCK, "w")
    try:
        fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        sys.exit(0)  # another OSD owns the screen; it got SIGUSR1 instead
    win = Osd()
    win.connect("destroy", Gtk.main_quit)
    Gtk.main()


if __name__ == "__main__":
    main()
