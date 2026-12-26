import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  required property string title
  property string error: ""
  property bool hasSwitch: false
  property bool checked: false

  signal back
  signal toggled

  width: parent.width
  height: 28

  IconButton {
    id: backButton

    width: 28
    height: 28
    icon: "caret-left"
    onClicked: root.back()
  }

  StyledText {
    anchors {
      left: backButton.right
      leftMargin: 10
      right: errorText.left
      rightMargin: 8
      verticalCenter: parent.verticalCenter
    }
    text: root.title
    textFormat: Text.PlainText // can be the name of a network
    elide: Text.ElideRight
  }

  StyledText {
    id: errorText

    anchors {
      right: parent.right
      rightMargin: root.hasSwitch ? onOff.width + 14 : 0
      verticalCenter: parent.verticalCenter
    }
    text: root.error
    color: Colors.error
  }

  Switch {
    id: onOff

    anchors {
      right: parent.right
      rightMargin: 4
      verticalCenter: parent.verticalCenter
    }
    visible: root.hasSwitch
    checked: root.checked
    onClicked: root.toggled()
  }
}
