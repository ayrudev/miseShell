import QtQuick

Item {
  id: root

  property bool quiet: false
  readonly property int count: Notifications.all.length

  signal clicked

  implicitWidth: 22
  implicitHeight: 22

  Icon {
    id: icon

    anchors.centerIn: parent
    name: Notifications.doNotDisturb ? "bell-slash" : "bell"
  }

  Rectangle {
    anchors {
      top: icon.top
      right: icon.right
      margins: -2
    }
    visible: Notifications.unread && root.count > 0
    width: 10
    height: 10
    radius: 5
    color: Colors.primary
    border.width: 2
    border.color: Colors.surface
  }

  Tooltip {
    text: {
      if (Notifications.doNotDisturb) {
        return "Do not disturb";
      }

      return root.count === 0 ? "No notifications" : root.count === 1 ? "1 notification" : `${root.count} notifications`;
    }
    hovered: mouseArea.containsMouse && !root.quiet
  }

  MouseArea {
    id: mouseArea

    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor

    onClicked: mouse => {
      if (mouse.button === Qt.LeftButton) {
        root.clicked();
      } else {
        Notifications.doNotDisturb = !Notifications.doNotDisturb;
      }
    }
  }
}
