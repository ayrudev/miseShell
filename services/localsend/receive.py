"""Asks before receiving files, and saves them."""

import hashlib
import http.server
import json
import os
import pathlib
import secrets
import ssl
import subprocess
import threading
import time
import urllib.parse

from common import API, CHUNK, MAX_JSON, MAX_TEXT, clean, post_later, tell, wake

ASK_TIME = 60  # seconds to answer
IDLE_TIME = 30  # until a silent sender counts as gone
MAX_CONNECTIONS = 32

lock = threading.Lock()  # for the session
session = None  # one at a time


def download_folder():
    try:
        folder = subprocess.run(["xdg-user-dir", "DOWNLOAD"], capture_output=True, text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        folder = ""

    # it says home when there's none
    path = pathlib.Path(folder) if folder else pathlib.Path.home()
    return path if path != pathlib.Path.home() else path / "Downloads"


def numbered(path):
    """photo.jpg, photo (1).jpg, photo (2).jpg..."""
    yield path
    number = 1

    while True:
        yield path.with_name(f"{path.stem} ({number}){path.suffix}")
        number += 1


def file_parts(name):
    """The folders and the name of a file, without anything that leads somewhere else."""
    parts = []

    for part in name.replace("\\", "/").split("/"):
        part = clean(part, 1000).lstrip(".").strip()  # no hidden files either

        # the limit is 255 bytes, this leaves room for the number
        if len(part.encode()) > 200:
            stem, suffix = os.path.splitext(part)
            suffix = suffix if len(suffix.encode()) <= 20 else ""
            part = stem.encode()[:200 - len(suffix.encode())].decode(errors="ignore") + suffix

        if part:
            parts.append(part)

    return parts or ["file"]


class Session:
    def __init__(self, address, info, files):
        self.id = secrets.token_hex(16)
        self.address = address
        self.info = info
        self.files = files
        self.answered = threading.Event()
        self.accepted = False
        self.ended = False  # done or canceled
        self.received = 0
        self.shown = -1
        self.saved = []
        self.folders = {}  # the sender's name for a folder, and ours
        self.last_active = time.monotonic()

    def count(self, state):
        return sum(file["state"] == state for file in self.files.values())

    def place(self, name):
        """The path for a file. Folders are always new, so links in old ones don't matter."""
        *folders, name = file_parts(name)
        path = download_folder()
        path.mkdir(parents=True, exist_ok=True)

        if folders:
            with lock:
                if folders[0] not in self.folders:
                    for folder in numbered(path / folders[0]):
                        try:
                            folder.mkdir()
                            break
                        except FileExistsError:
                            pass

                    self.folders[folders[0]] = folder

            path = self.folders[folders[0]].joinpath(*folders[1:])
            path.mkdir(parents=True, exist_ok=True)

        return path / name


def end(ended, kind, **values):
    """Call it with the lock."""
    global session

    if session is ended:
        session = None
        ended.ended = True
        ended.answered.set()
        tell(kind, id=ended.id, **values)


def end_when_done(checked):
    if checked.count("waiting") + checked.count("receiving") == 0:
        end(checked, "done", files=[str(path) for path in checked.saved], failed=checked.count("failed"))


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    timeout = IDLE_TIME

    def setup(self):
        # here and not on the listening socket, or a slow one would block the others
        self.request.settimeout(self.timeout)
        self.request = self.server.context.wrap_socket(self.request, server_side=True)
        super().setup()

    def finish(self):
        super().finish()

        # closing with something unread throws away the answer too
        try:
            self.request.settimeout(1)
            for _ in range(64):
                if not self.request.recv(CHUNK):
                    break
        except OSError:
            pass

        self.request.close()

    def log_message(self, *_):
        pass  # the shell reads the output

    def reply(self, status, body=None):
        data = b"" if body is None else json.dumps(body).encode()
        self.send_response(status)

        if status != 204:
            self.send_header("Content-Length", str(len(data)))
        if data:
            self.send_header("Content-Type", "application/json")
        if self.close_connection:
            self.send_header("Connection", "close")

        self.end_headers()
        self.wfile.write(data)

    def refuse(self, status, message):
        self.close_connection = True  # there may be a file on its way
        self.reply(status, {"message": message})

    def read_body(self):
        if self.headers.get("Transfer-Encoding", "").lower() != "chunked":
            left = int(self.headers.get("Content-Length") or 0)
            yield from self.read_exactly(left)
            return

        while True:
            size = int(self.rfile.readline(100).split(b";")[0], 16)
            if size < 0:
                raise ValueError("Bad chunk")
            if size == 0:
                break
            yield from self.read_exactly(size)
            self.rfile.readline(100)

        while self.rfile.readline(1000).strip():
            pass

    def read_exactly(self, left):
        while left > 0:
            data = self.rfile.read1(min(left, CHUNK))
            if not data:
                raise ConnectionError("It stopped in the middle")
            left -= len(data)
            yield data

    def read_json(self):
        body = b""

        for data in self.read_body():
            body += data
            if len(body) > MAX_JSON:
                raise ValueError("Too long")

        return json.loads(body)

    def do_GET(self):
        if self.path.split("?")[0] == f"{API}/info":
            self.reply(200, self.server.info)
        else:
            self.refuse(404, "Not found")

    def do_POST(self):
        path, _, query = self.path.partition("?")
        query = dict(urllib.parse.parse_qsl(query))

        try:
            if path == f"{API}/register":
                self.server.devices.found(self.read_json(), self.client_address[0])
                self.reply(200, self.server.info)
            elif path == f"{API}/prepare-upload":
                self.ask(self.read_json())
            elif path == f"{API}/upload":
                self.receive(query)
            elif path == f"{API}/cancel":
                self.cancel(query)
            else:
                self.refuse(404, "Not found")
        except (AttributeError, KeyError, TypeError, ValueError, RecursionError):
            self.refuse(400, "Bad request")

    def is_gone(self):
        # it has nothing more to say, so there's only something to read when it left
        self.connection.settimeout(0)

        try:
            return not self.connection.recv(1)
        except (ssl.SSLWantReadError, BlockingIOError):
            return False
        except OSError:
            return True
        finally:
            self.connection.settimeout(self.timeout)

    def ask(self, body):
        global session
        info = body["info"]
        files = {}

        for key, file in body["files"].items():
            size = file["size"]
            if type(size) is not int or size < 0:
                raise ValueError("Bad size")
            files[key] = {
                "name": str(file["fileName"]),
                "size": size,
                "sha256": file.get("sha256"),
                "token": secrets.token_hex(16),
                "state": "waiting",
            }

        if not files:
            raise ValueError("No files")

        # a text comes as one file with all of it in the preview
        first = next(iter(body["files"].values()))
        text = first.get("preview") if str(first.get("fileType")).startswith("text") else None
        is_text = len(files) == 1 and isinstance(text, str) and len(text.encode(errors="ignore")) <= MAX_TEXT

        asked = Session(self.client_address[0], {"port": info.get("port"), "protocol": info.get("protocol")}, files)

        with lock:
            if session:
                busy = True
            else:
                busy = False
                session = asked

        if busy:
            self.refuse(409, "Busy with something else")
            return

        wake()
        tell(
            "ask",
            id=asked.id,
            device=clean(str(info["alias"])) or "Someone",
            names=["/".join(file_parts(file["name"])) for file in list(files.values())[:3]],
            count=len(files),
            size=sum(file["size"] for file in files.values()),
            text=text if is_text else None,
        )

        deadline = time.monotonic() + ASK_TIME

        while not asked.answered.wait(0.5):
            if time.monotonic() > deadline or self.is_gone():
                with lock:
                    if not asked.accepted:
                        end(asked, "cancel")

        with lock:
            asked.last_active = time.monotonic()
            accepted = asked.accepted and not asked.ended

            if accepted and is_text:
                # nothing left to send
                end(asked, "cancel")

        if not accepted:
            self.refuse(403, "Declined")
        elif is_text:
            self.reply(204)
        else:
            self.reply(200, {"sessionId": asked.id, "files": {key: file["token"] for key, file in files.items()}})

    def receive(self, query):
        with lock:
            current = session
            file = current.files.get(query["fileId"]) if current else None
            allowed = (
                file is not None
                and current.accepted
                and current.id == query["sessionId"]
                and current.address == self.client_address[0]
                and file["token"] == query["token"]
                and file["state"] == "waiting"
            )

            if allowed:
                file["state"] = "receiving"

        if not allowed:
            self.refuse(403, "Not allowed")
            return

        status, message = 500, "Couldn't save it"

        try:
            path = self.save(current, file)
            status = 200
        except ValueError as error:
            status, message = 422, str(error)
        except OSError:
            path = None  # the disk is full, or the sender is gone

        with lock:
            file["state"] = "done" if status == 200 else "failed"
            current.last_active = time.monotonic()

            if status == 200:
                current.saved.append(path)

        try:
            if status == 200:
                self.reply(200)
            else:
                self.refuse(status, message)
        finally:
            with lock:
                end_when_done(current)

    def save(self, current, file):
        wanted = current.place(file["name"])
        temporary = wanted.with_name(f".{secrets.token_hex(8)}.part")
        checksum = hashlib.sha256()
        size = 0

        try:
            with open(temporary, "xb") as output:
                for data in self.read_body():
                    size += len(data)

                    if size > file["size"]:
                        raise ValueError("Bigger than it said")
                    if current.ended:
                        raise ConnectionError("Canceled")

                    output.write(data)
                    checksum.update(data)

                    with lock:
                        current.received += len(data)
                        current.last_active = time.monotonic()

            if size != file["size"]:
                raise ValueError("Smaller than it said")
            if file["sha256"] and checksum.hexdigest() != str(file["sha256"]).lower():
                raise ValueError("It changed on the way")

            # an empty file saves the name first, replacing it can't hit anything else
            for path in numbered(wanted):
                try:
                    open(path, "xb").close()
                    break
                except FileExistsError:
                    pass

            os.replace(temporary, path)
            return path
        finally:
            temporary.unlink(missing_ok=True)

    def cancel(self, query):
        self.reply(200)

        with lock:
            # while it's asking, the sender doesn't know the id yet
            if session and session.address == self.client_address[0]:
                if query.get("sessionId") == session.id or not session.accepted:
                    end(session, "cancel")
                    return

        self.server.sender.canceled_by(self.client_address[0], query.get("sessionId"))


class Server(http.server.ThreadingHTTPServer):
    slots = threading.BoundedSemaphore(MAX_CONNECTIONS)

    def process_request(self, request, address):
        if self.slots.acquire(blocking=False):
            super().process_request(request, address)
        else:
            self.shutdown_request(request)

    def process_request_thread(self, request, address):
        try:
            super().process_request_thread(request, address)
        finally:
            self.slots.release()

    def handle_error(self, *_):
        pass  # someone hung up


def answer(message, context):
    with lock:
        current = session
        if not current or current.id != message["id"]:
            return

        if message["accept"]:
            current.accepted = True
            current.last_active = time.monotonic()
            current.answered.set()
            return

        started = current.accepted
        end(current, "cancel")

    if started:
        # tell the sender, but don't wait for it
        info = current.info
        arguments = (current.address, info["port"], info["protocol"], f"/cancel?sessionId={current.id}", None, context)
        post_later(*arguments)


def stop():
    """Lets go of what's still coming in, so no half files stay behind."""
    with lock:
        if session:
            end(session, "cancel")


def show_progress():
    with lock:
        if not session or not session.accepted:
            return

        if session.count("receiving") == 0 and time.monotonic() - session.last_active > IDLE_TIME:
            for file in session.files.values():
                file["state"] = "failed" if file["state"] == "waiting" else file["state"]
            end_when_done(session)
        elif session.received != session.shown:
            session.shown = session.received
            tell("progress", id=session.id, received=session.received)
