import Quickshell
import QtQuick

ShellRoot {
  id: root

  readonly property int frameThickness: 10
  readonly property int barHeight: 30
  readonly property int cornerRadius: 16

  PanelWindow {
    anchors {
      top: true
      bottom: true
      left: true
      right: true
    }
    color: "transparent"

    // cover the reserved space too
    exclusionMode: ExclusionMode.Ignore

    // only the bar takes clicks
    mask: Region {
      item: bar
    }

    // just a hollow rectangle with a huge border, most of it is off screen
    Rectangle {
      anchors {
        fill: parent
        topMargin: root.frameThickness - border.width
        leftMargin: root.frameThickness - border.width
        rightMargin: root.frameThickness - border.width
        bottomMargin: root.barHeight - border.width
      }
      color: "transparent"
      border.width: 50
      border.color: Colors.surface

      // radius is the outer corner, inner = radius - border.width
      radius: border.width + root.cornerRadius
    }

    Item {
      id: bar

      anchors {
        left: parent.left
        right: parent.right
        bottom: parent.bottom
      }
      height: root.barHeight

      Text {
        anchors.centerIn: parent

        text: "hello world"
        color: Colors.surfaceText
      }
    }
  }
}
