import QtQuick

// fills the bottom right corner, rotate it for the others
Item {
  id: root

  required property int radius

  width: radius
  height: radius
  clip: true

  // same trick as the frame in shell.qml
  Rectangle {
    anchors {
      fill: parent
      topMargin: -border.width - 2 * root.radius
      leftMargin: -border.width - 2 * root.radius
      rightMargin: -border.width
      bottomMargin: -border.width
    }
    color: "transparent"
    border.width: 50
    border.color: Colors.surface
    radius: border.width + root.radius
  }
}
