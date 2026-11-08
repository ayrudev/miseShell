import QtQuick
import Quickshell.Services.Pipewire

StyledText {
  id: root

  // sink = output, null at first
  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNodeAudio audio: sink?.ready ? sink.audio : null

  signal clicked

  // from nerdfonts.com
  font.family: "FiraCode Nerd Font Propo"
  font.pixelSize: 16
  width: 24 // fixed, so the icon doesn't move when it changes
  horizontalAlignment: Text.AlignHCenter

  text: !audio || audio.muted || audio.volume === 0 ? "\u{f0581}" : "\u{f057e}"

  // not updated without a tracker
  PwObjectTracker {
    objects: [root.sink]
  }

  MouseArea {
    anchors.fill: parent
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
