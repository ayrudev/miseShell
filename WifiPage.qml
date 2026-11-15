import Quickshell
import Quickshell.Io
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
  property bool showPassword: false
  property string error: ""

  property var saved: []
  property bool showSaved: false
  property string forgetting: "" // the id of the saved network waiting for a second click

  signal back

  spacing: 8

  onActiveChanged: {
    askPassword = false;
    error = "";
    showSaved = false;
  }

  onShowSavedChanged: {
    forgetting = "";

    if (showSaved) {
      savedReader.running = true;
    }
  }

  function bars(network) {
    return Math.max(1, Math.ceil((network?.signalStrength ?? 0) * 3));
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
    showPassword = false;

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

  // quickshell only knows the ones in range, ask networkmanager
  Process {
    id: savedReader

    command: ["nmcli", "-t", "-f", "UUID,TYPE,NAME", "connection", "show"]
    stdout: StdioCollector {
      onStreamFinished: {
        // <id>:802-11-wireless:<name>, with \ before a :
        root.saved = text.trim().split("\n")
          .map(line => line.match(/^([^:]+):802-11-wireless:(.*)$/))
          .filter(match => match !== null)
          .map(match => ({ id: match[1], name: match[2].replace(/\\(.)/g, "$1") }))
          .sort((a, b) => a.name.localeCompare(b.name));
      }
    }
  }

  Process {
    id: forgetter
    onExited: savedReader.running = true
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
          right: eyeButton.left
        }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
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

      MouseArea {
        id: eyeButton

        anchors.right: parent.right
        width: 36
        height: parent.height
        cursorShape: Qt.PointingHandCursor
        onClicked: root.showPassword = !root.showPassword

        Icon {
          anchors.centerIn: parent
          name: root.showPassword ? "eye-slash" : "eye"
          opacity: 0.7
        }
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
    height: 224 - (savedList.visible ? savedList.height + root.spacing : 0)
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // ScriptModel keeps the ones that didn't change
    model: ScriptModel {
      values: root.networks
    }

    delegate: Item {
      id: networkRow

      required property WifiNetwork modelData // null for a moment when it goes out of range
      readonly property bool busy: modelData?.stateChanging ?? false
      readonly property bool needsPassword: modelData !== null && !modelData.known && modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
      readonly property color textColor: modelData?.connected ? Colors.primary : Colors.surfaceText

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
        text: networkRow.modelData?.name ?? ""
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

  Item {
    visible: !root.askPassword
    width: parent.width
    height: 28

    Icon {
      id: savedArrow

      anchors.verticalCenter: parent.verticalCenter
      x: 6
      name: root.showSaved ? "caret-down" : "caret-right"
    }

    StyledText {
      anchors {
        left: savedArrow.right
        leftMargin: 10
        verticalCenter: parent.verticalCenter
      }
      text: "Saved Networks"
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: root.showSaved = !root.showSaved
    }
  }

  ListView {
    id: savedList

    visible: !root.askPassword && root.showSaved
    width: parent.width
    height: root.showSaved ? Math.min(4, count) * 28 : 0 // scrolls when there are more
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: root.saved

    delegate: Item {
      id: savedRow

      required property var modelData
      readonly property bool asking: root.forgetting === modelData.id

      width: ListView.view.width
      height: 28

      StyledText {
        anchors {
          left: parent.left
          leftMargin: 32
          right: forgetItem.left
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: savedRow.modelData.name
        textFormat: Text.PlainText
        elide: Text.ElideRight
      }

      Item {
        id: forgetItem

        anchors {
          right: parent.right
          rightMargin: 6
        }
        width: savedRow.asking ? forgetText.width : 16
        height: parent.height

        Icon {
          anchors.centerIn: parent
          visible: !savedRow.asking
          name: "trash"
          opacity: 0.5
        }

        StyledText {
          id: forgetText

          anchors.verticalCenter: parent.verticalCenter
          visible: savedRow.asking
          text: "Forget?"
          color: Colors.error
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (savedRow.asking) {
              forgetter.exec(["nmcli", "connection", "delete", "uuid", savedRow.modelData.id]);
            } else {
              root.forgetting = savedRow.modelData.id;
            }
          }
        }
      }
    }
  }
}
