import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  // a node can be a device or an app playing sound
  readonly property list<PwNode> nodes: Pipewire.nodes.values.filter(node => node.audio)
  readonly property list<PwNode> outputs: nodes.filter(node => node.type === PwNodeType.AudioSink)
  readonly property list<PwNode> inputs: nodes.filter(node => node.type === PwNodeType.AudioSource)
  readonly property list<PwNode> apps: nodes.filter(node => node.type === PwNodeType.AudioOutStream)

  property bool showInput: false // the microphones, instead of the speakers and apps

  panelWidth: 320
  atRight: true
  steps: [tabs, ...outputColumn.children]
  onOpenChanged: {
    if (open) {
      showInput = false;
    }
  }

  PwObjectTracker {
    objects: root.nodes
  }

  component Heading: StyledText {
    color: Qt.alpha(Colors.surfaceText, 0.6)
  }

  component VolumeRow: Column {
    id: volumeRow

    required property PwNode node
    required property string name
    property bool isApp: false
    property string icon: ""
    property string detail: ""
    readonly property PwNodeAudio audio: node?.ready ? node.audio : null
    readonly property bool muted: audio?.muted ?? false

    width: parent.width
    spacing: 4

    Item {
      width: parent.width
      height: Math.max(names.height, appIcon.visible ? appIcon.height : 0)

      AppIcon {
        id: appIcon

        anchors.verticalCenter: parent.verticalCenter
        visible: volumeRow.isApp
        name: volumeRow.name
        icon: volumeRow.icon
      }

      Column {
        id: names

        anchors {
          left: appIcon.visible ? appIcon.right : parent.left
          leftMargin: appIcon.visible ? 10 : 0
          right: percentText.left
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }

        StyledText {
          width: parent.width
          text: volumeRow.name
          textFormat: Text.PlainText
          elide: Text.ElideRight
        }

        StyledText {
          width: parent.width
          visible: text !== "" && text !== volumeRow.name // Spotify only repeats its name
          text: volumeRow.detail
          textFormat: Text.PlainText // titles come from websites, so never format them
          elide: Text.ElideRight
          color: Qt.alpha(Colors.surfaceText, 0.6)
        }
      }

      StyledText {
        id: percentText

        anchors {
          right: parent.right
          verticalCenter: parent.verticalCenter
        }
        text: volumeRow.muted ? "Muted" : `${Math.round((volumeRow.audio?.volume ?? 0) * 100)}%`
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

    LevelSlider {
      width: parent.width
      value: volumeRow.audio?.volume ?? 0
      // not see-through, or the line shows behind the handle
      barColor: volumeRow.muted ? Qt.tint(Colors.surface, Qt.alpha(Colors.surfaceText, 0.4)) : Colors.primary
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

    HoverBackground {
      area: rowArea
    }

    StyledText {
      anchors {
        left: parent.left
        right: parent.right
        margins: 8
        verticalCenter: parent.verticalCenter
      }
      text: deviceButton.node.description || deviceButton.node.name
      textFormat: Text.PlainText // devices choose their own names
      elide: Text.ElideRight
      color: deviceButton.selected ? Colors.surface : Colors.surfaceText
    }

    MouseArea {
      id: rowArea

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: deviceButton.clicked()
    }
  }

  Row {
    id: tabs

    width: parent.width
    spacing: 4
    bottomPadding: 4

    TextButton {
      width: (parent.width - parent.spacing) / 2
      text: "Output"
      selected: !root.showInput
      onClicked: root.showInput = false
    }

    TextButton {
      width: (parent.width - parent.spacing) / 2
      text: "Input"
      selected: root.showInput
      onClicked: root.showInput = true
    }
  }

  Column {
    id: outputColumn

    visible: !root.showInput
    width: parent.width
    spacing: 8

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
      text: "Apps"
    }

    StyledText {
      visible: root.apps.length === 0
      text: "Nothing is playing"
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }

    Repeater {
      model: root.apps

      VolumeRow {
        required property PwNode modelData
        readonly property DesktopEntry app: AudioApps.find(modelData)

        node: modelData
        isApp: true
        name: AudioApps.name(modelData)
        icon: app?.icon ?? ""
        detail: modelData.properties["media.name"] ?? "" // for browsers, the tab's title
      }
    }
  }

  Column {
    visible: root.showInput
    width: parent.width
    spacing: 8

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
