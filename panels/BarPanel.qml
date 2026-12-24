import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

// base for all the panels
PanelWindow {
  id: root

  required property var bar
  required property int cornerRadius
  required property int panelWidth
  // default is bottom middle
  property int fromLeft: -1 // distance from the left border
  property bool atRight: false
  property bool atTop: false

  property bool open: false
  property bool modal: false // clicking somewhere else doesn't close it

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
    top: atTop
    bottom: !atTop
    left: fromLeft >= 0
    right: atRight
  }
  margins.left: Math.max(0, fromLeft - cornerRadius)
  exclusiveZone: 0 // reserve no space, but stay inside the frame
  // Exclusive closes the panel right away, and so does changing this while it's open
  WlrLayershell.keyboardFocus: open && !modal ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  // the ones with a search field move it there
  onOpenChanged: {
    if (open && !modal) {
      nothing.forceActiveFocus();
    }
  }

  // room for the corners
  implicitWidth: panelWidth + cornerRadius * (atRight ? 1 : 2)
  implicitHeight: column.implicitHeight + 32 + cornerRadius
  color: "transparent"

  // keep the window around, creating it every time made the animation stutter
  mask: Region {
    item: panel
  }

  HyprlandFocusGrab {
    windows: barTimer.done ? [root, root.bar] : [root]
    active: root.open && !root.modal
    onCleared: root.open = false
  }

  // hyprland gives the keyboard to any window in the grab, so only add the bar later
  Timer {
    id: barTimer

    property bool done: false

    interval: 100
    running: root.open
    onTriggered: done = true
    onRunningChanged: {
      if (running) {
        done = false;
      }
    }
  }

  // goes past the frame so there are no corners on that side
  Shadow {
    anchors {
      fill: panel
      topMargin: root.atTop ? -root.cornerRadius : 0
      bottomMargin: root.atTop ? 0 : -root.cornerRadius
      rightMargin: root.atRight ? -root.cornerRadius : 0
    }
    radius: root.cornerRadius
    opacity: Math.min(1, root.progress * panel.height / size) // none while it's hidden
  }

  FrameCorner {
    visible: root.atRight
    anchors.right: parent.right
    y: root.atTop ? panel.y + panel.height : panel.y - height
    radius: root.cornerRadius
    rotation: root.atTop ? -90 : 0 // -90: fill the top right corner instead
  }

  // these stay in place and only sink in at the end
  FrameCorner {
    anchors.right: panel.left
    y: root.atTop ? Math.min(0, panel.y + panel.height - height) : Math.max(panel.y, root.height - height)
    radius: root.cornerRadius
    rotation: root.atTop ? -90 : 0
  }

  FrameCorner {
    visible: !root.atRight
    anchors.left: panel.right
    y: root.atTop ? Math.min(0, panel.y + panel.height - height) : Math.max(panel.y, root.height - height)
    radius: root.cornerRadius
    mirrored: !root.atTop
    rotation: root.atTop ? 180 : 0 // 180: fill the top left corner instead
  }

  Rectangle {
    id: panel

    // the window is a bit late when the content grows, and it would stick out while closed
    readonly property real hiddenHeight: Math.max(height, column.implicitHeight + 32)

    x: root.cornerRadius
    y: root.atTop ? hiddenHeight * (root.progress - 1) : root.height - height * root.progress
    width: root.panelWidth
    height: root.height - root.cornerRadius
    topLeftRadius: root.atTop ? 0 : root.cornerRadius
    topRightRadius: root.atTop || root.atRight ? 0 : root.cornerRadius
    bottomLeftRadius: root.atTop ? root.cornerRadius : 0
    bottomRightRadius: root.atTop && !root.atRight ? root.cornerRadius : 0
    color: Colors.surface

    SharpEdges {
      atTop: root.atTop
      atBottom: !root.atTop
      atRight: root.atRight
    }

    // gets the keys that nothing inside wants, also after a field disappears
    FocusScope {
      anchors {
        fill: parent
        margins: 16
      }
      Keys.onEscapePressed: {
        if (!root.modal) {
          root.open = false;
        }
      }

      Item {
        id: nothing
      }

      Column {
        id: column
        width: parent.width
        spacing: 8
      }
    }
  }
}
