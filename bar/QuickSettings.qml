import Quickshell.Bluetooth
import Quickshell.Networking
import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  property bool quiet: false
  readonly property var devices: Networking.devices.values
  readonly property bool hasWifi: devices.some(device => device.type === DeviceType.Wifi)
  readonly property bool hasCable: devices.some(device => device.type === DeviceType.Wired)
  readonly property bool wired: devices.some(device => device.type === DeviceType.Wired && device.connected)
  readonly property var wifi: devices.find(device => device.type === DeviceType.Wifi)?.networks.values.find(network => network.connected) ?? null

  readonly property bool hasMenu: hasWifi || Bluetooth.defaultAdapter !== null || Brightness.available || NightLight.available

  // empty without network hardware or networkmanager
  readonly property string networkIcon: {
    if (wired) {
      return "network";
    }

    if (!hasWifi) {
      return hasCable ? "network-slash" : "";
    }

    if (!Networking.wifiEnabled) {
      return "wifi-slash";
    }

    const levels = ["wifi-none", "wifi-low", "wifi-medium", "wifi-high"];
    return levels[wifi ? Math.max(1, Math.ceil(wifi.signalStrength * 3)) : 0];
  }

  readonly property string bluetoothIcon: {
    if (!Bluetooth.defaultAdapter?.enabled) {
      return "bluetooth-slash";
    }

    return Bluetooth.devices.values.some(device => device.connected) ? "bluetooth-connected" : "bluetooth";
  }

  function percent(value) {
    return `(${Math.round(value * 100)}%)`;
  }

  readonly property string networkText: {
    if (wired) {
      return "Wired";
    }

    if (!hasWifi) {
      return "Cable unplugged";
    }

    if (!Networking.wifiEnabled) {
      return "Wi-Fi is off";
    }

    return wifi ? `${wifi.name} ${percent(wifi.signalStrength)}` : "Not connected";
  }

  readonly property string bluetoothText: {
    if (!Bluetooth.defaultAdapter?.enabled) {
      return "Bluetooth is off";
    }

    const connected = Bluetooth.devices.values.filter(device => device.connected);
    const names = connected.map(device => device.batteryAvailable ? `${device.name} ${percent(device.battery)}` : device.name);
    return names.join(", ") || "No devices connected";
  }

  readonly property bool overBluetooth: bluetoothItem.visible && (!networkItem.visible || mouseArea.mouseX > mouseArea.width / 2)

  signal clicked

  visible: networkIcon !== "" || hasMenu
  implicitWidth: icons.width
  implicitHeight: 22

  HoverBackground {
    area: mouseArea
  }

  Row {
    id: icons

    anchors.centerIn: parent
    spacing: 8

    Icon {
      id: networkItem

      visible: root.networkIcon !== ""
      name: root.networkIcon

      Tooltip {
        anchors.bottomMargin: 17 // the icon is shorter than the volume, so go higher
        text: root.networkText
        hovered: mouseArea.containsMouse && !root.overBluetooth && !root.quiet
      }
    }

    Icon {
      id: bluetoothItem

      visible: Bluetooth.defaultAdapter !== null
      name: root.bluetoothIcon

      Tooltip {
        anchors.bottomMargin: 17
        text: root.bluetoothText
        hovered: mouseArea.containsMouse && root.overBluetooth && !root.quiet
      }
    }

    Icon {
      visible: root.networkIcon === "" && Bluetooth.defaultAdapter === null
      name: "sun"
    }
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
    cursorShape: root.hasMenu ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: {
      if (root.hasMenu) {
        root.clicked();
      }
    }
    onWheel: wheel => Brightness.set(Brightness.value + wheel.angleDelta.y / 120 * 0.05)
  }
}
