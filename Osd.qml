import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
  id: root

  required property real value
  required property string label
  property color barColor: Colors.primary

  anchors.bottom: true
  margins.bottom: 20
  exclusiveZone: 0 // reserve no space, but stay above the bar
  implicitWidth: 240
  implicitHeight: 40
  color: "transparent"
  mask: Region {}
  visible: false

  // show over fullscreen windows too
  WlrLayershell.layer: WlrLayer.Overlay

  function show() {
    // skip the first change, that's just the shell starting
    if (startupTimer.running) {
      return;
    }

    visible = true;
    hideTimer.restart();
  }

  Timer {
    id: startupTimer
    interval: 1000
    running: true
  }

  Timer {
    id: hideTimer
    interval: 1500
    onTriggered: root.visible = false
  }

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: Colors.surface

    Rectangle {
      anchors {
        left: parent.left
        right: labelText.left
        leftMargin: 18
        rightMargin: 12
        verticalCenter: parent.verticalCenter
      }
      height: 6
      radius: 3
      color: Qt.alpha(Colors.surfaceText, 0.2)

      Rectangle {
        width: parent.width * Math.min(1, root.value)
        height: parent.height
        radius: parent.radius
        color: root.barColor
      }
    }

    Text {
      id: labelText

      anchors {
        right: parent.right
        rightMargin: 18
        verticalCenter: parent.verticalCenter
      }
      width: 44 // fixed, so the track doesn't resize with the text
      horizontalAlignment: Text.AlignRight
      text: root.label
      color: Colors.surfaceText
    }
  }
}
