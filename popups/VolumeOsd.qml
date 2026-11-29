import Quickshell.Services.Pipewire
import QtQuick
import qs.services

Osd {
  id: root

  required property PwNodeAudio audio // null while there is no output
  property bool quiet: false
  readonly property bool muted: audio?.muted ?? false

  value: audio?.volume ?? 0
  label: muted ? "Muted" : `${Math.round(value * 100)}%`
  barColor: muted ? Qt.alpha(Colors.surfaceText, 0.4) : Colors.primary

  Connections {
    target: root.audio
    enabled: !root.quiet

    function onVolumesChanged() {
      root.show();
    }

    function onMutedChanged() {
      root.show();
    }
  }
}
