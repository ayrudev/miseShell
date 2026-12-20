pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// see localsend/main.py
Singleton {
  id: root

  property alias enabled: settings.enabled
  property string name: "" // what other devices see, empty until it's ready
  property string error: ""

  function handle(message) {
    if (message.type === "ready") {
      name = message.name;
    } else if (message.type === "error") {
      error = message.message;
    }
  }

  onEnabledChanged: error = ""

  Process {
    id: process

    command: ["python3", "-B", Quickshell.shellPath("services/localsend/main.py"), Quickshell.statePath("localsend")]
    running: root.enabled
    stdinEnabled: true // it stops when this closes
    stdout: SplitParser {
      onRead: line => root.handle(JSON.parse(line))
    }
    onExited: {
      root.name = "";

      if (root.enabled && !root.error) {
        root.error = "It stopped working";
      }
    }
  }

  FileView {
    path: Quickshell.statePath("localsend.json")
    printErrors: false // it doesn't exist until you turn it on
    onAdapterUpdated: writeAdapter()

    JsonAdapter {
      id: settings
      property bool enabled: false
    }
  }
}
