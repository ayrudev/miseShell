import Quickshell
import Quickshell.Bluetooth
import QtQuick

Item {
  id: root

  required property bool active // true while you can see it

  readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter // null without Bluetooth

  // copy it first, sort() changes the list
  readonly property var paired: [...Bluetooth.devices.values]
    .filter(device => device.paired)
    .sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))

  property BluetoothDevice target: null // the one being connected
  property string error: ""

  signal back

  implicitHeight: column.height

  onActiveChanged: {
    error = "";
  }

  function select(device) {
    error = "";

    if (device.connected) {
      target = null;
      device.disconnect();
      return;
    }

    target = device;
    device.connect();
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

    function onConnectedChanged() {
      if (root.target.connected) {
        root.target = null;
      }
    }

    function onStateChanged() {
      if (root.target.state === BluetoothDeviceState.Disconnected) {
        root.error = "Couldn't connect";
      }
    }
  }

  Column {
    id: column

    width: parent.width
    spacing: 8

    PageHeader {
      title: "Bluetooth"
      error: root.error
      onBack: root.back()
    }

    ListView {
      id: list

      width: parent.width
      height: 180
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      // ScriptModel keeps the ones that didn't change
      model: ScriptModel {
        values: root.adapter?.enabled ? root.paired : []
      }

      delegate: Item {
        id: deviceRow

        required property BluetoothDevice modelData // null for a moment when it disappears
        readonly property bool busy: modelData !== null && (modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting)
        readonly property color textColor: modelData?.connected ? Colors.primary : Colors.surfaceText

        width: ListView.view.width
        height: 28

        Icon {
          id: deviceIcon

          anchors.verticalCenter: parent.verticalCenter
          x: 6
          name: root.iconFor(deviceRow.modelData)
          color: deviceRow.textColor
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
          text: deviceRow.modelData?.name ?? ""
          textFormat: Text.PlainText // devices choose their own names
          elide: Text.ElideRight
          color: deviceRow.textColor
        }

        StyledText {
          id: stateText

          anchors {
            right: parent.right
            rightMargin: 6
            verticalCenter: parent.verticalCenter
          }
          text: {
            const device = deviceRow.modelData;

            if (deviceRow.busy) {
              return "...";
            }

            return device?.connected && device.batteryAvailable ? `${Math.round(device.battery * 100)}%` : "";
          }
          color: deviceRow.textColor
        }

        MouseArea {
          anchors.fill: parent
          enabled: !deviceRow.busy
          cursorShape: Qt.PointingHandCursor
          onClicked: root.select(deviceRow.modelData)
        }
      }

      StyledText {
        anchors.centerIn: parent
        visible: list.count === 0
        text: !root.adapter?.enabled ? "Bluetooth is off" : "No paired devices"
        color: Qt.alpha(Colors.surfaceText, 0.5)
      }
    }
  }
}
