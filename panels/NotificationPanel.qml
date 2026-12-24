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

  Connections {
    target: WindowFocus

    function onGoing() {
      root.open = false;
    }
  }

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

    IconButton {
      anchors.right: parent.right
      width: 40
      icon: "trash"
      enabled: Notifications.all.length > 0
      onClicked: Notifications.dismiss(Notifications.all)
    }
  }

  Flickable {
    id: list

    width: parent.width
    height: 380
    contentHeight: stacks.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    HoverHandler {
      id: hover
      parent: list // or it only covers the cards
    }

    NotificationList {
      id: stacks

      width: list.width
      groups: Notifications.groupsByApp(Notifications.all)
      notifications: Notifications.all
      hovered: hover.hovered && root.open
    }

    StyledText {
      parent: list
      anchors.centerIn: parent
      visible: Notifications.all.length === 0
      text: "No notifications"
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }
  }
}
