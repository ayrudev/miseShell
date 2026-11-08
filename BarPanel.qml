import Quickshell
import Quickshell.Hyprland
import QtQuick

// base for all the panels
PanelWindow {
  id: root

  required property var bar
  required property int cornerRadius
  required property int panelWidth
  property bool atRight: false // false: in the middle of the bar

  property bool open: false

  // children go in the column
  default property alias contents: column.data

  property real progress: open ? 1 : 0
  Behavior on progress {
    NumberAnimation {
      duration: 250
      easing.type: Easing.OutCubic
    }
  }

  anchors {
    bottom: true
    right: atRight
  }
  exclusiveZone: 0 // reserve no space, but stay inside the frame

  // room for the corners
  implicitWidth: panelWidth + cornerRadius * (atRight ? 1 : 2)
  implicitHeight: column.implicitHeight + 32 + cornerRadius
  color: "transparent"

  // keep the window around, creating it every time made the animation stutter
  mask: Region {
    item: panel
  }

  HyprlandFocusGrab {
    windows: [root, root.bar]
    active: root.open
    onCleared: root.open = false
  }

  FrameCorner {
    visible: root.atRight
    anchors {
      right: parent.right
      bottom: panel.top
    }
    radius: root.cornerRadius
  }

  // these stay in place and only sink in at the end
  FrameCorner {
    anchors.right: panel.left
    y: Math.max(panel.y, root.height - height)
    radius: root.cornerRadius
  }

  FrameCorner {
    visible: !root.atRight
    anchors.left: panel.right
    y: Math.max(panel.y, root.height - height)
    radius: root.cornerRadius
    mirrored: true
  }

  Rectangle {
    id: panel

    x: root.cornerRadius
    y: root.height - height * root.progress
    width: root.panelWidth
    height: root.height - root.cornerRadius
    topLeftRadius: root.cornerRadius
    topRightRadius: root.atRight ? 0 : root.cornerRadius
    color: Colors.surface

    Column {
      id: column

      anchors {
        top: parent.top
        left: parent.left
        right: parent.right
        margins: 16
      }
      spacing: 8
    }
  }
}
