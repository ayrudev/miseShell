#!/usr/bin/env python3
"""Makes this computer visible in LocalSend, the app to share files with phones and computers.

LocalSend.qml runs this while it's turned on, with the folder for the certificate. It
reads what tell() prints.
"""

import hashlib
import os
import pathlib
import socket
import ssl
import subprocess
import sys
import threading

import receive
from common import PORT, clean, tell
from devices import Devices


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
    server.context = context
    server.info = info
    threading.Thread(target=server.serve_forever, daemon=True).start()
    threading.Thread(target=devices.listen, daemon=True).start()
    tell("ready", name=name)

    while os.read(0, 1024):
        pass  # until the shell is gone


main()
