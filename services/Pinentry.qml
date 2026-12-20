pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// gpg's questions, they come from pinentry/miseshell-pinentry
Singleton {
  id: root

  property bool locked: false
  // { type: "pin", "confirm" or "message", reason, description, prompt, error, ok, cancel,
  //   notOk, repeat, repeatError }
  property var request: null
  property var client: null

  function answer(reply) {
    request = null;
    client?.write(JSON.stringify(reply) + "\n");
    client?.flush();
  }

  SocketServer {
    active: true
    path: `${Quickshell.env("XDG_RUNTIME_DIR")}/miseshell-pinentry.sock`
    handler: Socket {
      id: socket

      onConnectedChanged: {
        if (connected) {
          const free = !root.locked && root.client === null;

          if (free) {
            root.client = socket;
          }

          write(free ? "ready\n" : "busy\n");
          flush();
        } else if (root.client === socket) {
          // done, or gpg gave up
          root.client = null;
          root.request = null;
        }
      }

      parser: SplitParser {
        onRead: line => {
          if (root.client === socket) {
            root.request = JSON.parse(line);
          }
        }
      }
    }
  }
}
