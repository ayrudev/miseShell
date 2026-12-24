import QtQuick
import qs.services

Rectangle {
  required property MouseArea area

  anchors.fill: area
  radius: 5
  color: Qt.alpha(Colors.surfaceText, 0.12)
  opacity: area.containsMouse ? 1 : 0

  Behavior on opacity {
    NumberAnimation {
      duration: 150
    }
  }
}
