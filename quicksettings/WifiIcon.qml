import QtQuick
import qs.widgets

Icon {
  id: root

  required property int bars
  property bool connecting: false
  property bool disconnecting: false
  property bool connected: false

  readonly property var levels: ["wifi-none", "wifi-low", "wifi-medium", "wifi-high"]
  readonly property var steps: connecting ? [0, 1, 2, 3, 2, 1] : [3, 2, 1, 0]
  property int step: 0
  property bool ready: false

  name: levels[timer.running ? steps[step % steps.length] : bars]

  Component.onCompleted: ready = true
  onConnectedChanged: {
    // not when the list just opened
    if (connected && ready) {
      bounce.restart();
    }
  }

  Bounce {
    id: bounce
    target: root
  }

  Timer {
    id: timer

    interval: 180
    repeat: true
    running: root.visible && (root.connecting || root.disconnecting)
    onRunningChanged: root.step = 0
    onTriggered: root.step++
  }
}
