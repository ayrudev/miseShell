import QtQuick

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
    anchors {
      left: parent.left
      right: parent.right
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

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onPressed: mouse => root.move(mouse.x / width)
    onPositionChanged: mouse => root.move(mouse.x / width) // only while pressed
    onWheel: wheel => root.move(root.value + wheel.angleDelta.y / 120 * 0.05)
  }
}
