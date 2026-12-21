import Quickshell
import QtQuick
import qs.services
import qs.widgets

Column {
  id: root

  required property bool active // true while you can see it

  readonly property bool ready: LocalSend.name !== "" // it takes a moment after turning it on

  signal back

  spacing: 8

  onActiveChanged: {
    if (active) {
      LocalSend.scan();
    }
  }

  onReadyChanged: {
    if (active) {
      LocalSend.scan();
    }
  }

  function iconFor(kind) {
    const icons = {
      "mobile": "device-mobile",
      "desktop": "laptop",
      "web": "globe"
    };

    return icons[kind] ?? "monitor";
  }

  PageHeader {
    title: "LocalSend"
    error: LocalSend.error
    onBack: root.back()
  }

  ListView {
    id: list

    width: parent.width
    height: 112
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // ScriptModel keeps the ones that didn't change
    model: ScriptModel {
      values: LocalSend.devices
      objectProp: "id"
    }

    delegate: Item {
      id: deviceRow

      required property var modelData

      width: ListView.view.width
      height: 28

      Icon {
        id: deviceIcon

        anchors.verticalCenter: parent.verticalCenter
        x: 6
        name: root.iconFor(deviceRow.modelData.kind)
      }

      StyledText {
        anchors {
          left: deviceIcon.right
          leftMargin: 10
          right: parent.right
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: deviceRow.modelData.name
        textFormat: Text.PlainText // devices choose their own names
        elide: Text.ElideRight
      }
    }

    StyledText {
      anchors.centerIn: parent
      visible: list.count === 0
      text: !LocalSend.enabled ? "LocalSend is off" : LocalSend.scanning ? "Searching..." : "No devices found"
      color: Qt.alpha(Colors.surfaceText, 0.5)
    }
  }

  Item {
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
      text: LocalSend.name || "Not visible"
      textFormat: Text.PlainText
      elide: Text.ElideRight
    }

    TextButton {
      id: scanButton

      anchors.right: parent.right
      width: 100 // fixed, so it doesn't resize with the text
      text: !LocalSend.enabled ? "Turn on" : LocalSend.scanning ? "Scanning" : "Scan"
      selected: LocalSend.scanning
      onClicked: {
        if (LocalSend.enabled) {
          LocalSend.scan();
        } else {
          LocalSend.enabled = true;
        }
      }
    }
  }
}
