"""Lets other devices find this one."""

import json
import socket
import struct

from common import BAD_ANSWER, GROUP, PORT, post


def networks():
    # networks can come later, like when the wi-fi connects
    return {index for index, name in socket.if_nameindex() if name != "lo"}


class Devices:
    def __init__(self, info, context):
        self.info = info
        self.context = context

    def say_hello(self, indexes):
        """Everyone who hears it adds this one to their list."""
        message = json.dumps({**self.info, "announce": True}).encode()

        for index in indexes:
            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sender:
                try:
                    group = struct.pack("4s4si", socket.inet_aton(GROUP), b"\0" * 4, index)
                    sender.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_IF, group)
                    sender.sendto(message, (GROUP, PORT))
                except OSError:
                    pass  # not connected

    def listen(self):
        receiver = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        receiver.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        receiver.bind(("", PORT))
        receiver.settimeout(15)
        joined = set()

        while True:
            current = networks()
            joined &= current

            for index in current - joined:
                try:
                    group = struct.pack("4s4si", socket.inet_aton(GROUP), b"\0" * 4, index)
                    receiver.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, group)
                    joined.add(index)
                    self.say_hello([index])
                except OSError:
                    pass  # it tries again later

            try:
                data, (address, _) = receiver.recvfrom(65536)
                message = json.loads(data)

                if message["fingerprint"] != self.info["fingerprint"] and message.get("announce"):
                    post(address, int(message["port"]), message.get("protocol"), "/register", json.dumps(self.info), self.context)
            except BAD_ANSWER:
                pass  # nobody said anything, or it wasn't for us
