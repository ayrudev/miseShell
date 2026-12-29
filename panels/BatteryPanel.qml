import Quickshell.Services.UPower
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  readonly property UPowerDevice battery: UPower.displayDevice
  // displayDevice doesn't have the health
  readonly property UPowerDevice realBattery: UPower.devices.values.find(device => device.isLaptopBattery) ?? null

  required property bool charging
  required property string status
  required property string time

  panelWidth: 260
  atRight: true
  steps: rows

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
    value: root.status
  }

  InfoRow {
    visible: root.time !== ""
    label: root.charging ? "Full in" : "Time left"
    value: root.time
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
        { icon: "leaf", profile: PowerProfile.PowerSaver },
        { icon: "scales", profile: PowerProfile.Balanced },
        { icon: "gauge", profile: PowerProfile.Performance }
      ]

      IconButton {
        required property var modelData

        width: (profiles.width - 2 * profiles.spacing) / 3
        icon: modelData.icon
        selected: PowerProfiles.profile === modelData.profile
        onClicked: PowerProfiles.profile = modelData.profile
      }
    }
  }

  ToggleButton {
    id: awakeButton

    width: parent.width
    customIcon: KeepAwakeIcon {
      color: awakeButton.contentColor
      active: Awake.active
    }
    text: "Keep awake"
    detail: Awake.active ? "Also with the lid closed" : ""
    checked: Awake.active
    onClicked: Awake.active = !Awake.active
  }
}
