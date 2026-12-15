#!/usr/bin/env python3
"""Small GTK3 file chooser used by theme.sh.

Prints the selected image path on stdout, or nothing if cancelled.
"""
import os
import sys

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gtk


def main():
    dialog = Gtk.FileChooserDialog(
        title="Choose a wallpaper",
        action=Gtk.FileChooserAction.OPEN,
    )
    dialog.add_buttons(
        Gtk.STOCK_CANCEL, Gtk.ResponseType.CANCEL,
        Gtk.STOCK_OPEN, Gtk.ResponseType.OK,
    )
    dialog.set_default_response(Gtk.ResponseType.OK)

    images = Gtk.FileFilter()
    images.set_name("Images")
    for pattern in ("*.jpg", "*.jpeg", "*.png", "*.webp"):
        images.add_pattern(pattern)
    dialog.add_filter(images)

    everything = Gtk.FileFilter()
    everything.set_name("All files")
    everything.add_pattern("*")
    dialog.add_filter(everything)

    for folder in ("~/wallpapers", "~/Pictures", "~"):
        path = os.path.expanduser(folder)
        if os.path.isdir(path):
            dialog.set_current_folder(path)
            break

    response = dialog.run()
    if response == Gtk.ResponseType.OK:
        print(dialog.get_filename())
    dialog.destroy()


if __name__ == "__main__":
    main()
