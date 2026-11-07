import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import QtQuick

PanelWindow {
  id: root

  required property var bar // the bar's window
  required property int cornerRadius // the same as the frame's

  // a node can be a device or an app playing sound
  readonly property list<PwNode> nodes: Pipewire.nodes.values.filter(node => node.audio)
  readonly property list<PwNode> outputs: nodes.filter(node => node.type === PwNodeType.AudioSink)
  readonly property list<PwNode> inputs: nodes.filter(node => node.type === PwNodeType.AudioSource)
  readonly property list<PwNode> apps: nodes.filter(node => node.type === PwNodeType.AudioOutStream)

  anchors {
    bottom: true
    right: true
  }
  exclusiveZone: 0 // reserve no space, but stay inside the frame

  // room for the corners
  implicitWidth: 320 + cornerRadius
  implicitHeight: content.implicitHeight + 32 + cornerRadius
  color: "transparent"
  visible: false

  mask: Region {
    item: panel
  }

  HyprlandFocusGrab {
    windows: [root, root.bar]
    active: root.visible
    onCleared: root.visible = false
  }

  PwObjectTracker {
    objects: root.nodes
  }

  // zen says it's firefox, so check the program's name first ("zen-bin" -> "zen")
  function appName(node) {
    const program = (node.properties["application.process.binary"] ?? "").replace(/-bin$/, "");
    const entry = DesktopEntries.applications.values.find(app => app.id === program);
    return entry?.name || node.properties["application.name"] || node.description || node.name;
  }

  component Heading: Text {
    color: Qt.alpha(Colors.surfaceText, 0.6)
    font.pixelSize: 12
  }

  component VolumeRow: Column {
    id: volumeRow

    required property PwNode node
    required property string name
    property string detail: ""
    readonly property PwNodeAudio audio: node?.ready ? node.audio : null
    readonly property bool muted: audio?.muted ?? false

    width: parent.width
    spacing: 2

    Item {
      width: parent.width
      height: nameText.height

      Text {
        id: nameText

        anchors {
          left: parent.left
          right: percentText.left
          rightMargin: 8
        }
        text: volumeRow.name
        elide: Text.ElideRight
        color: Colors.surfaceText
      }

      Text {
        id: percentText

        anchors.right: parent.right
        text: volumeRow.muted ? "Muted" : `${Math.round((volumeRow.audio?.volume ?? 0) * 100)}%`
        color: Colors.surfaceText
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          if (volumeRow.audio) {
            volumeRow.audio.muted = !volumeRow.audio.muted;
          }
        }
      }
    }

    Text {
      width: parent.width
      visible: text !== "" && text !== volumeRow.name // Spotify only repeats its name
      text: volumeRow.detail
      textFormat: Text.PlainText // titles come from websites, so never format them
      elide: Text.ElideRight
      font.pixelSize: 12
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }

    LevelSlider {
      width: parent.width
      value: volumeRow.audio?.volume ?? 0
      barColor: volumeRow.muted ? Qt.alpha(Colors.surfaceText, 0.4) : Colors.primary
      onMoved: newValue => {
        if (volumeRow.audio) {
          volumeRow.audio.volume = newValue;
        }
      }
    }
  }

  component DeviceButton: Rectangle {
    id: deviceButton

    required property PwNode node
    required property bool selected

    signal clicked

    width: parent.width
    height: 28
    radius: 5
    color: selected ? Colors.primary : "transparent"

    Text {
      anchors {
        left: parent.left
        right: parent.right
        margins: 8
        verticalCenter: parent.verticalCenter
      }
      text: deviceButton.node.description || deviceButton.node.name
      elide: Text.ElideRight
      color: deviceButton.selected ? Colors.surface : Colors.surfaceText
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: deviceButton.clicked()
    }
  }

  FrameCorner {
    anchors {
      right: parent.right
      bottom: panel.top
    }
    radius: root.cornerRadius
  }

  FrameCorner {
    anchors {
      right: panel.left
      bottom: parent.bottom
    }
    radius: root.cornerRadius
  }

  Rectangle {
    id: panel

    anchors {
      fill: parent
      topMargin: root.cornerRadius
      leftMargin: root.cornerRadius
    }
    topLeftRadius: root.cornerRadius // the other corners touch the frame
    color: Colors.surface

    Column {
      id: content

      anchors {
        top: parent.top
        left: parent.left
        right: parent.right
        margins: 16
      }
      spacing: 8

      Heading {
        text: "Apps"
      }

      Text {
        visible: root.apps.length === 0
        text: "Nothing is playing"
        color: Colors.surfaceText
      }

      Repeater {
        model: root.apps

        VolumeRow {
          required property PwNode modelData
          node: modelData
          name: root.appName(modelData)
          detail: modelData.properties["media.name"] ?? "" // for browsers, the tab's title
        }
      }

      Heading {
        text: "Output"
      }

      VolumeRow {
        node: Pipewire.defaultAudioSink
        name: "Volume"
      }

      Repeater {
        model: root.outputs

        DeviceButton {
          required property PwNode modelData
          node: modelData
          selected: modelData === Pipewire.defaultAudioSink
          onClicked: Pipewire.preferredDefaultAudioSink = modelData
        }
      }

      Heading {
        text: "Input"
      }

      VolumeRow {
        node: Pipewire.defaultAudioSource
        name: "Volume"
      }

      Repeater {
        model: root.inputs

        DeviceButton {
          required property PwNode modelData
          node: modelData
          selected: modelData === Pipewire.defaultAudioSource
          onClicked: Pipewire.preferredDefaultAudioSource = modelData
        }
      }
    }
  }
}
