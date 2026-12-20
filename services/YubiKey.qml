pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// knows when the yubikey is waiting for a touch
Singleton {
  id: root

  property bool busy: false
  property string reason: ""
  readonly property bool waiting: busy && Pinentry.request === null // busy while it waits for the pin too

  Process {
    command: [Quickshell.shellPath("pinentry/miseshell-pinentry"), "--watch-touch"]
    running: true
    stdinEnabled: true // it stops when this closes
    stdout: SplitParser {
      onRead: line => {
        const message = JSON.parse(line);
        root.reason = message.reason ?? root.reason; // still there while the panel slides out
        root.busy = message.waiting;
      }
    }
    onExited: root.busy = false
  }
}
