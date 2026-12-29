import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  property bool asking: false // waiting for the second click to clear everything

  panelWidth: 340
  atRight: true
  atTop: true
  onOpenChanged: {
    asking = false;
    Notifications.panelOpen = open;
  }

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
    z: 1 // the tooltip goes over the list
    width: parent.width
    height: 32

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      text: "Notifications"
    }

    IconButton {
      id: quietButton

      anchors {
        right: clearButton.left
        rightMargin: 6
      }
      width: 40
      customIcon: DoNotDisturbIcon {
        color: quietButton.selected ? Colors.surface : Colors.surfaceText
        active: Notifications.doNotDisturb
      }
      selected: Notifications.doNotDisturb
      tooltip: "Do not disturb"
      tooltipBelow: true
      onClicked: Notifications.doNotDisturb = !Notifications.doNotDisturb
    }

    IconButton {
      id: clearButton

      anchors.right: parent.right
      width: 40
      icon: "trash"
      enabled: Notifications.all.length > 0
      selected: root.asking
      selectedColor: Colors.error
      onEnabledChanged: root.asking = false // the last one went away
      onClicked: {
        const sure = root.asking;
        root.asking = !sure;

        if (sure) {
          Notifications.dismiss(Notifications.all);
        }
      }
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
