//@ pragma IconTheme Papirus-Dark
// needs a restart

import Quickshell
import QtQuick

ShellRoot {
  id: root

  readonly property int frameThickness: 10
  readonly property int barHeight: 30
  readonly property int cornerRadius: 16
  readonly property bool panelOpen: calendarPanel.open || batteryPanel.open || notificationPanel.open || quickSettingsPanel.open || volumePanel.open

  // only here to reserve space, so windows don't end up under the frame
  component EdgeReservation: PanelWindow {
    implicitWidth: 1
    implicitHeight: 1
    color: "transparent"
    mask: Region {} // empty region: clicks pass through
  }

  EdgeReservation {
    anchors.top: true
    exclusiveZone: root.frameThickness
  }

  EdgeReservation {
    anchors.left: true
    exclusiveZone: root.frameThickness
  }

  EdgeReservation {
    anchors.right: true
    exclusiveZone: root.frameThickness
  }

  EdgeReservation {
    anchors.bottom: true
    exclusiveZone: root.barHeight
  }

  PanelWindow {
    id: barWindow

    anchors {
      top: true
      bottom: true
      left: true
      right: true
    }
    color: "transparent"

    // cover the reserved space too
    exclusionMode: ExclusionMode.Ignore

    // only the bar takes clicks
    mask: Region {
      item: bar
    }

    // just a hollow rectangle with a huge border, most of it is off screen
    Rectangle {
      anchors {
        fill: parent
        topMargin: root.frameThickness - border.width
        leftMargin: root.frameThickness - border.width
        rightMargin: root.frameThickness - border.width
        bottomMargin: root.barHeight - border.width
      }
      color: "transparent"
      border.width: 50
      border.color: Colors.surface

      // radius is the outer corner, inner = radius - border.width
      radius: border.width + root.cornerRadius
    }

    Item {
      id: bar

      anchors {
        left: parent.left
        right: parent.right
        bottom: parent.bottom
      }
      height: root.barHeight

      Workspaces {
        anchors {
          left: parent.left
          leftMargin: root.frameThickness
          verticalCenter: parent.verticalCenter
        }
      }

      Clock {
        id: clock
        anchors.centerIn: parent
        onClicked: calendarPanel.open = !calendarPanel.open
      }

      Row {
        anchors {
          right: parent.right
          rightMargin: root.frameThickness
          verticalCenter: parent.verticalCenter
        }
        spacing: 10

        Bell {
          quiet: root.panelOpen
          anchors.verticalCenter: parent.verticalCenter
          onClicked: notificationPanel.open = !notificationPanel.open
        }

        QuickSettings {
          id: quickSettings
          quiet: root.panelOpen
          anchors.verticalCenter: parent.verticalCenter
          onClicked: quickSettingsPanel.open = !quickSettingsPanel.open
        }

        Volume {
          id: volume
          quiet: root.panelOpen
          anchors.verticalCenter: parent.verticalCenter
          onClicked: volumePanel.open = !volumePanel.open
        }

        Battery {
          id: battery
          quiet: root.panelOpen
          anchors.verticalCenter: parent.verticalCenter
          onClicked: batteryPanel.open = !batteryPanel.open
        }
      }
    }
  }

  CalendarPanel {
    id: calendarPanel
    bar: barWindow
    cornerRadius: root.cornerRadius
    today: clock.date
  }

  BatteryPanel {
    id: batteryPanel
    bar: barWindow
    cornerRadius: root.cornerRadius
    charging: battery.charging
    status: battery.status
    time: battery.time
  }

  NotificationPanel {
    id: notificationPanel
    bar: barWindow
    cornerRadius: root.cornerRadius
  }

  QuickSettingsPanel {
    id: quickSettingsPanel
    bar: barWindow
    cornerRadius: root.cornerRadius
    networkIcon: quickSettings.networkIcon
    bluetoothIcon: quickSettings.bluetoothIcon
  }

  VolumePanel {
    id: volumePanel
    bar: barWindow
    cornerRadius: root.cornerRadius
  }

  VolumeOsd {
    audio: volume.audio
    icon: volume.icon
    quiet: volumePanel.open
  }

  BrightnessOsd {
    quiet: quickSettingsPanel.open
  }

  KeyboardOsd {}

  NotificationPopup {
    cornerRadius: root.cornerRadius
  }
}
