"""Answers other devices."""

import http.server
import json
import threading

from common import API, CHUNK, MAX_JSON

IDLE_TIME = 30  # until a silent connection is closed
MAX_CONNECTIONS = 32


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
        self.request.close()

    def log_message(self, *_):
        pass  # the shell reads the output

    def reply(self, status, body=None):
        data = b"" if body is None else json.dumps(body).encode()
        self.send_response(status)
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
        try:
            if self.path.split("?")[0] == f"{API}/register":
                self.read_json()
                self.reply(200, self.server.info)
            else:
                self.refuse(404, "Not found")
        except (AttributeError, KeyError, TypeError, ValueError, RecursionError):
            self.refuse(400, "Bad request")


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
