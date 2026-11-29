import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import qs.services
import qs.widgets

Item {
  id: root

  property bool quiet: false
  readonly property MprisPlayer player: Media.player
  readonly property bool playing: player?.isPlaying ?? false

  signal clicked

  visible: player !== null
  implicitWidth: icon.width + 6 + title.width + 16
  implicitHeight: 22

  ClippingRectangle {
    anchors.fill: parent
    radius: 5
    color: Qt.alpha(Colors.surfaceText, 0.1) // when there is no cover

    // the effect draws it
    Image {
      id: cover

      anchors.fill: parent
      source: Media.cover
      sourceSize.width: 300
      fillMode: Image.PreserveAspectCrop
      retainWhileLoading: true // don't flash between songs
      visible: false
    }

    MultiEffect {
      anchors.fill: parent
      visible: cover.status === Image.Ready || cover.status === Image.Loading
      source: cover
      autoPaddingEnabled: false // or the edges fade out
      blurEnabled: true
      blur: 1
      blurMax: 24
    }

    Rectangle {
      anchors.fill: parent
      color: Qt.alpha(Colors.surface, 0.65)
      visible: cover.status !== Image.Null
    }
  }

  Icon {
    id: icon

    anchors {
      left: parent.left
      leftMargin: 8
      verticalCenter: parent.verticalCenter
    }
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
