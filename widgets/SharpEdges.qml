import QtQuick
import qs.services

// rounded rectangles have soft edges even where they're straight, so the shadow showed
// as a thin line
Item {
  id: root

  property bool atTop: false
  property bool atBottom: false
  property bool atLeft: false
  property bool atRight: false

  anchors.fill: parent

  Rectangle {
    visible: root.atTop
    width: parent.width
    height: 1
    color: Colors.surface
  }

  Rectangle {
    visible: root.atBottom
    anchors.bottom: parent.bottom
    width: parent.width
    height: 1
    color: Colors.surface
  }

  Rectangle {
    visible: root.atLeft
    width: 1
    height: parent.height
    color: Colors.surface
  }

  Rectangle {
    visible: root.atRight
    anchors.right: parent.right
    width: 1
    height: parent.height
    color: Colors.surface
  }
}
