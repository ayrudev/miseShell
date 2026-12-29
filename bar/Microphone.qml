import Quickshell.Services.Pipewire
import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  property bool quiet: false

  readonly property var streams: Pipewire.nodes.values.filter(node => node.type === PwNodeType.AudioInStream)
  // skip visualizers and volume mixers
  readonly property var recording: streams.filter(node => node.properties["stream.capture.sink"] !== "true" && node.properties["stream.monitor"] !== "true")
  readonly property string apps: [...new Set(recording.map(node => AudioApps.name(node)))].join(", ")

  // apps can use another mic than the default
  readonly property var microphones: Pipewire.nodes.values.filter(node => node.type === PwNodeType.AudioSource)
  readonly property bool muted: microphones.length > 0 && microphones.every(node => node.audio?.muted)

  function toggleMute() {
    const mute = !muted;

    for (const node of microphones) {
      if (node.audio) {
        node.audio.muted = mute;
      }
    }
  }

  visible: appear.value > 0
  scale: appear.value
  opacity: Math.min(1, appear.value)
  implicitWidth: 22
  implicitHeight: 22

  Appear {
    id: appear
    shown: root.recording.length > 0
  }

  // not updated without a tracker
  PwObjectTracker {
    objects: [...root.streams, ...root.microphones]
  }

  HoverBackground {
    area: mouseArea
  }

  Icon {
    anchors.centerIn: parent
    name: root.muted ? "microphone-slash" : "microphone"
    color: root.muted ? Colors.surfaceText : Colors.primary
  }

  Tooltip {
    text: root.muted ? `Muted, used by ${root.apps}` : `Used by ${root.apps}`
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
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggleMute()
  }
}
