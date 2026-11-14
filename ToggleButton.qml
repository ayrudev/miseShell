import QtQuick

Rectangle {
  id: root

  required property string icon
  required property string text
  property bool checked: false
  readonly property color contentColor: checked ? Colors.surface : Colors.surfaceText

  signal clicked

  height: 40
  radius: 5
  color: checked ? Colors.primary : Qt.alpha(Colors.surfaceText, 0.1)

  Icon {
    id: iconImage

    anchors {
      left: parent.left
      leftMargin: 12
      verticalCenter: parent.verticalCenter
    }
    name: root.icon
    size: 18
    color: root.contentColor
  }

  StyledText {
    anchors {
      left: iconImage.right
      leftMargin: 10
      right: parent.right
      rightMargin: 8
      verticalCenter: parent.verticalCenter
    }
    text: root.text
    elide: Text.ElideRight
    color: root.contentColor
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
