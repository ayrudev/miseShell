import QtQuick
import Quickshell.Services.Pipewire
import qs.services
import qs.widgets

Item {
  id: root

  property bool quiet: false
  // sink = output, null at first
  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNodeAudio audio: sink?.ready ? sink.audio : null

  signal clicked

  readonly property string icon: {
    if (!audio || audio.muted || audio.volume === 0) {
      return "speaker-x";
    }

    if (audio.volume < 0.34) {
      return "speaker-none";
    }

    return audio.volume < 0.67 ? "speaker-low" : "speaker-high";
  }

  implicitWidth: 22
  implicitHeight: 22

  HoverBackground {
    area: mouseArea
  }

  Icon {
    anchors.centerIn: parent
    name: root.icon
  }

  LevelLine {
    anchors.bottom: parent.bottom
    width: parent.width
    level: root.audio?.volume ?? 0
    levelColor: root.audio?.muted ? Qt.alpha(Colors.surfaceText, 0.4) : Colors.surfaceText
  }

  // not updated without a tracker
  PwObjectTracker {
    objects: [root.sink]
  }

  Tooltip {
    text: root.sink?.description || root.sink?.name || "No output"
    hovered: mouseArea.containsMouse && !root.quiet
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
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor

    onClicked: mouse => {
      if (mouse.button === Qt.LeftButton) {
        root.clicked();
      } else if (root.audio) {
        root.audio.muted = !root.audio.muted;
      }
    }

    onWheel: wheel => {
      if (root.audio) {
        // 120 is one notch of the wheel = 5%
        const change = wheel.angleDelta.y / 120 * 0.05;

        root.audio.volume = Math.max(0, Math.min(1, root.audio.volume + change));
      }
    }
  }
}
