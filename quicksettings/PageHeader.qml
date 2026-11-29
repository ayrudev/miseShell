import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  required property string title
  property string error: ""

  signal back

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
      verticalCenter: parent.verticalCenter
    }
    text: root.error
    color: Colors.error
  }
}
