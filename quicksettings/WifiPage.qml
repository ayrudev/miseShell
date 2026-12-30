import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQml
import QtQuick
import qs.services
import qs.widgets

Column {
  id: root

  required property bool active // true while you can see it

  readonly property var adapters: [...Networking.devices.values].filter(device => device.type === DeviceType.Wifi)
  property string chosen: "" // the name of an adapter, or empty for automatic
  readonly property var chosenAdapter: adapters.find(adapter => adapter.name === chosen) ?? null
  readonly property var usedAdapters: chosenAdapter ? [chosenAdapter] : adapters
  readonly property var networks: bestOfEach()

  property WifiNetwork target: null // the one we last tried to connect to
  property bool askPassword: false
  property bool showPassword: false
  property string error: ""

  property var saved: []

  signal back

  spacing: 8

  onActiveChanged: {
    askPassword = false;
    error = "";
    savedList.open = false;
  }

  function bars(network) {
    return Math.max(1, Math.ceil((network?.signalStrength ?? 0) * 3));
  }

  // every adapter has its own list, and mostly the same networks in it
  function bestOfEach() {
    const found = new Map();

    for (const adapter of usedAdapters) {
      const inUse = [...adapter.networks.values].some(network => network.connected);

      for (const network of adapter.networks.values) {
        if (network.name === "") {
          continue;
        }

        const busy = [ConnectionState.Connecting, ConnectionState.Disconnecting].includes(network.state);
        // the one in use before a stronger one, or you'd end up connected twice
        const rank = network.connected ? 30 : busy ? 20 : (inUse ? 10 : 0) + bars(network);
        const other = found.get(network.name);
        const best = other && other.rank >= rank ? other : { rank: rank, network: network };

        found.set(network.name, {
          rank: best.rank,
          network: best.network,
          known: network.known || (other?.known ?? false),
          strongest: Math.max(bars(network), other?.strongest ?? 0)
        });
      }
    }

    // connected, saved, then strongest. by bars, the exact signal changes all the time and
    // the rows would jump
    return [...found.values()]
      .sort((a, b) => b.network.connected - a.network.connected || b.known - a.known || b.strongest - a.strongest || a.network.name.localeCompare(b.network.name))
      .map(entry => entry.network);
  }

  function select(network) {
    error = "";

    if (network.connected) {
      const name = network.name;
      // more than one adapter can be on it
      usedAdapters.forEach(adapter => [...adapter.networks.values].find(other => other.name === name && other.connected)?.disconnect());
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

  function stopAsking() {
    askPassword = false;
    error = "";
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
  Instantiator {
    model: Networking.devices

    delegate: Binding {
      required property var modelData

      when: modelData.type === DeviceType.Wifi
      target: modelData
      property: "scannerEnabled"
      value: root.active
    }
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

  PageHeader {
    title: root.askPassword ? root.target?.name ?? "" : "Wi-Fi"
    error: root.error
    hasSwitch: !root.askPassword
    checked: Networking.wifiEnabled
    onToggled: {
      root.error = "";
      Networking.wifiEnabled = !Networking.wifiEnabled;
    }
    onBack: {
      if (root.askPassword) {
        root.stopAsking();
      } else {
        root.back();
      }
    }
  }

  Item {
    visible: root.askPassword
    width: parent.width
    height: 80

    Rectangle {
      id: passwordBox

      width: parent.width
      height: 40
      radius: 8
      color: Qt.alpha(Colors.surfaceText, 0.1)

      TextInput {
        id: passwordInput

        anchors {
          top: parent.top
          bottom: parent.bottom
          left: parent.left
          leftMargin: 12
          right: eyeButton.left
        }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
        color: Colors.surfaceText
        selectionColor: Colors.primary
        selectedTextColor: Colors.surface
        font: placeholder.font
        onAccepted: root.submitPassword()
        onVisibleChanged: {
          if (!visible) {
            focus = false; // or it still gets esc
          }
        }
        Keys.onEscapePressed: root.stopAsking()
      }

      StyledText {
        id: placeholder

        anchors {
          left: parent.left
          leftMargin: 12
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
          opacity: 0.6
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

  Flow {
    id: adapterRow

    visible: root.adapters.length > 1 && !root.askPassword
    width: parent.width
    spacing: 4

    Repeater {
      model: ["", ...root.adapters.map(adapter => adapter.name)]

      TextButton {
        required property string modelData

        // usb ones can have long names, then it needs another line
        width: Math.max(textWidth, Math.floor((adapterRow.width - root.adapters.length * adapterRow.spacing) / (root.adapters.length + 1)))
        text: modelData || "Automatic"
        selected: (root.chosenAdapter?.name ?? "") === modelData
        onClicked: root.chosen = modelData
      }
    }
  }

  ListView {
    visible: !root.askPassword
    width: parent.width
    height: 224 - savedList.listHeight - (adapterRow.visible ? adapterRow.height + root.spacing : 0)
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // ScriptModel keeps the ones that didn't change
    model: ScriptModel {
      values: root.networks
    }

    delegate: Item {
      id: networkRow

      required property WifiNetwork modelData // null for a moment when it goes out of range
      readonly property bool needsPassword: modelData !== null && !modelData.known && modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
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

      WifiIcon {
        id: signalIcon

        anchors.verticalCenter: parent.verticalCenter
        x: 6
        bars: root.bars(networkRow.modelData)
        connecting: networkRow.modelData?.state === ConnectionState.Connecting
        disconnecting: networkRow.modelData?.state === ConnectionState.Disconnecting
        connected: networkRow.modelData?.connected ?? false
        color: networkRow.textColor
      }

      StyledText {
        anchors {
          left: signalIcon.right
          leftMargin: 10
          right: lockIcon.left
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: networkRow.modelData?.name ?? ""
        textFormat: Text.PlainText // anyone can name a network anything
        elide: Text.ElideRight
        color: networkRow.textColor
      }

      Icon {
        id: lockIcon

        anchors {
          right: parent.right
          rightMargin: 6
          verticalCenter: parent.verticalCenter
        }
        visible: networkRow.needsPassword
        name: "lock"
        size: 14
        opacity: 0.6
      }

      MouseArea {
        id: rowArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.select(networkRow.modelData)
      }
    }

    StyledText {
      anchors.centerIn: parent
      visible: root.networks.length === 0
      text: Networking.wifiEnabled ? "Searching..." : "Wi-Fi is off"
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }
  }

  SavedList {
    id: savedList

    visible: !root.askPassword
    title: "Saved networks"
    entries: root.saved
    onOpenChanged: {
      if (open) {
        savedReader.running = true;
      }
    }
    onForget: id => forgetter.exec(["nmcli", "connection", "delete", "uuid", id])
  }
}
