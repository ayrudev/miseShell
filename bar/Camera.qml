import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.widgets

// no click, linux can't turn a camera off like it mutes a microphone
Item {
  id: root

  property bool quiet: false
  property var programs: []

  // apps can also get it from pipewire, then there's no way to know which one
  readonly property string apps: programs.map(program => program === "pipewire" ? "an app" : AudioApps.nameOf(program)).join(", ")

  visible: appear.value > 0
  scale: appear.value
  opacity: Math.min(1, appear.value)
  implicitWidth: 22
  implicitHeight: 22

  Appear {
    id: appear
    shown: root.programs.length > 0
  }

  Process {
    command: ["python3", Quickshell.shellPath("services/camera-watch.py")]
    running: true
    stdinEnabled: true // it stops when this closes
    stdout: SplitParser {
      onRead: line => root.programs = JSON.parse(line)
    }
    onExited: root.programs = []
  }

  Icon {
    anchors.centerIn: parent
    name: "video-camera"
    color: Colors.primary
  }

  Tooltip {
    text: `Camera used by ${root.apps}`
    hovered: mouseArea.containsMouse && !root.quiet && appear.shown
  }

  MouseArea {
    id: mouseArea

    anchors {
      fill: parent
      leftMargin: -6
      rightMargin: -6
      topMargin: -2
      bottomMargin: -2
    }
    hoverEnabled: true
  }
}
