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
  property bool askPassword: false
  property string error: ""

  signal back

  spacing: 8

  onActiveChanged: {
    askPassword = false;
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
      askPassword = true;
    } else {
      error = "Not supported"; // such as company networks with a username
    }
  }

  function submitPassword() {
    if (passwordInput.text.length < 8) {
      error = "Too short"; // Wi-Fi passwords have at least 8 characters
      return;
    }

    error = "";
    target?.connectWithPsk(passwordInput.text);
  }

  onAskPasswordChanged: {
    passwordInput.text = "";

    if (askPassword) {
      passwordInput.forceActiveFocus();
    }
  }

  Connections {
    target: root.active ? root.target : null

    function onConnectedChanged() {
      if (root.target.connected) {
        root.askPassword = false;
      }
    }

    // could be a wrong saved password
    function onConnectionFailed(reason) {
      if (reason === ConnectionFailReason.NoSecrets) {
        root.askPassword = true;
        root.error = "Wrong password";
      } else {
        root.error = "Couldn't connect";
      }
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
      onClicked: {
        if (root.askPassword) {
          root.askPassword = false;
          root.error = "";
        } else {
          root.back();
        }
      }
    }

    StyledText {
      anchors {
        left: backButton.right
        leftMargin: 10
        right: errorText.left
        rightMargin: 8
        verticalCenter: parent.verticalCenter
      }
      text: root.askPassword ? root.target?.name ?? "" : "Wi-Fi"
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

  Item {
    visible: root.askPassword
    width: parent.width
    height: 72

    Rectangle {
      id: passwordBox

      width: parent.width
      height: 32
      radius: 5
      color: Qt.alpha(Colors.surfaceText, 0.1)

      TextInput {
        id: passwordInput

        anchors {
          top: parent.top
          bottom: parent.bottom
          left: parent.left
          leftMargin: 10
          right: parent.right
          rightMargin: 10
        }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        echoMode: TextInput.Password
        color: Colors.surfaceText
        font: placeholder.font
        onAccepted: root.submitPassword()
        Keys.onEscapePressed: root.askPassword = false
      }

      StyledText {
        id: placeholder

        anchors {
          left: parent.left
          leftMargin: 10
          verticalCenter: parent.verticalCenter
        }
        visible: passwordInput.text === ""
        text: "Password"
        color: Qt.alpha(Colors.surfaceText, 0.5)
      }
    }

    Rectangle {
      anchors {
        top: passwordBox.bottom
        topMargin: 8
      }
      width: parent.width
      height: 32
      radius: 5
      color: Colors.primary

      StyledText {
        anchors.centerIn: parent
        text: root.target?.state === ConnectionState.Connecting ? "Connecting..." : "Connect"
        color: Colors.surface
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.submitPassword()
      }
    }
  }

  ListView {
    visible: !root.askPassword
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
