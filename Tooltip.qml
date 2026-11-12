import QtQuick

Rectangle {
  id: root

  required property string text
  required property bool shown

  anchors {
    bottom: parent.top
    bottomMargin: 12
    right: parent.right // grow to the left, away from the screen's edge
  }
  width: label.width + 20
  height: 28
  radius: 8
  color: Colors.surface
  opacity: shown ? 1 : 0
  visible: opacity > 0

  Behavior on opacity {
    NumberAnimation {
      duration: 150
    }
  }

  StyledText {
    id: label

    anchors.centerIn: parent
    text: root.text
    textFormat: Text.PlainText // network and device names can contain anything
  }
}
