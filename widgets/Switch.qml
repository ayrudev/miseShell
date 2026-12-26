import QtQuick
import qs.services

// an on/off switch
Rectangle {
  id: root

  required property bool checked

  signal clicked

  implicitWidth: 36
  implicitHeight: 20
  radius: height / 2
  color: checked ? Colors.primary : Qt.alpha(Colors.surfaceText, mouseArea.containsMouse ? 0.2 : 0.1)

  Behavior on color {
    ColorAnimation {
      duration: 150
    }
  }

  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    x: root.checked ? parent.width - width - 4 : 4
    width: 12
    height: 12
    radius: 6
    color: root.checked ? Colors.surface : Qt.alpha(Colors.surfaceText, 0.6)

    Behavior on x {
      NumberAnimation {
        duration: 150
        easing.type: Easing.OutCubic
      }
    }
  }

  MouseArea {
    id: mouseArea

    anchors.fill: parent
    anchors.margins: -4 // a bit bigger, so it's easy to hit
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
