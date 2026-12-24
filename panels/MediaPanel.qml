import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import qs.services
import qs.widgets

BarPanel {
  id: root

  readonly property MprisPlayer player: Media.player
  readonly property real growth: Math.min(1, progress) // without the bounce

  panelWidth: 320
  onOpenChanged: {
    if (open) {
      player?.positionChanged(); // or it shows the time from when it was last open
    }
  }
  onPlayerChanged: {
    if (!player) {
      open = false;
    }
  }

  MediaPlayer {
    id: mediaPlayer
    width: parent.width
    active: root.open && root.growth === 1 // starting cava takes a moment
    coverShown: root.growth === 1
  }

  // the button's blurred background turns into the cover
  overlay: ClippingRectangle {
    id: flyingCover

    visible: root.growth < 1
    x: root.mix(0, 16, root.growth)
    y: root.mix(0, 16 + mediaPlayer.cover.y, root.growth)
    width: root.mix(root.growsFrom.width, mediaPlayer.cover.width, root.growth)
    height: root.mix(root.growsFrom.height, mediaPlayer.cover.height, root.growth)
    radius: root.mix(5, 8, root.growth)
    color: Qt.alpha(Colors.surfaceText, 0.1)

    // the same as in the button, only stretched. blurring it again for every size made
    // it stutter
    Item {
      width: root.growsFrom.width
      height: root.growsFrom.height
      transform: Scale {
        xScale: flyingCover.width / root.growsFrom.width
        yScale: flyingCover.height / root.growsFrom.height
      }

      Image {
        id: smallCover

        anchors.fill: parent
        source: Media.cover
        sourceSize.width: 300
        fillMode: Image.PreserveAspectCrop
        retainWhileLoading: true
        visible: false
      }

      MultiEffect {
        anchors.fill: parent
        visible: smallCover.status === Image.Ready || smallCover.status === Image.Loading
        source: smallCover
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 24
      }
    }

    Image {
      id: cover

      anchors.fill: parent
      source: Media.cover
      sourceSize.height: mediaPlayer.cover.height * Screen.devicePixelRatio
      fillMode: Image.PreserveAspectCrop
      retainWhileLoading: true
      opacity: Math.min(1, 2 * root.growth)
    }

    Rectangle {
      anchors.fill: parent
      color: Qt.alpha(Colors.surface, 0.65 * (1 - root.growth))
      visible: cover.status !== Image.Null
    }

    Row {
      x: 8
      y: (root.growsFrom.height - height) / 2
      spacing: 6
      opacity: Math.max(0, 1 - 3 * root.growth)

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: root.player?.isPlaying ? "music-notes" : "pause"
      }

      StyledText {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 240)
        text: root.player?.trackTitle || root.player?.identity || ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        opacity: root.player?.isPlaying ? 1 : 0.6
      }
    }
  }
}
