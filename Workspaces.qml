import QtQuick
import Quickshell.Hyprland

Row {
  spacing: 4

  Repeater {
    model: [1, 2, 3, 4, 5]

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
