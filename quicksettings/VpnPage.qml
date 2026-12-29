import Quickshell
import QtQuick
import qs.services
import qs.widgets

Column {
  id: root

  signal back

  spacing: 8

  PageHeader {
    title: "VPN"
    error: Vpn.error
    hasSwitch: true
    checked: Vpn.current !== null
    onToggled: Vpn.toggle()
    onBack: root.back()
  }

  ListView {
    width: parent.width
    height: 140
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // ScriptModel keeps the ones that didn't change
    model: ScriptModel {
      values: Vpn.connections
      objectProp: "id"
    }

    delegate: Item {
      id: vpnRow

      required property var modelData
      readonly property bool connected: modelData.state === "activated"
      readonly property bool connecting: Vpn.target === modelData.id || modelData.state === "activating"
      property color textColor: connected ? Colors.primary : Colors.surfaceText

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
        id: shield

        anchors.verticalCenter: parent.verticalCenter
        x: 6
        name: "shield-check"
        color: vpnRow.textColor
        connecting: vpnRow.connecting
        disconnecting: vpnRow.modelData.state === "deactivating"
        connected: vpnRow.connected
      }

      StyledText {
        anchors {
          left: shield.right
          leftMargin: 10
          right: stateText.left
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: vpnRow.modelData.name
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: vpnRow.textColor
      }

      StyledText {
        id: stateText

        anchors {
          right: parent.right
          rightMargin: 6
          verticalCenter: parent.verticalCenter
        }
        text: vpnRow.connected && Vpn.silent ? "No answer" : ""
        color: Colors.error
      }

      MouseArea {
        id: rowArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          if (vpnRow.connected || vpnRow.connecting) {
            Vpn.disconnect();
          } else {
            Vpn.connectTo(vpnRow.modelData.id);
          }
        }
      }
    }
  }

  TextButton {
    width: parent.width
    text: "Connect at startup"
    selected: Vpn.atStartup
    onClicked: Vpn.setAtStartup(!Vpn.atStartup)
  }
}
