import QtQuick

// lots of outlines on top of each other, much faster than a blur
Item {
  id: root

  required property real radius // of the thing's corners
  property bool inner: false
  property real strength: 0.5 // how dark it is at the edge

  readonly property int size: 16 // more than the corner radius wouldn't fit inside

  Repeater {
    model: root.size

    Rectangle {
      required property int index

      anchors {
        fill: parent
        margins: root.inner ? 0 : -border.width
      }
      color: "transparent"
      radius: root.inner ? root.radius : root.radius + border.width
      border.width: index + 1
      // makes it fade out slowly
      border.color: Qt.rgba(0, 0, 0, root.strength * (2 * (root.size - index) - 1) / (root.size * root.size))
    }
  }
}
