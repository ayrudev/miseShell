import Quickshell.Services.UPower
import QtQuick

BarPanel {
  id: root

  readonly property UPowerDevice battery: UPower.displayDevice
  // displayDevice doesn't have the health
  readonly property UPowerDevice realBattery: UPower.devices.values.find(device => device.isLaptopBattery) ?? null
  readonly property bool charging: battery.state === UPowerDeviceState.Charging
  readonly property real secondsLeft: charging ? battery.timeToFull : battery.timeToEmpty

  panelWidth: 260
  atRight: true

  function formatTime(seconds) {
    const minutes = Math.round(seconds / 60);
    return `${Math.floor(minutes / 60)}h ${minutes % 60}m`;
  }

  component InfoRow: Item {
    id: infoRow

    required property string label
    required property string value

    width: parent.width
    height: 22

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      text: infoRow.label
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }

    StyledText {
      anchors {
        right: parent.right
        verticalCenter: parent.verticalCenter
      }
      text: infoRow.value
    }
  }

  InfoRow {
    label: "Status"
    value: {
      if (root.charging) {
        return "Charging";
      }

      if (UPower.onBattery) {
        return "On battery";
      }

      // also when the charge limit stops it
      return root.battery.state === UPowerDeviceState.FullyCharged ? "Full" : "Not charging";
    }
  }

  InfoRow {
    visible: root.secondsLeft > 0 // unknown for a moment after (un)plugging
    label: root.charging ? "Full in" : "Time left"
    value: root.formatTime(root.secondsLeft)
  }

  InfoRow {
    label: root.charging ? "Charging at" : "Using"
    value: `${Math.abs(root.battery.changeRate).toFixed(1)} W`
  }

  InfoRow {
    label: "Energy"
    value: `${root.battery.energy.toFixed(0)} of ${root.battery.energyCapacity.toFixed(0)} Wh`
  }

  InfoRow {
    visible: root.realBattery?.healthSupported ?? false
    label: "Health"
    value: `${Math.round(root.realBattery?.healthPercentage ?? 0)}%`
  }

  // no performance profile without tlp-pd
  Row {
    id: profiles

    visible: PowerProfiles.hasPerformanceProfile
    width: parent.width
    spacing: 4

    Repeater {
      model: [
        { icon: "\u{f032a}", profile: PowerProfile.PowerSaver }, // leaf
        { icon: "\u{eb12}", profile: PowerProfile.Balanced }, // scales
        { icon: "\u{eacd}", profile: PowerProfile.Performance } // speedometer
      ]

      Rectangle {
        id: button

        required property var modelData
        readonly property bool selected: PowerProfiles.profile === modelData.profile

        width: (profiles.width - 2 * profiles.spacing) / 3
        height: 32
        radius: 5
        color: selected ? Colors.primary : Qt.alpha(Colors.surfaceText, 0.1)

        StyledText {
          anchors.centerIn: parent
          text: button.modelData.icon
          font.family: "FiraCode Nerd Font Propo"
          font.pixelSize: 18
          color: button.selected ? Colors.surface : Colors.surfaceText
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: PowerProfiles.profile = button.modelData.profile
        }
      }
    }
  }
}
