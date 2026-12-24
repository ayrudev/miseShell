import Quickshell
import QtQuick
import qs.services
import qs.widgets

Column {
  id: root

  required property bool active // true while you can see it

  property string selected: "" // the id of a device
  readonly property var device: LocalSend.devices.find(device => device.id === selected) ?? null
  readonly property string what: LocalSend.files.length > 1 ? `${LocalSend.files.length} files ` : ""
  readonly property bool ready: LocalSend.name !== "" // it takes a moment after turning it on

  signal back
  signal pickFiles

  spacing: 8

  onActiveChanged: {
    LocalSend.pageOpen = active;

    if (active) {
      LocalSend.scan();
    } else {
      LocalSend.result = "";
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

    delegate: Rectangle {
      id: deviceRow

      required property var modelData
      readonly property bool selected: root.selected === modelData.id
      readonly property color textColor: selected ? Colors.surface : Colors.surfaceText

      width: ListView.view.width
      height: 28
      radius: 5
      color: selected ? Colors.primary : "transparent"

      HoverBackground {
        area: rowArea
      }

      Icon {
        id: deviceIcon

        anchors.verticalCenter: parent.verticalCenter
        x: 6
        name: root.iconFor(deviceRow.modelData.kind)
        color: deviceRow.textColor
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
        color: deviceRow.textColor
      }

      MouseArea {
        id: rowArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.selected = deviceRow.selected ? "" : deviceRow.modelData.id
      }
    }

    StyledText {
      anchors.centerIn: parent
      visible: list.count === 0
      text: !LocalSend.enabled ? "LocalSend is off" : LocalSend.scanning ? "Searching..." : "No devices found"
      color: Qt.alpha(Colors.surfaceText, 0.6)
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

  Rectangle {
    width: parent.width
    height: 1
    color: Qt.alpha(Colors.surfaceText, 0.15)
  }

  ListView {
    visible: LocalSend.files.length > 0
    width: parent.width
    height: Math.min(4, count) * 28 // scrolls when there are more
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: LocalSend.files

    delegate: Item {
      id: fileRow

      required property string modelData

      width: ListView.view.width
      height: 28

      Icon {
        id: fileIcon

        anchors.verticalCenter: parent.verticalCenter
        x: 6
        name: "file"
      }

      StyledText {
        anchors {
          left: fileIcon.right
          leftMargin: 10
          right: removeButton.left
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: fileRow.modelData.replace(/\/$/, "").replace(/^.*\//, "")
        textFormat: Text.PlainText
        elide: Text.ElideMiddle
      }

      MouseArea {
        id: removeButton

        anchors.right: parent.right
        visible: LocalSend.sending === null
        width: 28
        height: parent.height
        cursorShape: Qt.PointingHandCursor
        onClicked: LocalSend.files = LocalSend.files.filter(path => path !== fileRow.modelData)

        Icon {
          anchors.centerIn: parent
          name: "x-circle"
          opacity: 0.6
        }
      }
    }
  }

  Item {
    visible: LocalSend.text !== ""
    width: parent.width
    height: textPreview.height + 12

    StyledText {
      id: textPreview

      anchors {
        left: parent.left
        leftMargin: 6
        right: clearButton.left
        verticalCenter: parent.verticalCenter
      }
      text: LocalSend.text.slice(0, 500) // it can be huge
      textFormat: Text.PlainText
      wrapMode: Text.Wrap
      maximumLineCount: 4
      elide: Text.ElideRight
    }

    MouseArea {
      id: clearButton

      anchors.right: parent.right
      visible: LocalSend.sending === null
      width: 28
      height: 28
      cursorShape: Qt.PointingHandCursor
      onClicked: LocalSend.clear()

      Icon {
        anchors.centerIn: parent
        name: "x-circle"
        opacity: 0.6
      }
    }
  }

  Row {
    id: sources

    visible: LocalSend.sending === null
    width: parent.width
    spacing: 4

    TextButton {
      width: (sources.width - sources.spacing) / 2
      icon: "plus"
      text: "Add files"
      onClicked: root.pickFiles()
    }

    TextButton {
      width: (sources.width - sources.spacing) / 2
      icon: "clipboard-text"
      text: "Paste"
      onClicked: LocalSend.paste()
    }
  }

  StyledText {
    visible: text !== "" && LocalSend.sending === null
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    text: LocalSend.result
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    color: LocalSend.failed ? Colors.error : Colors.primary
  }

  Rectangle {
    readonly property bool possible: root.device !== null && LocalSend.hasSomething

    visible: LocalSend.sending === null
    width: parent.width
    height: 32
    radius: 5
    color: possible ? Colors.primary : Qt.alpha(Colors.surfaceText, 0.1)

    StyledText {
      anchors.centerIn: parent
      width: Math.min(implicitWidth, parent.width - 16)
      text: !LocalSend.hasSomething ? "Nothing to send yet" : root.device ? `Send ${root.what}to ${root.device.name}` : "Choose a device"
      textFormat: Text.PlainText
      elide: Text.ElideRight
      color: parent.possible ? Colors.surface : Qt.alpha(Colors.surfaceText, 0.5)
    }

    MouseArea {
      anchors.fill: parent
      visible: parent.possible // with enabled it keeps the hand cursor
      cursorShape: Qt.PointingHandCursor
      onClicked: LocalSend.sendTo(root.device)
    }
  }

  Item {
    readonly property real progress: (LocalSend.sending?.sent ?? 0) / Math.max(1, LocalSend.sending?.size ?? 0)

    visible: LocalSend.sending !== null
    width: parent.width
    height: 32

    StyledText {
      anchors {
        left: parent.left
        leftMargin: 6
        right: stopButton.left
        rightMargin: 8
      }
      text: LocalSend.sending?.size > 0 ? `Sending to ${LocalSend.sending.device}, ${Math.floor(parent.progress * 100)}%` : `Waiting for ${LocalSend.sending?.device ?? ""}...`
      textFormat: Text.PlainText
      elide: Text.ElideRight
    }

    Rectangle {
      anchors {
        left: parent.left
        leftMargin: 6
        right: stopButton.left
        rightMargin: 12
        bottom: parent.bottom
        bottomMargin: 4
      }
      height: 4
      radius: 2
      color: Qt.alpha(Colors.surfaceText, 0.2)

      Rectangle {
        width: parent.width * Math.min(1, parent.parent.progress)
        height: parent.height
        radius: 2
        color: Colors.primary

        Behavior on width {
          NumberAnimation {
            duration: 200
          }
        }
      }
    }

    TextButton {
      id: stopButton

      anchors {
        right: parent.right
        verticalCenter: parent.verticalCenter
      }
      text: "Cancel"
      onClicked: LocalSend.stopSending()
    }
  }
}
