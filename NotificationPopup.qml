import Quickshell
import Quickshell.Services.Notifications
import QtQuick

PanelWindow {
  id: root

  required property int cornerRadius
  readonly property int maxShown: 4 // more than this wait for their turn

  anchors {
    top: true
    right: true
  }
  exclusiveZone: 0 // reserve no space, but stay inside the frame
  implicitWidth: 340 + cornerRadius
  implicitHeight: 700 // always this tall, because resizing a window stutters
  color: "transparent"
  mask: Region {
    item: panel
  }

  NotificationServer {
    id: server

    actionsSupported: true
    imageSupported: true
    onNotification: notification => notification.tracked = true // or it's dropped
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
    radius: root.cornerRadius
    rotation: -90
  }

  Rectangle {
    id: panel

    x: root.cornerRadius
    width: root.width - root.cornerRadius
    height: list.count > 0 ? list.contentHeight + 24 : 0
    bottomLeftRadius: Math.min(height, root.cornerRadius)
    color: Colors.surface
    clip: true

    ListView {
      id: list

      anchors {
        top: parent.top
        left: parent.left
        right: parent.right
        margins: 12
      }
      height: root.height
      spacing: 8
      interactive: false

      model: ScriptModel {
        values: server.trackedNotifications.values.slice(0, root.maxShown)
      }

      delegate: NotificationCard {
        width: list.width
      }
    }
  }
}
