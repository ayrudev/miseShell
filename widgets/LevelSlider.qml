import QtQuick
import qs.services

// only sends moved(), whoever uses it changes the value
Item {
  id: root

  property real value: 0
  property color barColor: Colors.primary

  signal moved(real newValue)

  function move(newValue) {
    moved(Math.max(0, Math.min(1, newValue)));
  }

  implicitHeight: 16 // taller than the bar, so it's easy to grab

  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    width: Math.max(0, handle.middle - handle.gap)
    height: 4
    radius: 2
    color: root.barColor
  }

  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    x: handle.middle + handle.gap
    width: Math.max(0, root.width - x)
    height: 4
    radius: 2
    color: Qt.alpha(Colors.surfaceText, 0.2)
  }

  SliderHandle {
    id: handle

    readonly property real middle: root.width * Math.min(1, root.value)

    x: middle - width / 2
    anchors.verticalCenter: parent.verticalCenter
    color: root.barColor
    grabbed: mouseArea.containsMouse || mouseArea.pressed
  }

  MouseArea {
    id: mouseArea

    anchors.fill: parent
    hoverEnabled: true // otherwise it only notices the mouse while pressed
    cursorShape: Qt.PointingHandCursor
    onPressed: mouse => root.move(mouse.x / width)
    onPositionChanged: mouse => {
      // also runs without a click because of hoverEnabled
      if (pressed) {
        root.move(mouse.x / width);
      }
    }
    onWheel: wheel => root.move(root.value + wheel.angleDelta.y / 120 * 0.05)
  }
}
