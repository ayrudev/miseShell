#!/usr/bin/env python3
"""Opens the system's file picker, and prints the chosen files as a JSON list.

Which one opens is up to xdg-desktop-portal, the same that browsers use.
"""

import json
import sys

from gi.repository import Gio, GLib

NAME = "org.freedesktop.portal.Desktop"
PATH = "/org/freedesktop/portal/desktop"

loop = GLib.MainLoop()
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
chosen = []


def on_response(_bus, _sender, _path, _interface, _signal, values):
    status, results = values.unpack()

    if status == 0:  # not canceled
        files = [Gio.File.new_for_uri(uri).get_path() for uri in results.get("uris", [])]
        chosen.extend(path for path in files if path)

    loop.quit()


# the answer comes to this path, so listen before asking
token = "miseshell"
sender = bus.get_unique_name()[1:].replace(".", "_")
bus.signal_subscribe(NAME, "org.freedesktop.portal.Request", "Response", f"{PATH}/request/{sender}/{token}", None, 0, on_response)

options = {"handle_token": GLib.Variant("s", token), "multiple": GLib.Variant("b", True)}

try:
    bus.call_sync(NAME, PATH, "org.freedesktop.portal.FileChooser", "OpenFile", GLib.Variant("(ssa{sv})", ("", "Send files", options)), None, 0, -1)
except GLib.Error as error:
    sys.exit(error.message)

loop.run()
print(json.dumps(chosen))
