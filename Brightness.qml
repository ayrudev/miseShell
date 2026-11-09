pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  // one folder per backlight, named after the driver
  readonly property string folder: "/sys/class/backlight"
  property string backlight: ""

  readonly property int current: Number(currentFile.text())
  readonly property int max: Number(maxFile.text())
  readonly property bool available: max > 0
  readonly property real value: available ? current / max : 0

  property int target: 100 // the percentage we want

  function set(newValue) {
    // don't go completely black
    target = Math.round(Math.max(0.05, Math.min(1, newValue)) * 100);

    if (!setter.running) {
      setter.running = true;
    }
  }

  // only root can write the file, so use brightnessctl. one at a time, dragging sends a
  // lot
  Process {
    id: setter

    property int sent: 0

    command: ["brightnessctl", "-q", "set", `${root.target}%`]
    onStarted: sent = root.target
    onExited: {
      if (sent !== root.target) {
        running = true;
      }
    }
  }

  Process {
    command: ["ls", root.folder]
    running: true
    stdout: StdioCollector {
      onStreamFinished: root.backlight = text.trim().split("\n")[0]
    }
  }

  FileView {
    id: currentFile
    path: root.backlight ? `${root.folder}/${root.backlight}/brightness` : ""
    blockLoading: true // wait for the file, so the value is never empty
    watchChanges: true
    onFileChanged: reload()
  }

  FileView {
    id: maxFile
    path: root.backlight ? `${root.folder}/${root.backlight}/max_brightness` : ""
    blockLoading: true
  }
}
