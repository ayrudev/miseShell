import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import qs.panels
import qs.services
import qs.widgets

BarPanel {
  id: root

  // same icons as the bar
  required property string networkIcon
  required property string bluetoothIcon
  required property string wifiName // empty when not connected

  readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter // null without Bluetooth
  readonly property bool hasWifi: Networking.devices.values.some(device => device.type === DeviceType.Wifi)

  readonly property string bluetoothDetail: {
    if (!adapter?.enabled) {
      return "";
    }

    const connected = Bluetooth.devices.values.filter(device => device.connected);
    return connected.length > 1 ? `${connected.length} devices` : connected[0]?.name ?? "Not connected";
  }

  property string page: "" // "wifi", "bluetooth", "vpn" or "localsend", or empty for the settings

  panelWidth: 344
  atRight: true
  steps: settings.children
  onOpenChanged: {
    if (open) {
      page = "";
      NightLight.refresh();
      Wallpaper.refresh();
    }
  }

  function togglePage(name) {
    if (open && page === name) {
      open = false;
    } else {
      open = true; // this goes to the settings first
      page = name;
    }
  }

  function toggleBluetooth() {
    if (adapter.state === BluetoothAdapterState.Blocked) {
      unblocker.running = true;
    } else {
      adapter.enabled = !adapter.enabled;
    }
  }

  // quickshell can't turn it on while rfkill blocks it, like in airplane mode
  Process {
    id: unblocker

    property bool waiting: false

    command: ["rfkill", "unblock", "bluetooth"]
    onStarted: waiting = true
    onExited: exitCode => {
      if (exitCode !== 0) {
        waiting = false;
      }
    }
  }

  // it takes a moment until bluez notices
  Connections {
    target: root.adapter

    function onStateChanged() {
      if (unblocker.waiting && root.adapter.state !== BluetoothAdapterState.Blocked) {
        unblocker.waiting = false;
        root.adapter.enabled = true;
      }
    }
  }

  IpcHandler {
    target: "quickSettings"

    function wifi(): void {
      if (root.hasWifi) {
        root.togglePage("wifi");
      }
    }

    function bluetooth(): void {
      if (root.adapter) {
        root.togglePage("bluetooth");
      }
    }

    function vpn(): void {
      if (Vpn.connections.length > 0) {
        root.togglePage("vpn");
      }
    }
  }

  // a device can ask while this is closed
  Connections {
    target: BluetoothAgent

    function onRequestChanged() {
      if (BluetoothAgent.request) {
        root.open = true;
        root.page = "bluetooth";
      }
    }
  }

  // it closed for the file picker
  Connections {
    target: LocalSend

    function onPicked() {
      root.open = true;
      root.page = "localsend";
    }
  }

  component SliderRow: Item {
    id: sliderRow

    required property string icon
    required property real value
    required property string label

    property color iconColor: Colors.surfaceText
    property bool clickable: false

    signal moved(real newValue)
    signal iconClicked

    width: parent.width
    height: 28

    Icon {
      id: iconImage

      anchors {
        left: parent.left
        verticalCenter: parent.verticalCenter
      }
      name: sliderRow.icon
      size: 18
      color: sliderRow.iconColor

      MouseArea {
        anchors.fill: parent
        anchors.margins: -4 // a bit bigger than the icon, so it's easy to hit
        visible: sliderRow.clickable // with enabled it keeps the hand cursor
        cursorShape: Qt.PointingHandCursor
        onClicked: sliderRow.iconClicked()
      }
    }

    LevelSlider {
      anchors {
        left: iconImage.right
        leftMargin: 14
        right: labelText.left
        rightMargin: 8
        verticalCenter: parent.verticalCenter
      }
      value: sliderRow.value
      onMoved: newValue => sliderRow.moved(newValue)
    }

    StyledText {
      id: labelText

      anchors {
        right: parent.right
        verticalCenter: parent.verticalCenter
      }
      width: 44 // fixed, so the slider doesn't resize with the text
      horizontalAlignment: Text.AlignRight
      text: sliderRow.label
    }
  }

  Column {
    id: settings

    visible: root.page === ""
    width: parent.width
    spacing: 8

    Row {
      id: toggles

      readonly property int count: (root.hasWifi ? 1 : 0) + (root.adapter ? 1 : 0)
      readonly property real buttonWidth: (width - spacing * (count - 1)) / count

      visible: count > 0
      width: parent.width
      spacing: 4

      ToggleButton {
        visible: root.hasWifi
        width: toggles.buttonWidth
        // the bar's icon could be ethernet
        icon: !Networking.wifiEnabled ? "wifi-slash" : root.networkIcon === "network" ? "wifi-high" : root.networkIcon
        text: "Wi-Fi"
        detail: Networking.wifiEnabled ? root.wifiName || "Not connected" : ""
        hasPage: true
        checked: Networking.wifiEnabled
        onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
        onArrowClicked: root.page = "wifi"
      }

      ToggleButton {
        visible: root.adapter !== null
        width: toggles.buttonWidth
        icon: root.bluetoothIcon
        text: "Bluetooth"
        detail: root.bluetoothDetail
        hasPage: true
        checked: root.adapter?.enabled ?? false
        onClicked: root.toggleBluetooth()
        onArrowClicked: root.page = "bluetooth"
      }
    }

    Row {
      id: sharing

      readonly property bool hasVpn: Vpn.connections.length > 0
      readonly property real buttonWidth: hasVpn ? (width - spacing) / 2 : width

      width: parent.width
      spacing: 4

      ToggleButton {
        id: vpnButton

        visible: sharing.hasVpn
        width: sharing.buttonWidth
        customIcon: VpnIcon {
          color: vpnButton.contentColor
          active: Vpn.connected
          busy: Vpn.target !== "" || Vpn.current?.state === "activating"
        }
        text: "VPN"
        detail: Vpn.error || (Vpn.target ? "Connecting..." : Vpn.silent ? "No answer" : Vpn.current?.name ?? "")
        hasPage: true
        checked: Vpn.current !== null
        onClicked: Vpn.toggle()
        onArrowClicked: root.page = "vpn"
      }

      ToggleButton {
        id: localSendButton

        width: sharing.buttonWidth
        customIcon: LocalSendIcon {
          color: localSendButton.contentColor
          active: LocalSend.enabled
          busy: LocalSend.busy
        }
        text: "LocalSend"
        detail: LocalSend.error || (LocalSend.name ? `Visible as ${LocalSend.name}` : "")
        hasPage: true
        checked: LocalSend.enabled
        onClicked: LocalSend.enabled = !LocalSend.enabled
        onArrowClicked: root.page = "localsend"
      }
    }

    Row {
      id: modes

      readonly property bool hasDarkMode: Wallpaper.current !== ""
      readonly property real buttonWidth: hasDarkMode ? (width - spacing) / 2 : width

      width: parent.width
      spacing: 4

      ToggleButton {
        id: darkButton

        visible: modes.hasDarkMode
        width: modes.buttonWidth
        customIcon: DarkModeIcon {
          color: darkButton.contentColor
          dark: Wallpaper.dark
        }
        text: "Dark mode"
        checked: Wallpaper.dark
        onClicked: Wallpaper.setDark(!Wallpaper.dark)
      }

      ToggleButton {
        id: quietButton

        width: modes.buttonWidth
        customIcon: DoNotDisturbIcon {
          color: quietButton.contentColor
          active: Notifications.doNotDisturb
        }
        text: "Do not disturb"
        checked: Notifications.doNotDisturb
        onClicked: Notifications.doNotDisturb = !Notifications.doNotDisturb
      }
    }

    SliderRow {
      visible: Brightness.available
      icon: "sun"
      value: Brightness.value
      label: `${Math.round(value * 100)}%`
      onMoved: newValue => Brightness.set(newValue)
    }

    // right = warmer = lower temperature
    SliderRow {
      readonly property int range: NightLight.coldest - NightLight.warmest

      visible: NightLight.available
      icon: "moon"
      iconColor: NightLight.active ? Colors.primary : Colors.surfaceText
      clickable: true
      value: NightLight.level
      label: NightLight.label
      onMoved: newValue => NightLight.setTemperature(NightLight.coldest - newValue * range)
      onIconClicked: NightLight.toggle()
    }
  }

  WifiPage {
    visible: root.page === "wifi"
    width: parent.width
    active: root.open && visible
    onBack: root.page = ""
  }

  BluetoothPage {
    visible: root.page === "bluetooth"
    width: parent.width
    active: root.open && visible
    onBack: root.page = ""
    onToggled: root.toggleBluetooth()
  }

  VpnPage {
    visible: root.page === "vpn"
    width: parent.width
    onBack: root.page = ""
  }

  LocalSendPage {
    visible: root.page === "localsend"
    width: parent.width
    active: root.open && visible
    onBack: root.page = ""
    onPickFiles: {
      root.open = false; // or the picker doesn't get the keyboard
      LocalSend.pickFiles();
    }
  }
}
