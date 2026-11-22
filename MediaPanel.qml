import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick

BarPanel {
  id: root

  readonly property MprisPlayer player: Media.player

  panelWidth: 320

  onPlayerChanged: {
    if (!player) {
      open = false;
    }
  }

  ClippingRectangle {
    width: parent.width
    height: width
    radius: 8
    color: Qt.alpha(Colors.surfaceText, 0.1)

    Icon {
      anchors.centerIn: parent
      visible: image.status === Image.Null || image.status === Image.Error
      name: "music-notes"
      size: 64
      opacity: 0.6
    }

    Image {
      id: image

      anchors.fill: parent
      source: root.player?.trackArtUrl ?? ""
      sourceSize.height: height * Screen.devicePixelRatio
      fillMode: Image.PreserveAspectCrop
      retainWhileLoading: true // don't flash between songs
    }
  }

  Column {
    width: parent.width
    topPadding: 4
    spacing: 4

    StyledText {
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      text: root.player?.trackTitle || root.player?.identity || ""
      textFormat: Text.PlainText
      font.bold: true
      elide: Text.ElideRight
    }

    StyledText {
      width: parent.width
      visible: text !== ""
      horizontalAlignment: Text.AlignHCenter
      text: root.player?.trackArtist ?? ""
      textFormat: Text.PlainText
      elide: Text.ElideRight
    }

    StyledText {
      width: parent.width
      visible: text !== ""
      horizontalAlignment: Text.AlignHCenter
      text: root.player?.trackAlbum ?? ""
      textFormat: Text.PlainText
      color: Qt.alpha(Colors.surfaceText, 0.6)
      font.pixelSize: 12
      elide: Text.ElideRight
    }
  }

  Row {
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 8

    IconButton {
      width: 48
      icon: "skip-back"
      enabled: root.player?.canGoPrevious ?? false
      opacity: enabled ? 1 : 0.4
      onClicked: root.player.previous()
    }

    IconButton {
      width: 64
      icon: root.player?.isPlaying ? "pause" : "play"
      selected: true
      enabled: root.player?.canTogglePlaying ?? false
      opacity: enabled ? 1 : 0.4
      onClicked: root.player.togglePlaying()
    }

    IconButton {
      width: 48
      icon: "skip-forward"
      enabled: root.player?.canGoNext ?? false
      opacity: enabled ? 1 : 0.4
      onClicked: root.player.next()
    }
  }
}
