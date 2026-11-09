import QtQuick

Rectangle {
  id: root

  required property string icon // a symbol from the Nerd Font
  property bool selected: false

  signal clicked

  height: 32
  radius: 5
  color: selected ? Colors.primary : Qt.alpha(Colors.surfaceText, 0.1)

  StyledText {
    anchors.centerIn: parent
    text: root.icon
    font.family: "FiraCode Nerd Font Propo"
    font.pixelSize: 18
    color: root.selected ? Colors.surface : Colors.surfaceText
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
