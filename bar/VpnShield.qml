import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  property bool quiet: false

  signal clicked

  visible: appear.value > 0
  scale: appear.value
  opacity: Math.min(1, appear.value)
  implicitWidth: 22
  implicitHeight: 22

  Appear {
    id: appear
    shown: Vpn.connected
  }

  HoverBackground {
    area: mouseArea
  }

  Icon {
    anchors.centerIn: parent
    name: "shield-check"
    color: Vpn.silent ? Colors.error : Colors.primary
  }

  Tooltip {
    text: Vpn.silent ? `${Vpn.current?.name} doesn't answer` : `VPN: ${Vpn.current?.name}`
    hovered: mouseArea.containsMouse && !root.quiet && appear.shown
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
    onClicked: root.clicked()
  }
}
