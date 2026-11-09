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
      return "\u{f0200}"; // network socket
    }

    if (!Networking.wifiEnabled) {
      return "\u{f092e}"; // crossed out
    }

    const levels = ["\u{f092f}", "\u{f091f}", "\u{f0922}", "\u{f0925}", "\u{f0928}"];
    return levels[wifi ? Math.max(1, Math.ceil(wifi.signalStrength * 4)) : 0];
  }

  readonly property string bluetoothIcon: {
    if (!Bluetooth.defaultAdapter?.enabled) {
      return "\u{f00b2}"; // crossed out
    }

    // dots = connected
    return Bluetooth.devices.values.some(device => device.connected) ? "\u{f00b1}" : "\u{f00af}";
  }

  signal clicked

  implicitWidth: icons.width + 16
  implicitHeight: 22
  radius: 5
  color: Qt.alpha(Colors.surfaceText, mouseArea.containsMouse ? 0.2 : 0.1)

  component Icon: StyledText {
    width: 18 // fixed, so the button keeps its size when an icon changes
    horizontalAlignment: Text.AlignHCenter
    font.family: "FiraCode Nerd Font Propo"
    font.pixelSize: 16
  }

  Row {
    id: icons

    anchors.centerIn: parent
    spacing: 6

    Icon {
      text: root.networkIcon
    }

    Icon {
      visible: Bluetooth.defaultAdapter !== null
      text: root.bluetoothIcon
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
