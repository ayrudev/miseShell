import Quickshell
import Quickshell.Networking
import QtQuick

Column {
  id: root

  required property bool active // true while you can see it

  readonly property var device: Networking.devices.values.find(device => device.type === DeviceType.Wifi) ?? null
  // connected, saved, then strongest. by bars, the exact signal changes all the time and
  // the rows would jump
  readonly property var networks: [...(device?.networks.values ?? [])]
    .filter(network => network.name !== "")
    .sort((a, b) => b.connected - a.connected || b.known - a.known || bars(b) - bars(a) || a.name.localeCompare(b.name))

  property WifiNetwork target: null // the one we last tried to connect to
  property string error: ""

  signal back

  spacing: 8

  onActiveChanged: {
    error = "";
  }

  function bars(network) {
    return Math.max(1, Math.ceil(network.signalStrength * 3));
  }

  function select(network) {
    error = "";

    if (network.connected) {
      network.disconnect();
      return;
    }

    target = network;

    if (network.known || network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe) {
      network.connect();
    } else if ([WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(network.security)) {
      error = "Needs a password";
    } else {
      error = "Not supported"; // such as company networks with a username
    }
  }

  Connections {
    target: root.active ? root.target : null

    function onConnectionFailed(reason) {
      root.error = reason === ConnectionFailReason.NoSecrets ? "Wrong password" : "Couldn't connect";
    }
  }

  // scanning uses battery
  Binding {
    when: root.device !== null
    target: root.device
    property: "scannerEnabled"
    value: root.active
  }

  Item {
    width: parent.width
    height: 28

    IconButton {
      id: backButton

      width: 28
      height: 28
      icon: "caret-left"
      onClicked: root.back()
    }

    StyledText {
      anchors {
        left: backButton.right
        leftMargin: 10
        right: errorText.left
        rightMargin: 8
        verticalCenter: parent.verticalCenter
      }
      text: "Wi-Fi"
      textFormat: Text.PlainText
      elide: Text.ElideRight
    }

    StyledText {
      id: errorText

      anchors {
        right: parent.right
        verticalCenter: parent.verticalCenter
      }
      text: root.error
      color: Colors.error
    }
  }

  ListView {
    width: parent.width
    height: 224
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // ScriptModel keeps the ones that didn't change
    model: ScriptModel {
      values: root.networks
    }

    delegate: Item {
      id: networkRow

      required property WifiNetwork modelData
      readonly property bool busy: modelData.stateChanging
      readonly property bool needsPassword: !modelData.known && modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
      readonly property color textColor: modelData.connected ? Colors.primary : Colors.surfaceText

      width: ListView.view.width
      height: 28

      Icon {
        id: signalIcon

        anchors.verticalCenter: parent.verticalCenter
        x: 6
        name: ["wifi-low", "wifi-medium", "wifi-high"][root.bars(networkRow.modelData) - 1]
        color: networkRow.textColor
      }

      StyledText {
        anchors {
          left: signalIcon.right
          leftMargin: 10
          right: stateItem.left
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: networkRow.modelData.name
        textFormat: Text.PlainText // anyone can name a network anything
        elide: Text.ElideRight
        color: networkRow.textColor
      }

      Item {
        id: stateItem

        anchors {
          right: parent.right
          rightMargin: 6
          verticalCenter: parent.verticalCenter
        }
        width: 24
        height: 16

        StyledText {
          anchors.centerIn: parent
          visible: networkRow.busy
          text: "..."
        }

        Icon {
          anchors.right: parent.right
          visible: !networkRow.busy && networkRow.needsPassword
          name: "lock"
          size: 14
          opacity: 0.5
        }
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.select(networkRow.modelData)
      }
    }

    StyledText {
      anchors.centerIn: parent
      visible: root.networks.length === 0
      text: Networking.wifiEnabled ? "Searching..." : "Wi-Fi is off"
      color: Qt.alpha(Colors.surfaceText, 0.5)
    }
  }
}
