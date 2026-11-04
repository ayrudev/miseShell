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

      width: 22
      height: 22
      radius: 5
      color: active ? Colors.primary : "transparent"

      Text {
        anchors.centerIn: parent
        text: button.modelData
        color: button.active ? Colors.surface : Colors.surfaceText
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = "${button.modelData}" })`)
      }
    }
  }
}
