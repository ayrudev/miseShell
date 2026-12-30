import QtQuick
import qs.services

Rectangle {
  id: root

  required property string text
  property string icon: ""
  property string shortcut: "" // only shown, the window handles the key
  property bool selected: false
  property int textSize: 12
  property color textColor: selected ? Colors.surface : Colors.surfaceText
  readonly property real textWidth: content.width + 16

  signal clicked

  width: textWidth
  height: 28
  radius: 5
  scale: press.value
  color: selected ? Colors.primary : Qt.alpha(Colors.surfaceText, mouseArea.containsMouse ? 0.2 : 0.1)

  PressScale {
    id: press
    area: mouseArea
  }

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
      font.pixelSize: root.textSize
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
    id: mouseArea
    anchors.fill: parent
    anchors.margins: pressed ? -4 : 0
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
