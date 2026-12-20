#!/usr/bin/env python3
"""Tells the shell which programs are using a camera.

Linux has no list of them, but it says when a camera is opened or closed. Then this
looks for the programs that have it open, and prints their names as a line of JSON.
Camera.qml runs it.
"""

import ctypes
import glob
import json
import os
import select
import sys
import time

IN_CLOSE = 0x18
IN_OPEN = 0x20
IN_CREATE = 0x100

libc = ctypes.CDLL(None)
events = libc.inotify_init()


def watch_cameras():
    # twice is fine, it stays one
    for camera in glob.glob("/dev/video*"):
        libc.inotify_add_watch(events, camera.encode(), IN_OPEN | IN_CLOSE)


def program(pid):
    path = os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)")  # after an update
    name = os.path.basename(path)

    # many apps are "electron", their settings folder has the real name
    if name.startswith("electron"):
        with open(f"/proc/{pid}/cmdline", encoding="utf-8", errors="replace") as file:
            for argument in file.read().split("\0"):
                if argument.startswith("--user-data-dir="):
                    return os.path.basename(argument)

    return name


def programs():
    found = set()

    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            files = [os.readlink(file.path) for file in os.scandir(f"/proc/{pid}/fd")]

            if any(file.startswith("/dev/video") for file in files):
                found.add(program(pid))
        except OSError:  # it's gone, or belongs to someone else
            pass

    return sorted(found)


libc.inotify_add_watch(events, b"/dev", IN_CREATE)  # one that's plugged in later
watch_cameras()
last = []

while True:
    current = programs()

    if current != last:
        print(json.dumps(current), flush=True)
        last = current

    if sys.stdin in select.select([events, sys.stdin], [], [])[0]:  # the shell is gone
        break

    # some apps only open it for a moment to see what it can do
    time.sleep(0.3)
    os.read(events, 65536)
    watch_cameras()
