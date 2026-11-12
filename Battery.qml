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
  implicitWidth: label.width
  implicitHeight: 22

  StyledText {
    id: label

    anchors.verticalCenter: parent.verticalCenter
    text: `${Math.round(root.level * 100)}%`
    color: root.low ? Colors.error : Colors.surfaceText
  }

  LevelLine {
    anchors.bottom: parent.bottom
    width: parent.width
    level: root.level
    levelColor: root.low ? Colors.error : root.pluggedIn ? Colors.primary : Colors.surfaceText
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
