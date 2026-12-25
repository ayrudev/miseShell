import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import QtQuick
import qs.services

Column {
  id: root

  property bool active: true // false while it isn't visible, to save work
  property bool compact: false // only the song, without the other players and tabs

  property bool coverShown: true
  readonly property alias cover: coverBox

  readonly property MprisPlayer player: Media.player
  readonly property real length: player?.lengthSupported ? player.length : 0
  property real target: -1 // where you dragged the slider to, from 0 to 1

  spacing: 8
  onPlayerChanged: target = -1

  component PanelTooltip: Tooltip {
    maxWidth: 260
    color: Qt.tint(Colors.surface, Qt.alpha(Colors.surfaceText, 0.2))
  }

  function formatTime(seconds) {
    const whole = Math.floor(seconds);
    const hours = Math.floor(whole / 3600);
    const minutes = Math.floor(whole / 60) % 60;
    const rest = String(whole % 60).padStart(2, "0");
    return hours > 0 ? `${hours}:${String(minutes).padStart(2, "0")}:${rest}` : `${minutes}:${rest}`;
  }

  // players don't send position updates, so ask
  Timer {
    interval: 1000
    running: root.active && (root.player?.isPlaying ?? false)
    repeat: true
    triggeredOnStart: true
    onTriggered: root.player.positionChanged()
  }

  // only seek once it stops, or the sound stutters
  Timer {
    id: seekTimer

    interval: 150
    onTriggered: {
      if (root.player?.canSeek) {
        root.player.position = root.target * root.length;
      }

      root.target = -1;
    }
  }

  Row {
    z: 1 // the tooltip goes over the cover
    visible: Media.players.length > 1 && !root.compact
    spacing: 6

    Repeater {
      model: ScriptModel {
        values: Media.players
      }

      Rectangle {
        id: playerButton

        required property MprisPlayer modelData

        width: 40
        height: 32
        radius: 5
        scale: press.value
        color: modelData === root.player ? Colors.primary : Qt.alpha(Colors.surfaceText, playerArea.containsMouse ? 0.2 : 0.1)

        PressScale {
          id: press
          area: playerArea
        }

        AppIcon {
          anchors.centerIn: parent
          width: 20
          height: 20
          name: playerButton.modelData?.identity || "?"
          icon: {
            DesktopEntries.applications.values; // look again once the apps have loaded
            return DesktopEntries.heuristicLookup(playerButton.modelData?.desktopEntry || playerButton.modelData?.identity || "")?.icon ?? "";
          }
        }

        PanelTooltip {
          below: true
          text: Media.describe(playerButton.modelData)
          hovered: playerArea.containsMouse
        }

        MouseArea {
          id: playerArea

          anchors.fill: parent
          anchors.margins: pressed ? -4 : 0
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Media.picked = playerButton.modelData
        }
      }
    }
  }

  ClippingRectangle {
    id: coverBox

    opacity: root.coverShown ? 1 : 0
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
      source: Media.cover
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
      elide: Text.ElideRight
    }
  }

  // live streams have no length
  Item {
    visible: root.length > 0
    width: parent.width
    height: 46

    WaveSlider {
      id: slider

      width: parent.width
      playing: root.active && (root.player?.isPlaying ?? false)
      enabled: root.player?.canSeek ?? false
      value: root.target >= 0 ? root.target : root.length > 0 ? (root.player?.position ?? 0) / root.length : 0
      onMoved: newValue => {
        root.target = newValue;
        seekTimer.restart();
      }
    }

    StyledText {
      anchors {
        left: parent.left
        bottom: parent.bottom
      }
      text: root.formatTime(slider.value * root.length)
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }

    StyledText {
      anchors {
        right: parent.right
        bottom: parent.bottom
      }
      text: root.formatTime(root.length)
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }
  }

  Row {
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 8

    IconButton {
      width: 48
      icon: "skip-back"
      enabled: root.player?.canGoPrevious ?? false
      onClicked: root.player.previous()
    }

    IconButton {
      width: 64
      customIcon: PlayIcon {
        playing: root.player?.isPlaying ?? false
        color: Colors.surface
      }
      selected: true
      enabled: root.player?.canTogglePlaying ?? false
      onClicked: root.player.togglePlaying()
    }

    IconButton {
      width: 48
      icon: "skip-forward"
      enabled: root.player?.canGoNext ?? false
      onClicked: root.player.next()
    }
  }

  // can only pause the one the browser shows, mute the others
  StyledText {
    visible: Media.otherTabs.length > 0 && !root.compact
    topPadding: 4
    text: "Other tabs"
    color: Qt.alpha(Colors.surfaceText, 0.6)
  }

  Repeater {
    model: ScriptModel {
      values: root.compact ? [] : Media.otherTabs
    }

    Item {
      id: tabRow

      required property PwNode modelData
      readonly property PwNodeAudio audio: modelData?.ready ? modelData.audio : null

      width: parent.width
      height: 28

      StyledText {
        anchors {
          left: parent.left
          right: muteButton.left
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: Media.tabName(tabRow.modelData)
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Qt.alpha(Colors.surfaceText, tabRow.audio?.muted ? 0.5 : 1) // opacity would fade the tooltip too

        PanelTooltip {
          text: Media.tabName(tabRow.modelData)
          hovered: tabArea.containsMouse
        }

        MouseArea {
          id: tabArea

          anchors.fill: parent
          hoverEnabled: true
        }
      }

      IconButton {
        id: muteButton

        anchors.right: parent.right
        width: 40
        height: 28
        icon: tabRow.audio?.muted ? "speaker-x" : "speaker-high"
        onClicked: {
          if (tabRow.audio) {
            Media.toggleMute(tabRow.modelData);
          }
        }
      }
    }
  }
}
