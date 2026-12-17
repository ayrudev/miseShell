import Quickshell
import QtQuick
import qs.services
import qs.widgets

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

    Behavior on height {
      NumberAnimation {
        duration: 250
        easing.type: Easing.OutCubic
      }
    }

    SharpEdges {
      atTop: true
      atRight: true
    }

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
        values: Notifications.popups.slice(0, root.maxShown)
      }

      delegate: NotificationCard {
        width: list.width
        inPopup: true
      }

      add: Transition {
        NumberAnimation {
          property: "x"
          from: list.width
          to: 0
          duration: 250
          easing.type: Easing.OutCubic
        }
        NumberAnimation {
          property: "opacity"
          from: 0
          to: 1
          duration: 250
        }
      }

      remove: Transition {
        NumberAnimation {
          property: "leaving"
          to: 1
          duration: 200
          easing.type: Easing.InCubic
        }
        NumberAnimation {
          property: "opacity"
          to: 0
          duration: 200
        }
      }

      displaced: Transition {
        NumberAnimation {
          property: "y"
          duration: 250
          easing.type: Easing.OutCubic
        }
        // if it was still coming in
        NumberAnimation {
          property: "x"
          to: 0
          duration: 150
        }
        NumberAnimation {
          property: "opacity"
          to: 1
          duration: 150
        }
      }
    }
  }
}
