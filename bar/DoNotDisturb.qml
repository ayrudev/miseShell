import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  property bool quiet: false

  visible: Notifications.doNotDisturb
  implicitWidth: 22
  implicitHeight: 22

  HoverBackground {
    area: mouseArea
  }

  Icon {
    anchors.centerIn: parent
    name: "minus-circle"
  }

  Tooltip {
    text: "Do not disturb is on"
    hovered: mouseArea.containsMouse && !root.quiet
  }

  MouseArea {
    id: mouseArea

    anchors {
      fill: parent
      leftMargin: -6
      rightMargin: -6
      topMargin: -2
      bottomMargin: -2
    }
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: Notifications.doNotDisturb = false
  }
}
