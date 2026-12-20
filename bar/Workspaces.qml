import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  readonly property int buttonSize: 22
  readonly property int spacing: 4

  readonly property var ids: {
    const ids = new Set([1, 2, 3, 4, 5]);

    for (const workspace of Hyprland.workspaces.values) {
      // special ones have negative ids
      if (workspace.id > 0) {
        ids.add(workspace.id);
      }
    }

    return [...ids].sort((a, b) => a - b);
  }
  readonly property int activeId: Hyprland.focusedWorkspace?.id ?? -1

  // the special workspace on top of it, empty if it's closed
  readonly property string special: Hyprland.focusedMonitor?.lastIpcObject.specialWorkspace?.name ?? ""

  signal overviewRequested()

  implicitWidth: row.width
  implicitHeight: buttonSize

  Connections {
    target: Hyprland

    // quickshell doesn't update this one by itself
    function onRawEvent(event) {
      if (event.name === "activespecial") {
        Hyprland.refreshMonitors();
      }
    }
  }

  // two points follow the workspace, one is slower, so it stretches
  Rectangle {
    id: highlight

    readonly property int index: root.ids.indexOf(root.activeId)
    readonly property int target: index * (root.buttonSize + root.spacing)
    property real fast: target
    property real slow: target

    visible: index >= 0
    x: Math.min(fast, slow)
    width: Math.abs(fast - slow) + root.buttonSize
    height: root.buttonSize
    radius: 5
    color: Colors.primary

    Behavior on fast {
      NumberAnimation {
        duration: 150
        easing.type: Easing.OutCubic
      }
    }

    Behavior on slow {
      NumberAnimation {
        duration: 300
        easing.type: Easing.OutCubic
      }
    }
  }

  Row {
    id: row

    spacing: root.spacing

    Repeater {
      // ScriptModel keeps the ones that didn't change
      model: ScriptModel {
        values: root.ids
      }

      Item {
        id: button

        required property int modelData
        readonly property bool active: root.activeId === modelData
        readonly property bool covered: active && root.special !== ""

        // null if it isn't open
        readonly property HyprlandWorkspace workspace: Hyprland.workspaces.values.find(w => w.id === modelData) ?? null
        readonly property bool occupied: workspace?.toplevels.values.length > 0
        readonly property bool urgent: workspace?.urgent ?? false

        width: root.buttonSize
        height: root.buttonSize

        HoverBackground {
          visible: !button.active
          area: mouseArea
        }

        StyledText {
          anchors.centerIn: parent
          text: button.modelData
          color: button.active ? Colors.surface : Colors.surfaceText
          opacity: button.covered ? 0 : 1

          Behavior on color {
            ColorAnimation {
              duration: 150
            }
          }

          Behavior on opacity {
            NumberAnimation {
              duration: 150
            }
          }
        }

        Icon {
          anchors.centerIn: parent
          name: "star"
          size: 14
          color: Colors.surface
          opacity: button.covered ? 1 : 0

          Behavior on opacity {
            NumberAnimation {
              duration: 150
            }
          }
        }

        Rectangle {
          anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
          }
          width: 8
          height: 2
          radius: 1
          opacity: !button.active && (button.occupied || button.urgent) ? 1 : 0
          // primary looks the same as error on pink wallpapers
          color: button.urgent ? Colors.error : Colors.surfaceText

          Behavior on opacity {
            NumberAnimation {
              duration: 150
            }
          }
        }

        MouseArea {
          id: mouseArea

          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
              root.overviewRequested();
            } else if (button.covered) {
              Hyprland.dispatch(`hl.dsp.workspace.toggle_special("${root.special.replace("special:", "")}")`);
            } else {
              Hyprland.dispatch(`hl.dsp.focus({ workspace = "${button.modelData}" })`);
            }
          }
        }
      }
    }
  }
}
