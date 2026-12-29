#!/usr/bin/env python3
"""Tells the shell when a key changes the keyboard backlight: prints the new brightness.

Normally upower does that, but it needs a kernel option that some distros, like NixOS, leave
out. The laptop still sends an ACPI event for the key, so look at the brightness after those.
"""
import glob
import os
import select
import socket
import struct
import sys

# python doesn't have names for these
NETLINK_GENERIC = 16
SOL_NETLINK = 270
NETLINK_ADD_MEMBERSHIP = 1
GENL_ID_CTRL = 16
CTRL_CMD_GETFAMILY = 3
CTRL_ATTR_FAMILY_NAME = 2
CTRL_ATTR_MCAST_GROUPS = 7
CTRL_ATTR_MCAST_GRP_ID = 2


def attributes(data):
    """The number and content of each one."""
    while len(data) >= 4:
        length, kind = struct.unpack_from("=HH", data)

        if length < 4:
            return

        yield kind & 0x3FFF, data[4:length]
        data = data[(length + 3) & ~3 :]


def acpi_events():
    """A socket that gets them from the kernel, or None if it doesn't have any."""
    netlink = socket.socket(socket.AF_NETLINK, socket.SOCK_RAW, NETLINK_GENERIC)
    netlink.bind((0, 0))

    # the group's number is different every time, so ask for it
    name = b"acpi_event\0"
    body = struct.pack("=BBH", CTRL_CMD_GETFAMILY, 1, 0)
    body += struct.pack("=HH", 4 + len(name), CTRL_ATTR_FAMILY_NAME) + name.ljust(12, b"\0")
    netlink.send(struct.pack("=IHHII", 16 + len(body), GENL_ID_CTRL, 1, 1, 0) + body)
    answer = netlink.recv(65536)

    if struct.unpack_from("=H", answer, 4)[0] != GENL_ID_CTRL:  # an error
        return None

    # 20: after the headers
    groups = dict(attributes(answer[20:])).get(CTRL_ATTR_MCAST_GROUPS, b"")

    for _, group in attributes(groups):
        number = struct.unpack("=I", dict(attributes(group))[CTRL_ATTR_MCAST_GRP_ID])[0]
        netlink.setsockopt(SOL_NETLINK, NETLINK_ADD_MEMBERSHIP, number)
        return netlink

    return None


def main():
    lights = glob.glob("/sys/class/leds/*kbd_backlight")

    # with this file, upower notices it
    if not lights or os.path.exists(f"{lights[0]}/brightness_hw_changed"):
        return

    def brightness():
        with open(f"{lights[0]}/brightness", encoding="ascii") as file:
            return int(file.read())

    events = acpi_events()
    last = brightness()

    while events:
        if sys.stdin in select.select([events, sys.stdin], [], [])[0]:  # the shell is gone
            return

        try:
            events.recv(65536)
        except OSError:  # too many at once, some got lost
            pass

        now = brightness()

        if now != last:
            last = now
            print(now, flush=True)


if __name__ == "__main__":
    main()
