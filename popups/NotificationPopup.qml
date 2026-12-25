import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

PanelWindow {
  id: root

  required property int cornerRadius
  readonly property int maxShown: 4 // more than this wait for their turn

  // only while there's something to show, a window on top slows games down
  readonly property bool overFullscreen: (ToplevelManager.activeToplevel?.fullscreen ?? false) && (list.groups.length > 0 || panel.height > 0)

  anchors {
    top: true
    right: true
  }
  // reserve no space, but stay inside the frame. fullscreen windows cover the frame, so
  // there it comes out of the edge of the screen
  exclusiveZone: overFullscreen ? -1 : 0
  WlrLayershell.layer: overFullscreen ? WlrLayer.Overlay : WlrLayer.Top
  implicitWidth: 340 + cornerRadius
  implicitHeight: 700 // always this tall, because resizing a window stutters
  color: "transparent"
  mask: Region {
    item: panel
  }

  // goes past the frame so there are no corners on that side
  Shadow {
    anchors {
      fill: panel
      topMargin: -root.cornerRadius
      rightMargin: -root.cornerRadius
    }
    radius: panel.bottomLeftRadius
    opacity: Math.min(1, panel.height / size)
  }

  FrameCorner {
    anchors.right: panel.left
    y: Math.min(0, panel.height - height)
    radius: root.cornerRadius
    rotation: -90 // fill the top right corner
  }

  FrameCorner {
    anchors {
      right: parent.right
      top: panel.bottom
    }
    visible: panel.height > 0
    // there's no frame corner behind it over fullscreen, so it can't just disappear
    radius: root.overFullscreen ? Math.min(root.cornerRadius, panel.height) : root.cornerRadius
    rotation: -90
  }

  Rectangle {
    id: panel

    x: root.cornerRadius
    width: root.width - root.cornerRadius
    height: list.groups.length > 0 ? list.height + 24 : 0
    bottomLeftRadius: Math.min(height, root.cornerRadius)
    color: Colors.surface
    clip: true

    HoverHandler {
      id: panelHover
    }

    Behavior on height {
      enabled: !list.moving

      NumberAnimation {
        duration: 250
        easing.type: Easing.OutCubic
      }
    }

    SharpEdges {
      atTop: true
      atRight: true
    }

    NotificationList {
      id: list

      anchors {
        top: parent.top
        left: parent.left
        right: parent.right
        margins: 12
      }
      groups: Notifications.groups(Notifications.popups).slice(0, root.maxShown)
      notifications: Notifications.popups
      hovered: panelHover.hovered
      inPopup: true
      maxCards: 6 // it has to fit, the others are in the panel
    }
  }
}
