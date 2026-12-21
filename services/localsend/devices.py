"""Finds other devices, and lets them find this one."""

import json
import socket
import ssl
import struct
import threading
import time
from concurrent.futures import ThreadPoolExecutor

from common import BAD_ANSWER, GROUP, PORT, clean, post, tell

MAX_DEVICES = 100


def networks():
    # networks can come later, like when the wi-fi connects
    return {index for index, name in socket.if_nameindex() if name != "lo"}


class Devices:
    def __init__(self, info, context):
        self.info = info
        self.context = context
        self.lock = threading.Lock()
        self.known = {}  # by fingerprint
        self.scanning = False

    def get(self, fingerprint):
        with self.lock:
            return self.known.get(fingerprint)

    def found(self, info, address):
        fingerprint = str(info["fingerprint"])
        device = {
            "name": clean(str(info["alias"])) or address,
            "kind": str(info.get("deviceType")),
            "address": address,
            "port": int(info.get("port") or PORT),
            "protocol": "http" if info.get("protocol") == "http" else "https",
            "fingerprint": fingerprint,
        }

        with self.lock:
            if fingerprint == self.info["fingerprint"] or self.known.get(fingerprint) == device:
                return
            if len(self.known) < MAX_DEVICES:
                self.known[fingerprint] = device
                self.show()

    def show(self):
        devices = [{"id": key, "name": device["name"], "kind": device["kind"]} for key, device in self.known.items()]
        tell("devices", devices=devices)

    def say_hello(self, indexes):
        """Everyone who hears it answers, or registers here."""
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

                if message["fingerprint"] != self.info["fingerprint"]:
                    self.found(message, address)

                    if message.get("announce"):
                        post(address, int(message["port"]), message.get("protocol"), "/register", json.dumps(self.info), self.context)
            except BAD_ANSWER:
                pass  # nobody said anything, or it wasn't for us

    def scan(self):
        with self.lock:
            if self.scanning:
                return

            self.scanning = True
            self.known = {}
            self.show()

        threading.Thread(target=self.search, daemon=True).start()

    def search(self):
        # the first one can get lost
        for pause in (0.5, 1):
            self.say_hello(networks())
            time.sleep(pause)

        # some routers and firewalls block that, so try every address
        if not self.known:
            with ThreadPoolExecutor(64) as pool:
                list(pool.map(self.knock, self.neighbors()))

        self.scanning = False
        tell("scanned")

    def neighbors(self):
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
            try:
                probe.connect((GROUP, PORT))  # sends nothing, it only picks our address
                own = probe.getsockname()[0]
            except OSError:
                return []

        start = own.rpartition(".")[0]
        return [f"{start}.{number}" for number in range(1, 255) if f"{start}.{number}" != own]

    def knock(self, address):
        for protocol in ("https", "http"):
            try:
                answer = json.loads(post(address, PORT, protocol, "/register", json.dumps(self.info), self.context, 1))
                self.found({**answer, "port": PORT, "protocol": protocol}, address)
                return
            except ssl.SSLError:
                pass  # it has encryption turned off
            except BAD_ANSWER:
                return
