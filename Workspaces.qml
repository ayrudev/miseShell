import QtQuick
import Quickshell.Hyprland

Row {
  spacing: 4

  Repeater {
    model: {
      const ids = new Set([1, 2, 3, 4, 5]);

      for (const workspace of Hyprland.workspaces.values) {
        // special ones have negative ids
        if (workspace.id > 0) {
          ids.add(workspace.id);
        }
      }

      return [...ids].sort((a, b) => a - b);
    }

    Rectangle {
      id: button

      required property int modelData
      readonly property bool active: Hyprland.focusedWorkspace?.id === modelData

      // null if it isn't open
      readonly property HyprlandWorkspace workspace: Hyprland.workspaces.values.find(w => w.id === modelData) ?? null
      readonly property bool occupied: workspace?.toplevels.values.length > 0
      readonly property bool urgent: workspace?.urgent ?? false

      width: 22
      height: 22
      radius: 5
      color: active ? Colors.primary : "transparent"

      HoverBackground {
        visible: !button.active
        area: mouseArea
      }

      StyledText {
        anchors.centerIn: parent
        text: button.modelData
        color: button.active ? Colors.surface : Colors.surfaceText
      }

      Rectangle {
        anchors {
          top: parent.top
          horizontalCenter: parent.horizontalCenter
        }
        width: 8
        height: 2
        radius: 1
        visible: !button.active && (button.occupied || button.urgent)
        // primary looks the same as error on pink wallpapers
        color: button.urgent ? Colors.error : Colors.surfaceText
      }

      MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = "${button.modelData}" })`)
      }
    }
  }
}
