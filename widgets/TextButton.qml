import QtQuick
import qs.services

Rectangle {
  id: root

  required property string text
  property bool selected: false
  property color textColor: selected ? Colors.surface : Colors.surfaceText

  signal clicked

  width: label.width + 16
  height: 28
  radius: 5
  color: selected ? Colors.primary : Qt.alpha(Colors.surfaceText, 0.1)

  StyledText {
    id: label

    anchors.centerIn: parent
    text: root.text
    color: root.textColor
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
