"""Sends files to other devices."""

import hashlib
import http.client
import json
import mimetypes
import os
import pathlib
import socket
import threading

from common import API, BAD_ANSWER, CHUNK, MAX_JSON, MAX_TEXT, post_later, tell

ANSWER_TIME = 300  # seconds for the other side to accept


class Failed(Exception):
    """With a message for the user."""


def collect(paths):
    """Yields the path, and the name for the other side. Folders become all their files."""
    for path in map(pathlib.Path, paths):
        if path.is_dir():
            for folder, _, names in os.walk(path):
                for name in sorted(names):
                    file = pathlib.Path(folder, name)
                    if file.is_file():
                        yield file, str(file.relative_to(path.parent))
        elif path.is_file():
            yield path, path.name


class Transfer:
    def __init__(self, device, paths, text):
        self.device = device
        self.text = text
        self.session = None
        self.connection = None
        self.stopped = False
        self.sent = 0
        self.shown = -1
        self.size = 0
        self.files = {}

        if text is not None:
            data = text.encode(errors="replace")
            self.add("message.txt", len(data), "text/plain", data)
            if len(data) <= MAX_TEXT:
                self.files["0"]["info"]["preview"] = text
        else:
            for path, name in collect(paths):
                kind = mimetypes.guess_type(name)[0] or "application/octet-stream"
                self.add(name, path.stat().st_size, kind, path)

    def add(self, name, size, kind, source):
        key = str(len(self.files))
        self.files[key] = {
            "source": source,
            "info": {"id": key, "fileName": name, "size": size, "fileType": kind},
        }
        self.size += size

    def connect(self, context):
        device = self.device

        if device["protocol"] == "http":
            self.connection = http.client.HTTPConnection(device["address"], device["port"], timeout=5)
            self.connection.connect()
            return

        self.connection = http.client.HTTPSConnection(device["address"], device["port"], timeout=5, context=context)
        self.connection.connect()

        # or someone else could have taken its address
        certificate = self.connection.sock.getpeercert(binary_form=True)
        if hashlib.sha256(certificate).hexdigest().upper() != device["fingerprint"].upper():
            raise Failed(f"That's not {device['name']}")

    def request(self, path, body, headers, timeout):
        """Returns the status and the answer."""
        try:
            if self.stopped:
                raise Failed("")

            self.connection.sock.settimeout(timeout)

            try:
                self.connection.request("POST", f"{API}{path}", body, headers)
            except (BrokenPipeError, ConnectionResetError):
                pass  # it said no in the middle, the reason is in the answer

            answer = self.connection.getresponse()
            return answer.status, answer.read(MAX_JSON)
        finally:
            self.connection.close()

    def read(self, file):
        """Exactly as long as it said, or the other side waits for more."""
        source = file["source"]
        left = file["info"]["size"]

        if isinstance(source, bytes):
            self.sent += left
            yield source
            return

        with open(source, "rb") as opened:
            while left > 0:
                data = opened.read(min(left, CHUNK))
                if not data:
                    raise EOFError("It got shorter")

                yield data
                left -= len(data)
                self.sent += len(data)

    def run(self, info, context):
        name = self.device["name"]

        if not self.files:
            raise Failed("The files are gone")

        body = json.dumps({"info": info, "files": {key: file["info"] for key, file in self.files.items()}})
        self.connect(context)
        status, answer = self.request("/prepare-upload", body, {"Content-Type": "application/json"}, ANSWER_TIME)

        if status == 204:  # it only wanted the text
            return 0
        if status != 200:
            raise Failed({
                401: f"{name} wants a PIN, turn that off there",
                403: f"{name} declined",
                409: f"{name} is busy",
            }.get(status, f"{name} had a problem"))

        answer = json.loads(answer)
        tokens = answer["files"]
        self.session = str(answer["sessionId"])
        self.size = sum(self.files[key]["info"]["size"] for key in tokens)  # it can skip some
        tell("sending", size=self.size)
        failed = 0

        for key, token in tokens.items():
            file = self.files[key]
            before = self.sent
            self.connect(context)

            try:
                status, _ = self.request(
                    f"/upload?sessionId={self.session}&fileId={key}&token={token}",
                    self.read(file),
                    {"Content-Type": "application/octet-stream", "Content-Length": str(file["info"]["size"])},
                    60,
                )
            except (EOFError, FileNotFoundError, PermissionError):
                status = 0  # only this file is a problem

            if status in (403, 409):
                raise Failed(f"{name} canceled")
            if status != 200:
                failed += 1

            self.sent = before + file["info"]["size"]

        return failed


class Sender:
    def __init__(self, info, context):
        self.info = info
        self.context = context
        self.current = None  # one at a time

    def start(self, device, paths, text):
        if self.current:
            return
        if not device:
            tell("not_sent", message="It's not there anymore")
            return

        try:
            self.current = Transfer(device, paths, text)
        except OSError:
            tell("not_sent", message="Couldn't read the files")
            return

        threading.Thread(target=self.run, args=(self.current,), daemon=True).start()

    def run(self, transfer):
        name = transfer.device["name"]
        message = ""

        try:
            failed = transfer.run(self.info, self.context)
        except Failed as error:
            message = str(error)
        except TimeoutError:
            message = f"{name} didn't answer"
        except BAD_ANSWER:
            message = f"Lost the connection to {name}" if transfer.session else f"Couldn't reach {name}"

        self.current = None

        if transfer.stopped:
            tell("not_sent", message=transfer.stopped if isinstance(transfer.stopped, str) else "")
        elif message:
            self.tell_other(transfer)  # or it keeps waiting
            tell("not_sent", message=message)
        else:
            tell("sent", failed=failed)

    def tell_other(self, transfer):
        device = transfer.device
        # it accepts it without the id while it's still asking
        path = f"/cancel?sessionId={transfer.session}" if transfer.session else "/cancel"
        post_later(device["address"], device["port"], device["protocol"], path, None, self.context)

    def stop(self, reason=True):
        transfer = self.current

        if transfer and not transfer.stopped:
            transfer.stopped = reason

            try:
                transfer.connection.sock.shutdown(socket.SHUT_RDWR)
            except (OSError, AttributeError):
                pass  # not connected right now

            if reason is True:
                self.tell_other(transfer)

    def canceled_by(self, address, session):
        transfer = self.current

        if transfer and transfer.session and transfer.session == session and transfer.device["address"] == address:
            self.stop(f"{transfer.device['name']} canceled")

    def show_progress(self):
        transfer = self.current

        if transfer and transfer.session and transfer.sent != transfer.shown:
            transfer.shown = transfer.sent
            tell("sending_progress", sent=transfer.sent)
