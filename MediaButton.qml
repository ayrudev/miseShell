import Quickshell.Services.Mpris
import QtQuick

Item {
  id: root

  property bool quiet: false
  readonly property MprisPlayer player: Media.player
  readonly property bool playing: player?.isPlaying ?? false

  signal clicked

  visible: player !== null
  implicitWidth: icon.width + 6 + title.width
  implicitHeight: 22

  Icon {
    id: icon

    anchors.verticalCenter: parent.verticalCenter
    name: root.playing ? "music-notes" : "pause"
  }

  StyledText {
    id: title

    anchors {
      left: icon.right
      leftMargin: 6
      verticalCenter: parent.verticalCenter
    }
    width: Math.min(implicitWidth, 240)
    text: root.player?.trackTitle || root.player?.identity || ""
    textFormat: Text.PlainText
    elide: Text.ElideRight
    opacity: root.playing ? 1 : 0.6
  }

  Tooltip {
    text: [root.player?.trackTitle || root.player?.identity, root.player?.trackArtist].filter(part => part).join(" - ")
    hovered: mouseArea.containsMouse && !root.quiet
  }

  MouseArea {
    id: mouseArea

    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor

    onClicked: mouse => {
      if (mouse.button === Qt.LeftButton) {
        root.clicked();
      } else if (root.player?.canTogglePlaying) {
        root.player.togglePlaying();
      }
    }
  }
}
