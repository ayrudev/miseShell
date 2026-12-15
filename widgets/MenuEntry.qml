import QtQuick
import qs.services

Rectangle {
  id: root

  required property string text
  property string icon: ""
  property bool checked: false
  property bool hasMore: false // opens another menu, shows an arrow
  property color textColor: Colors.surfaceText

  signal clicked

  width: parent.width
  height: 28
  opacity: enabled ? 1 : 0.4
  radius: 5
  color: Qt.alpha(Colors.surfaceText, mouseArea.containsMouse ? 0.12 : 0)

  Icon {
    id: iconImage

    anchors {
      left: parent.left
      leftMargin: 8
      verticalCenter: parent.verticalCenter
    }
    visible: root.icon !== ""
    name: root.icon
    size: 14
  }

  StyledText {
    anchors {
      left: iconImage.visible ? iconImage.right : parent.left
      leftMargin: iconImage.visible ? 6 : 10
      right: parent.right
      rightMargin: root.checked || root.hasMore ? 26 : 8
      verticalCenter: parent.verticalCenter
    }
    text: root.text
    textFormat: Text.PlainText // apps choose their own texts
    elide: Text.ElideRight
    color: root.textColor
  }

  Icon {
    anchors {
      right: parent.right
      rightMargin: 8
      verticalCenter: parent.verticalCenter
    }
    visible: root.checked || root.hasMore
    name: root.hasMore ? "caret-right" : "check"
    size: 14
    color: root.hasMore ? Colors.surfaceText : Colors.primary
  }

  MouseArea {
    id: mouseArea

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
