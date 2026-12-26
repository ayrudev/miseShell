import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

PanelWindow {
  id: root

  required property real value
  required property string label
  required property string icon
  property color barColor: Colors.primary

  property bool open: false

  // without this the start of the slide is cut off
  property real progress: open && backingWindowVisible ? 1 : 0
  Behavior on progress {
    NumberAnimation {
      duration: 250
      easing.type: Easing.OutCubic
    }
  }

  anchors.bottom: true
  exclusiveZone: WindowFocus.fullscreen ? -1 : 0 // stays above the bar when there is one
  implicitWidth: 240 + 2 * shadow.size
  implicitHeight: 60 + shadow.size // the popup, a gap of 20 below it, and its shadow
  color: "transparent"
  mask: Region {}
  visible: open || progress > 0 // stays until the popup has slid back in

  // show over fullscreen windows too
  WlrLayershell.layer: WlrLayer.Overlay

  function show() {
    // skip the first change, that's just the shell starting
    if (startupTimer.running) {
      return;
    }

    open = true;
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
    onTriggered: root.open = false
  }

  Shadow {
    id: shadow
    anchors.fill: popup
    radius: popup.radius
    opacity: root.progress
  }

  Rectangle {
    id: popup

    x: shadow.size
    y: shadow.size + 60 * (1 - root.progress)
    width: 240
    height: 40
    radius: height / 2
    color: Colors.surface

    Icon {
      id: iconImage

      anchors {
        left: parent.left
        leftMargin: 16
        verticalCenter: parent.verticalCenter
      }
      name: root.icon
    }

    Rectangle {
      anchors {
        left: iconImage.right
        right: labelText.left
        leftMargin: 10
        rightMargin: 12
        verticalCenter: parent.verticalCenter
      }
      height: 4
      radius: 2
      color: Qt.alpha(Colors.surfaceText, 0.2)

      Rectangle {
        width: parent.width * Math.min(1, root.value)
        height: parent.height
        radius: parent.radius
        color: root.barColor

        Behavior on width {
          NumberAnimation {
            duration: 100
          }
        }
      }
    }

    StyledText {
      id: labelText

      anchors {
        right: parent.right
        rightMargin: 18
        verticalCenter: parent.verticalCenter
      }
      width: 44 // fixed, so the track doesn't resize with the text
      horizontalAlignment: Text.AlignRight
      text: root.label
    }
  }
}
