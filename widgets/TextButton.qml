import QtQuick
import qs.services

Rectangle {
  id: root

  required property string text
  property string icon: ""
  property string shortcut: "" // only shown, the window handles the key
  property bool selected: false
  property color textColor: selected ? Colors.surface : Colors.surfaceText

  signal clicked

  width: content.width + 16
  height: 28
  radius: 5
  color: selected ? Colors.primary : Qt.alpha(Colors.surfaceText, 0.1)

  Row {
    id: content

    anchors.centerIn: parent
    spacing: 6

    Icon {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.icon !== ""
      name: root.icon
      color: root.textColor
    }

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      text: root.text
      color: root.textColor
    }

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.shortcut !== ""
      text: root.shortcut
      color: root.textColor
      opacity: 0.6
    }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
