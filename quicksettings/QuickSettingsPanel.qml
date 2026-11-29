import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Wayland
import QtQuick
import qs.panels
import qs.services
import qs.widgets

BarPanel {
  id: root

  // same icons as the bar
  required property string networkIcon
  required property string bluetoothIcon

  readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter // null without Bluetooth
  readonly property bool hasWifi: Networking.devices.values.some(device => device.type === DeviceType.Wifi)

  // copy it first, sort() changes the list
  readonly property var pairedDevices: [...Bluetooth.devices.values]
    .filter(device => device.paired)
    .sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))

  property string page: "" // "wifi" or "bluetooth", or empty for the settings

  // don't change this while open, it ends the focus grab and closes the panel
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  panelWidth: 344
  atRight: true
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
        enabled: sliderRow.clickable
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

  component BluetoothRow: Item {
    id: bluetoothRow

    required property BluetoothDevice device
    property color textColor: device.connected ? Colors.primary : Colors.surfaceText

    Behavior on textColor {
      ColorAnimation {
        duration: 300
      }
    }

    width: parent.width
    height: 28

    StyledText {
      anchors {
        left: parent.left
        leftMargin: 8
        right: statusText.left
        rightMargin: 8
        verticalCenter: parent.verticalCenter
      }
      text: bluetoothRow.device.name
      textFormat: Text.PlainText // devices choose their own names
      elide: Text.ElideRight
      color: bluetoothRow.textColor
    }

    StyledText {
      id: statusText

      anchors {
        right: parent.right
        rightMargin: 8
        verticalCenter: parent.verticalCenter
      }
      text: {
        const device = bluetoothRow.device;
        return device.connected && device.batteryAvailable ? `${Math.round(device.battery * 100)}%` : "";
      }
      color: bluetoothRow.textColor
      visible: !busyIcon.visible
    }

    ConnectionIcon {
      id: busyIcon

      anchors {
        right: parent.right
        rightMargin: 12
        verticalCenter: parent.verticalCenter
      }
      visible: connecting || disconnecting
      name: "bluetooth"
      size: 14
      color: Colors.primary
      connecting: bluetoothRow.device.state === BluetoothDeviceState.Connecting
      disconnecting: bluetoothRow.device.state === BluetoothDeviceState.Disconnecting
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        if (bluetoothRow.device.connected) {
          bluetoothRow.device.disconnect();
        } else {
          bluetoothRow.device.connect();
        }
      }
    }
  }

  Column {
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
        hasPage: true
        checked: root.adapter?.enabled ?? false
        onClicked: root.adapter.enabled = !root.adapter.enabled
        onArrowClicked: root.page = "bluetooth"
      }
    }

    Repeater {
      model: root.adapter?.enabled ? root.pairedDevices : []

      BluetoothRow {
        required property BluetoothDevice modelData
        device: modelData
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
      value: NightLight.active ? (NightLight.coldest - NightLight.temperature) / range : 0
      label: NightLight.active ? `${NightLight.temperature}K` : "Off"
      onMoved: newValue => NightLight.setTemperature(NightLight.coldest - newValue * range)
      onIconClicked: NightLight.toggle()
    }

    ToggleButton {
      visible: Wallpaper.current !== ""
      width: parent.width
      icon: "circle-half"
      text: "Dark mode"
      checked: Wallpaper.dark
      onClicked: Wallpaper.setDark(!Wallpaper.dark)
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
  }
}
