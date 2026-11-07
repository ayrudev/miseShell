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

  anchors {
    bottom: true
    right: true
  }
  exclusiveZone: 0 // reserve no space, but stay inside the frame

  margins {
    bottom: 10
    right: 10
  }
  implicitWidth: 320
  implicitHeight: content.implicitHeight + 32
  color: "transparent"
  visible: false

  HyprlandFocusGrab {
    windows: [root, root.bar]
    active: root.visible
    onCleared: root.visible = false
  }

  PwObjectTracker {
    objects: root.nodes
  }

  component Heading: Text {
    color: Qt.alpha(Colors.surfaceText, 0.6)
    font.pixelSize: 12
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

  Rectangle {
    id: panel

    anchors.fill: parent
    radius: root.cornerRadius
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
        text: "Output"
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
