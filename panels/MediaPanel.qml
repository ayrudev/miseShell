import Quickshell.Services.Mpris
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  readonly property MprisPlayer player: Media.player

  panelWidth: 320
  onPlayerChanged: {
    if (!player) {
      open = false;
    }
  }

  MediaPlayer {
    width: parent.width
    active: root.open
  }
}
