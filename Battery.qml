import Quickshell.Services.UPower
import QtQuick

Item {
  id: root

  readonly property UPowerDevice battery: UPower.displayDevice // all batteries as one
  readonly property real level: battery.percentage
  readonly property bool pluggedIn: !UPower.onBattery
  readonly property bool low: level <= 0.2 && !pluggedIn

  signal clicked

  visible: battery.ready && battery.isLaptopBattery
  implicitWidth: row.width
  implicitHeight: row.height

  Row {
    id: row

    spacing: 6

    Item {
      anchors.verticalCenter: parent.verticalCenter
      width: 24
      height: 11

      Rectangle {
        id: outline

        width: 22
        height: parent.height
        radius: 3
        color: "transparent"
        border.width: 1
        border.color: root.low ? Colors.error : Colors.surfaceText

        Rectangle {
          x: 2
          y: 2
          width: (parent.width - 4) * root.level
          height: parent.height - 4
          radius: 1
          color: root.low ? Colors.error : root.pluggedIn ? Colors.primary : Colors.surfaceText
        }
      }

      Rectangle {
        anchors {
          left: outline.right
          verticalCenter: parent.verticalCenter
        }
        width: 2
        height: 5
        color: outline.border.color
      }
    }

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      text: `${Math.round(root.level * 100)}%`
      color: root.low ? Colors.error : Colors.surfaceText
    }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
