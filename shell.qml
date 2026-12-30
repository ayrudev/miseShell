//@ pragma IconTheme Papirus-Dark
// needs a restart

import Quickshell
import QtQuick
import qs.bar
import qs.lock
import qs.panels
import qs.popups
import qs.quicksettings
import qs.screenshot
import qs.services
import qs.widgets

ShellRoot {
  id: root

  readonly property int frameThickness: 10
  readonly property int barHeight: 30
  readonly property int cornerRadius: 16
  readonly property var barWindows: [frameWindow, trayWindow, barWindow]
  readonly property var panels: [calendarPanel, batteryPanel, clipboardPanel, emojiPanel, launcher, mediaPanel, notificationPanel, powerMenu, quickSettingsPanel, volumePanel, wallpaperPanel, workspacePanel]
  readonly property bool panelOpen: panels.some(panel => panel.open)

  // when it starts, the frame grows in from the edges and then the bar's contents come up.
  // 1 is done, and they start at 1 when only the config reloads
  property real frameIn: 0
  property real leftIn: 0
  property real clockIn: 0
  property real rightIn: 0

  PersistentProperties {
    id: startup
    reloadableId: "startup"
    property bool done: false
    onReloaded: {
      if (done) {
        root.frameIn = root.leftIn = root.clockIn = root.rightIn = 1;
      }
    }
  }

  // drawing everything for the first time takes a moment, the start would be cut off
  Timer {
    interval: 250
    running: true
    onTriggered: {
      if (!startup.done) {
        startup.done = true;
        intro.start();
      }
    }
  }

  component ComeUp: SequentialAnimation {
    id: comeUp

    required property string property
    required property int delay

    PauseAnimation {
      duration: comeUp.delay
    }

    NumberAnimation {
      target: root
      property: comeUp.property
      to: 1
      duration: 500
      easing.type: Easing.OutBack
    }
  }

  ParallelAnimation {
    id: intro

    NumberAnimation {
      target: root
      property: "frameIn"
      to: 1
      duration: 800
      easing.type: Easing.OutCubic
    }

    ComeUp {
      property: "leftIn"
      delay: 350
    }

    ComeUp {
      property: "clockIn"
      delay: 470
    }

    ComeUp {
      property: "rightIn"
      delay: 590
    }
  }

  // only here to reserve space, so windows don't end up under the frame
  component EdgeReservation: PanelWindow {
    implicitWidth: 1
    implicitHeight: 1
    color: "transparent"
    mask: Region {} // empty region: clicks pass through
  }

  component CornerButton: MouseArea {
    anchors {
      top: parent.top
      right: parent.right
    }
    cursorShape: Qt.PointingHandCursor
    onClicked: notificationPanel.open = !notificationPanel.open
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

  // the bar and the tray have their own windows. in here, any animation in them would
  // draw the whole screen again
  PanelWindow {
    id: frameWindow

    anchors {
      top: true
      bottom: true
      left: true
      right: true
    }
    color: "transparent"

    // cover the reserved space too
    exclusionMode: ExclusionMode.Ignore

    // clicks everywhere else go to the windows
    mask: Region {
      item: cornerTop

      Region {
        item: cornerSide
      }
    }

    // has to be below the frame or you see its edge
    Shadow {
      anchors {
        fill: parent
        margins: root.frameThickness * root.frameIn
        bottomMargin: root.barHeight * root.frameIn
      }
      inner: true
      radius: root.cornerRadius * root.frameIn
      opacity: root.frameIn
    }

    // just a hollow rectangle with a huge border, most of it is off screen
    Rectangle {
      anchors {
        fill: parent
        topMargin: root.frameThickness * root.frameIn - border.width
        leftMargin: root.frameThickness * root.frameIn - border.width
        rightMargin: root.frameThickness * root.frameIn - border.width
        bottomMargin: root.barHeight * root.frameIn - border.width
      }
      color: "transparent"
      border.width: 50
      border.color: Colors.surface

      // radius is the outer corner, inner = radius - border.width
      radius: border.width + root.cornerRadius * root.frameIn
    }

    CornerButton {
      id: cornerTop
      width: 100
      height: root.frameThickness
    }

    CornerButton {
      id: cornerSide
      width: root.frameThickness
      height: 100
    }

    Rectangle {
      anchors {
        top: parent.top
        right: parent.right
        margins: 2
      }
      width: 6 // it has to fit on the frame, or the popup's window covers it
      height: 6
      radius: 3
      color: Colors.primary
      opacity: Notifications.unread ? 1 : 0

      Behavior on opacity {
        NumberAnimation {
          duration: 250
        }
      }
    }
  }

  PanelWindow {
    id: trayWindow

    anchors {
      top: true
      bottom: true
      right: true
    }
    implicitWidth: Math.max(320, tray.hoverArea.width + 40)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {
      item: tray.hoverArea
    }

    Tray {
      id: tray
      anchors {
        right: parent.right
        rightMargin: root.frameThickness
        bottom: parent.bottom
        bottomMargin: root.barHeight
      }
      cornerRadius: root.cornerRadius
      frameThickness: root.frameThickness
      quiet: batteryPanel.open || quickSettingsPanel.open || volumePanel.open // they cover it
    }
  }

  PanelWindow {
    id: barWindow

    anchors {
      bottom: true
      left: true
      right: true
    }
    implicitHeight: root.barHeight + 120 // room for the tooltips
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {
      item: bar
    }

    Item {
      id: bar

      anchors {
        left: parent.left
        right: parent.right
        bottom: parent.bottom
      }
      height: root.barHeight

      Row {
        anchors {
          left: parent.left
          leftMargin: root.frameThickness
          verticalCenter: parent.verticalCenter
        }
        spacing: 10
        opacity: Math.min(1, root.leftIn)
        transform: Translate {
          y: root.barHeight * (1 - root.leftIn)
        }

        Workspaces {
          anchors.verticalCenter: parent.verticalCenter
          onOverviewRequested: workspacePanel.open = !workspacePanel.open
        }

        MediaButton {
          id: mediaButton
          quiet: root.panelOpen
          // it's the panel while that's open. they swap while the panel is still on top of
          // it, or you see it blink
          opacity: mediaPanel.progress < 0.04 ? 1 : 0
          anchors.verticalCenter: parent.verticalCenter
          onClicked: mediaPanel.open = !mediaPanel.open
        }
      }

      Clock {
        id: clock
        quiet: root.panelOpen
        anchors.centerIn: parent
        opacity: Math.min(1, root.clockIn)
        transform: Translate {
          y: root.barHeight * (1 - root.clockIn)
        }
        onClicked: calendarPanel.open = !calendarPanel.open
      }

      // outside of the clock, so the clock stays in the middle
      DoNotDisturb {
        quiet: root.panelOpen
        anchors {
          left: clock.right
          leftMargin: 12
          verticalCenter: parent.verticalCenter
        }
      }

      Row {
        anchors {
          right: parent.right
          rightMargin: root.frameThickness + 4
          verticalCenter: parent.verticalCenter
        }
        spacing: 16
        opacity: Math.min(1, root.rightIn)
        transform: Translate {
          y: root.barHeight * (1 - root.rightIn)
        }

        // first, so the rest doesn't move when they show up
        Recording {
          quiet: root.panelOpen
          anchors.verticalCenter: parent.verticalCenter
        }

        Camera {
          quiet: root.panelOpen
          anchors.verticalCenter: parent.verticalCenter
        }

        Microphone {
          quiet: root.panelOpen
          anchors.verticalCenter: parent.verticalCenter
        }

        KeepAwake {
          quiet: root.panelOpen
          anchors.verticalCenter: parent.verticalCenter
        }

        VpnShield {
          quiet: root.panelOpen
          anchors.verticalCenter: parent.verticalCenter
          onClicked: quickSettingsPanel.togglePage("vpn")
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

  LowBattery {}

  CalendarPanel {
    id: calendarPanel
    bar: root.barWindows
    cornerRadius: root.cornerRadius
    today: clock.date
  }

  BatteryPanel {
    id: batteryPanel
    bar: root.barWindows
    cornerRadius: root.cornerRadius
    charging: battery.charging
    status: battery.status
    time: battery.time
  }

  ClipboardPanel {
    id: clipboardPanel
    bar: root.barWindows
    cornerRadius: root.cornerRadius
  }

  EmojiPanel {
    id: emojiPanel
    bar: root.barWindows
    cornerRadius: root.cornerRadius
  }

  Launcher {
    id: launcher
    bar: root.barWindows
    cornerRadius: root.cornerRadius
  }

  LocalSendPanel {
    bar: root.barWindows
    cornerRadius: root.cornerRadius
    covered: root.panels.some(panel => panel.open && panel.atTop && !panel.atRight)
  }

  MediaPanel {
    id: mediaPanel
    bar: root.barWindows
    cornerRadius: root.cornerRadius
    growsFrom: mediaButton
    barHeight: root.barHeight
    fromLeft: mediaButton.x - 16 // lines up the cover with the button in the bar
  }

  NotificationPanel {
    id: notificationPanel
    bar: root.barWindows
    cornerRadius: root.cornerRadius
  }

  PasswordPanel {
    bar: root.barWindows
    cornerRadius: root.cornerRadius
    paused: lockScreen.locked || screenshot.stage === "choosing"
  }

  PowerMenu {
    id: powerMenu
    bar: root.barWindows
    cornerRadius: root.cornerRadius
  }

  QuickSettingsPanel {
    id: quickSettingsPanel
    bar: root.barWindows
    cornerRadius: root.cornerRadius
    networkIcon: quickSettings.networkIcon
    bluetoothIcon: quickSettings.bluetoothIcon
    wifiName: quickSettings.wifi?.name ?? ""
  }

  TouchPanel {
    bar: root.barWindows
    cornerRadius: root.cornerRadius
  }

  VolumePanel {
    id: volumePanel
    bar: root.barWindows
    cornerRadius: root.cornerRadius
  }

  WallpaperPanel {
    id: wallpaperPanel
    bar: root.barWindows
    cornerRadius: root.cornerRadius
  }

  WorkspacePanel {
    id: workspacePanel
    bar: root.barWindows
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

  NightLightOsd {
    quiet: quickSettingsPanel.open
  }

  NotificationPopup {
    cornerRadius: root.cornerRadius
  }

  Screenshot {
    id: screenshot
    cornerRadius: root.cornerRadius
  }

  Binding {
    target: Polkit
    property: "locked"
    value: lockScreen.locked
  }

  Binding {
    target: Pinentry
    property: "locked"
    value: lockScreen.locked
  }

  LockScreen {
    id: lockScreen
    frameThickness: root.frameThickness
    barHeight: root.barHeight
    cornerRadius: root.cornerRadius
    battery: battery
    onStarted: {
      root.panels.forEach(panel => panel.open = false);
      screenshot.cancel();
    }
  }
}
