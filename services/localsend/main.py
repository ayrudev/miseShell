#!/usr/bin/env python3
"""Sends and receives files with LocalSend, the app for phones and computers.

LocalSend.qml runs this while it's turned on, with the folder for the certificate.
Both sides talk in lines of JSON, look for "type" there and in tell() here.
"""

import hashlib
import json
import os
import pathlib
import select
import socket
import ssl
import subprocess
import sys
import threading
import time

import receive
from common import PORT, clean, tell, wake_input
from devices import Devices
from send import Sender


def certificate(folder):
    """Other devices recognize this one by it, so it's only made once."""
    cert, key = folder / "cert.pem", folder / "key.pem"

    if not cert.exists() or not key.exists():
        folder.mkdir(parents=True, exist_ok=True, mode=0o700)
        subprocess.run(
            ["openssl", "req", "-x509", "-newkey", "rsa:2048", "-noenc", "-days", "36500", "-subj", "/CN=LocalSend User",
             "-keyout", key, "-out", cert],
            check=True, capture_output=True, umask=0o077,
        )

    return cert, key


def main():
    name = clean(socket.gethostname()) or "Linux"
    cert, key = certificate(pathlib.Path(sys.argv[1]))

    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(cert, key)

    # everyone makes their own certificate, so there's nobody to check them with
    client_context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    client_context.check_hostname = False
    client_context.verify_mode = ssl.CERT_NONE
    client_context.load_cert_chain(cert, key)

    info = {
        "alias": name,
        "version": "2.0",
        "deviceModel": "Linux",
        "deviceType": "desktop",
        "fingerprint": hashlib.sha256(ssl.PEM_cert_to_DER_cert(cert.read_text())).hexdigest().upper(),
        "port": PORT,
        "protocol": "https",
        "download": False,
    }

    try:
        server = receive.Server(("", PORT), receive.Handler)
    except OSError:
        tell("error", message="Is LocalSend already open?")
        return

    devices = Devices(info, client_context)
    sender = Sender(info, client_context)
    server.context = context
    server.info = info
    server.devices = devices
    server.sender = sender
    threading.Thread(target=server.serve_forever, daemon=True).start()
    threading.Thread(target=devices.listen, daemon=True).start()
    tell("ready", name=name)

    buffer = b""

    while True:
        busy = receive.session or sender.current
        ready = select.select([0, wake_input], [], [], 0.2 if busy else None)[0]

        if wake_input in ready:
            os.read(wake_input, 1024)

        if 0 in ready:
            data = os.read(0, 65536)
            if not data:  # the shell is gone
                break

            *lines, buffer = (buffer + data).split(b"\n")
            for message in map(json.loads, lines):
                if message["type"] == "answer":
                    receive.answer(message, client_context)
                elif message["type"] == "scan":
                    devices.scan()
                elif message["type"] == "send":
                    sender.start(devices.get(message["device"]), message["files"], message["text"])
                elif message["type"] == "stop":
                    sender.stop()

        receive.show_progress()
        sender.show_progress()

    running = threading.active_count()
    receive.stop()
    sender.stop()

    # the threads need a moment to delete half files, and to tell the other side
    time.sleep(0.5 if running > 3 else 0)


main()
