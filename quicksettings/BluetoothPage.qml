import Quickshell
import Quickshell.Bluetooth
import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  required property bool active // true while you can see it

  readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter // null without Bluetooth

  // scanning uses battery and can mess with the sound
  property bool scan: false
  readonly property bool scanning: active && scan && (adapter?.enabled ?? false)

  // copy it first, sort() changes the list
  readonly property var paired: [...Bluetooth.devices.values]
    .filter(device => device.paired)
    .sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))

  // too many without a name
  readonly property var unpaired: [...Bluetooth.devices.values]
    .filter(device => !device.paired && device.deviceName !== "")
    .sort((a, b) => a.name.localeCompare(b.name))

  property BluetoothDevice target: null // the one being paired or connected
  property string error: ""

  property BluetoothDevice menuDevice: null // the one the menu is about
  property BluetoothDevice renaming: null

  // not visible, the page would shrink
  readonly property real contentOpacity: BluetoothAgent.request ? 0 : 1
  // only faded when it's off, or the page would shrink and move the switch away from the mouse
  readonly property bool isOn: adapter?.enabled ?? false
  readonly property real buttonOpacity: contentOpacity * (isOn ? 1 : 0.4)

  signal back
  signal toggled

  implicitHeight: column.height

  onActiveChanged: {
    BluetoothAgent.pageOpen = active;

    // closing = no
    if (!active && BluetoothAgent.request) {
      BluetoothAgent.reject();
    }

    error = "";
    scan = false;
    renaming = null;
    menu.close();
  }

  onScanningChanged: {
    if (adapter?.enabled) {
      adapter.discovering = scanning;
    }
  }

  function openMenu(device, item, x, y) {
    menuDevice = device;
    renaming = null;
    menu.openAt(item, x, y);
  }

  function select(device) {
    error = "";

    if (device.connected) {
      target = null;
      device.disconnect();
      return;
    }

    target = device;

    if (device.paired) {
      device.connect();
    } else {
      device.pair();
    }
  }

  function iconFor(device) {
    const icons = {
      "audio-headset": "headphones",
      "audio-headphones": "headphones",
      "audio-card": "speaker-high",
      "input-mouse": "mouse",
      "input-keyboard": "keyboard",
      "input-gaming": "game-controller",
      "phone": "device-mobile",
      "computer": "laptop"
    };

    return icons[device?.icon] ?? "bluetooth";
  }

  Connections {
    target: root.target

    function onPairedChanged() {
      if (root.target.paired) {
        root.error = "";
        root.target.trusted = true; // lets it reconnect by itself later
        root.target.connect();
      }
    }

    function onPairingChanged() {
      if (!root.target.pairing && !root.target.paired) {
        root.error = "Couldn't pair";
      }
    }

    function onConnectedChanged() {
      if (root.target.connected) {
        root.target = null;
      }
    }

    function onStateChanged() {
      if (root.target.paired && root.target.state === BluetoothDeviceState.Disconnected) {
        root.error = "Couldn't connect";
      }
    }
  }

  PairingRequest {
    visible: BluetoothAgent.request !== null
    anchors {
      top: parent.top
      topMargin: 36
      bottom: parent.bottom
    }
    width: parent.width
  }

  Column {
    id: column

    width: parent.width
    spacing: 8

    PageHeader {
      title: "Bluetooth"
      error: root.error
      hasSwitch: true
      checked: root.isOn
      onToggled: {
        root.error = "";
        root.scan = false;
        root.renaming = null;
        menu.close();
        root.toggled();
      }
      onBack: root.back()
    }

    ListView {
      id: list

      opacity: root.contentOpacity
      enabled: opacity > 0
      width: parent.width
      height: 180
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      // ScriptModel keeps the ones that didn't change
      model: ScriptModel {
        values: root.adapter?.enabled ? [...root.paired, ...(root.scanning ? root.unpaired : [])] : []
      }

      delegate: Item {
        id: deviceRow

        required property BluetoothDevice modelData // null for a moment when it disappears
        readonly property bool paired: modelData?.paired ?? false
        readonly property bool busy: modelData !== null && (modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting)
        readonly property bool renaming: modelData !== null && root.renaming === modelData
        property color textColor: modelData?.connected ? Colors.primary : Colors.surfaceText

        Behavior on textColor {
          ColorAnimation {
            duration: 300
          }
        }

        width: ListView.view.width
        height: 28

        HoverBackground {
          area: rowArea
        }

        ConnectionIcon {
          id: deviceIcon

          anchors.verticalCenter: parent.verticalCenter
          x: 6
          name: root.iconFor(deviceRow.modelData)
          color: deviceRow.textColor
          connecting: deviceRow.busy && !disconnecting // pairing too
          disconnecting: deviceRow.modelData?.state === BluetoothDeviceState.Disconnecting
          connected: deviceRow.modelData?.connected ?? false
        }

        StyledText {
          id: nameText

          anchors {
            left: deviceIcon.right
            leftMargin: 10
            right: stateText.left
            rightMargin: 8
            verticalCenter: parent.verticalCenter
          }
          visible: !deviceRow.renaming
          text: deviceRow.modelData?.name ?? ""
          textFormat: Text.PlainText // devices choose their own names
          elide: Text.ElideRight
          color: deviceRow.textColor
        }

        StyledText {
          id: stateText

          anchors {
            right: moreButton.left
            verticalCenter: parent.verticalCenter
          }
          text: {
            const device = deviceRow.modelData;
            return device?.connected && device.batteryAvailable ? `${Math.round(device.battery * 100)}%` : "";
          }
          color: deviceRow.textColor
        }

        MouseArea {
          id: rowArea

          anchors.fill: parent
          hoverEnabled: true
          enabled: !deviceRow.busy && !deviceRow.renaming
          cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
              root.select(deviceRow.modelData);
            } else if (deviceRow.paired) {
              root.openMenu(deviceRow.modelData, deviceRow, mouse.x, mouse.y);
            }
          }
        }

        TextInput {
          id: nameInput

          anchors.fill: nameText
          visible: deviceRow.renaming
          verticalAlignment: TextInput.AlignVCenter
          clip: true
          color: Colors.surfaceText
          selectionColor: Colors.primary
          selectedTextColor: Colors.surface
          font: nameText.font
          onVisibleChanged: {
            if (visible) {
              text = deviceRow.modelData.name;
              selectAll();
              forceActiveFocus();
            } else {
              focus = false; // or it still gets esc
            }
          }
          onAccepted: {
            deviceRow.modelData.name = text.trim(); // empty brings back its own name
            root.renaming = null;
          }
          Keys.onEscapePressed: root.renaming = null
        }

        MouseArea {
          id: moreButton

          anchors.right: parent.right
          visible: deviceRow.paired
          width: visible ? 32 : 6
          height: parent.height
          cursorShape: Qt.PointingHandCursor
          onClicked: root.openMenu(deviceRow.modelData, moreButton, width, height)

          Icon {
            anchors.centerIn: parent
            name: "dots-three"
            opacity: menu.visible && root.menuDevice === deviceRow.modelData ? 1 : 0.6
          }
        }
      }

      StyledText {
        anchors.centerIn: parent
        visible: list.count === 0
        text: !root.adapter?.enabled ? "Bluetooth is off" : root.scanning ? "Searching..." : "No paired devices"
        color: Qt.alpha(Colors.surfaceText, 0.6)
      }
    }

    Item {
      opacity: root.buttonOpacity
      enabled: root.isOn && opacity > 0
      width: parent.width
      height: 28

      Icon {
        id: computerIcon

        anchors.verticalCenter: parent.verticalCenter
        x: 6
        name: "laptop"
      }

      StyledText {
        anchors {
          left: computerIcon.right
          leftMargin: 10
          right: scanButton.left
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: root.adapter?.name ?? ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
      }

      TextButton {
        id: scanButton

        anchors.right: parent.right
        width: 100 // fixed, so it doesn't resize with the text
        text: root.scanning ? "Scanning" : "Scan"
        selected: root.scanning
        onClicked: root.scan = !root.scan
      }
    }

    Row {
      id: switches

      opacity: root.buttonOpacity
      enabled: root.isOn && opacity > 0
      width: parent.width
      spacing: 4

      TextButton {
        width: (switches.width - switches.spacing) / 2
        text: "Discoverable"
        selected: root.adapter?.discoverable ?? false
        onClicked: root.adapter.discoverable = !root.adapter.discoverable
      }

      TextButton {
        width: (switches.width - switches.spacing) / 2
        text: "Pairable"
        selected: root.adapter?.pairable ?? false
        onClicked: root.adapter.pairable = !root.adapter.pairable
      }
    }
  }

  ContextMenu {
    id: menu

    anchors.fill: parent
    onVisibleChanged: forgetEntry.asking = false

    MenuEntry {
      text: root.menuDevice?.connected ? "Disconnect" : "Connect"
      onClicked: {
        root.select(root.menuDevice);
        menu.close();
      }
    }

    MenuEntry {
      text: "Rename"
      onClicked: {
        root.renaming = root.menuDevice;
        menu.close();
      }
    }

    MenuEntry {
      text: "Auto-connect"
      checked: root.menuDevice?.trusted ?? false
      onClicked: root.menuDevice.trusted = !root.menuDevice.trusted
    }

    MenuEntry {
      id: forgetEntry

      property bool asking: false

      text: asking ? "Forget?" : "Forget"
      textColor: Colors.error
      onClicked: {
        if (asking) {
          root.menuDevice.forget();
          menu.close();
        } else {
          asking = true;
        }
      }
    }
  }
}
