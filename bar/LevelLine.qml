import QtQuick
import qs.services

Rectangle {
  id: root

  required property real level
  property color levelColor: Colors.surfaceText

  height: 2
  radius: 1
  color: Qt.alpha(Colors.surfaceText, 0.25)

  Rectangle {
    width: parent.width * Math.min(1, root.level)
    height: parent.height
    radius: parent.radius
    color: root.levelColor
  }
}
