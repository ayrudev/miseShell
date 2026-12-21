"""What both sides need. The rules they follow: https://github.com/localsend/protocol"""

import http.client
import json
import os
import threading
import unicodedata

GROUP = "224.0.0.167"  # where devices announce themselves
PORT = 53317
API = "/api/localsend/v2"

MAX_JSON = 4 * 1024 * 1024
MAX_TEXT = 16 * 1024  # longer texts are sent as a file
CHUNK = 256 * 1024

# what can go wrong with someone else's answer
BAD_ANSWER = (OSError, http.client.HTTPException, AttributeError, KeyError, TypeError, ValueError, RecursionError)

print_lock = threading.Lock()
wake_input, wake_output = os.pipe()


def tell(kind, **values):
    """For LocalSend.qml, a line of JSON."""
    with print_lock:
        print(json.dumps({"type": kind, **values}), flush=True)


def wake():
    """The main loop waits until something happens, and shows the progress after this."""
    os.write(wake_output, b"1")


def clean(text, length=100):
    """Without line breaks and invisible characters, they can make names look different."""
    text = "".join(char for char in unicodedata.normalize("NFC", text) if char.isprintable())
    return text.strip()[:length]


def post(address, port, protocol, path, body, context, timeout=2):
    """Returns the answer. The context has our certificate, phones want to see it."""
    if protocol == "https":
        connection = http.client.HTTPSConnection(address, port, timeout=timeout, context=context)
    else:
        connection = http.client.HTTPConnection(address, port, timeout=timeout)

    try:
        connection.request("POST", f"{API}{path}", body, {"Content-Type": "application/json"})
        return connection.getresponse().read(MAX_JSON)
    finally:
        connection.close()


def post_later(*arguments):
    """Without waiting for it, or caring if it worked."""

    def run():
        try:
            post(*arguments)
        except (OSError, http.client.HTTPException, TypeError, ValueError):
            pass

    threading.Thread(target=run, daemon=True).start()
