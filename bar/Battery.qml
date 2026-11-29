import Quickshell.Services.UPower
import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  property bool quiet: false
  readonly property UPowerDevice battery: UPower.displayDevice // all batteries as one
  readonly property real level: battery.percentage
  readonly property bool pluggedIn: !UPower.onBattery
  readonly property bool low: level <= 0.2 && !pluggedIn

  readonly property bool charging: battery.state === UPowerDeviceState.Charging

  // like "4h 3m", empty right after (un)plugging
  readonly property string time: {
    const minutes = Math.round((charging ? battery.timeToFull : battery.timeToEmpty) / 60);

    if (minutes <= 0 || (pluggedIn && !charging)) {
      return "";
    }

    return minutes < 60 ? `${minutes}m` : `${Math.floor(minutes / 60)}h ${minutes % 60}m`;
  }

  readonly property string status: {
    if (charging) {
      return "Charging";
    }

    if (!pluggedIn) {
      return "On battery";
    }

    // also when the charge limit stops it
    return battery.state === UPowerDeviceState.FullyCharged ? "Full" : "Not charging";
  }

  signal clicked

  visible: battery.ready && battery.isLaptopBattery
  implicitWidth: label.width
  implicitHeight: 22

  HoverBackground {
    area: mouseArea
  }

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

  Tooltip {
    text: {
      if (root.time === "") {
        return root.status;
      }

      return root.charging ? `Full in ${root.time}` : `${root.time} left`;
    }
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
    onClicked: root.clicked()
  }
}
