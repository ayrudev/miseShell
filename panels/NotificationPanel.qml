import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  panelWidth: 340
  atRight: true
  atTop: true
  onOpenChanged: Notifications.panelOpen = open

  IpcHandler {
    target: "notifications"

    function toggle(): void {
      root.open = !root.open;
    }
  }

  Item {
    width: parent.width
    height: 32

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      text: "Notifications"
    }

    Row {
      anchors.right: parent.right
      spacing: 6

      IconButton {
        width: 40
        icon: "minus-circle"
        selected: Notifications.doNotDisturb
        onClicked: Notifications.doNotDisturb = !Notifications.doNotDisturb
      }

      IconButton {
        width: 40
        icon: "trash"
        onClicked: Notifications.clear()
      }
    }
  }

  ListView {
    id: list

    width: parent.width
    height: 380
    clip: true
    spacing: 8
    boundsBehavior: Flickable.StopAtBounds

    model: ScriptModel {
      values: [...Notifications.all].reverse() // newest first
    }

    delegate: NotificationCard {
      width: list.width
    }

    remove: Transition {
      NumberAnimation {
        property: "leaving"
        to: 1
        duration: 200
        easing.type: Easing.InCubic
      }
    }

    displaced: Transition {
      NumberAnimation {
        property: "y"
        duration: 250
        easing.type: Easing.OutCubic
      }
    }

    StyledText {
      anchors.centerIn: parent
      visible: list.count === 0
      text: "No notifications"
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }
  }
}
