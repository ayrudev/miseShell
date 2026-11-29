import QtQuick
import qs.services
import qs.widgets

Rectangle {
  id: root

  required property string text
  property bool checked: false
  property color textColor: Colors.surfaceText

  signal clicked

  width: parent.width
  height: 28
  radius: 5
  color: Qt.alpha(Colors.surfaceText, mouseArea.containsMouse ? 0.12 : 0)

  StyledText {
    anchors {
      left: parent.left
      leftMargin: 10
      verticalCenter: parent.verticalCenter
    }
    text: root.text
    color: root.textColor
  }

  Icon {
    anchors {
      right: parent.right
      rightMargin: 8
      verticalCenter: parent.verticalCenter
    }
    visible: root.checked
    name: "check"
    size: 14
    color: Colors.primary
  }

  MouseArea {
    id: mouseArea

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
