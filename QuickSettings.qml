import Quickshell.Bluetooth
import Quickshell.Networking
import QtQuick

Rectangle {
  id: root

  readonly property var devices: Networking.devices.values
  readonly property bool wired: devices.some(device => device.type === DeviceType.Wired && device.connected)
  readonly property var wifi: devices.find(device => device.type === DeviceType.Wifi)?.networks.values.find(network => network.connected) ?? null

  readonly property string networkIcon: {
    if (wired) {
      return "network";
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

  signal clicked

  implicitWidth: icons.width + 16
  implicitHeight: 22
  radius: 5
  color: Qt.alpha(Colors.surfaceText, mouseArea.containsMouse ? 0.2 : 0.1)

  Row {
    id: icons

    anchors.centerIn: parent
    spacing: 8

    Icon {
      name: root.networkIcon
    }

    Icon {
      visible: Bluetooth.defaultAdapter !== null
      name: root.bluetoothIcon
    }
  }

  MouseArea {
    id: mouseArea

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
    onWheel: wheel => Brightness.set(Brightness.value + wheel.angleDelta.y / 120 * 0.05)
  }
}
