import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.widgets

// the last three need a second click
BarPanel {
  id: root

  readonly property var actions: [
    { name: "Lock", icon: "lock", command: "quickshell ipc call lock lock" },
    // hypridle locks first
    { name: "Sleep", icon: "moon", command: "systemctl suspend-then-hibernate" },
    { name: "Log out", icon: "sign-out", confirm: true, command: "command -v hyprshutdown && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'" },
    { name: "Restart", icon: "arrow-clockwise", confirm: true, command: "systemctl reboot" },
    { name: "Shut down", icon: "power", confirm: true, command: "systemctl poweroff" }
  ]

  property int current: 0
  property bool asking: false // waiting for the second click

  panelWidth: 5 * 104 + 4 * 8 + 32
  atTop: true
  onCurrentChanged: asking = false
  onOpenChanged: {
    current = 0;
    asking = false;

    if (open) {
      buttons.forceActiveFocus();
    }
  }

  function press(index) {
    const action = actions[index];
    current = index; // this also stops asking about another one

    if (action.confirm && !asking) {
      asking = true;
      return;
    }

    open = false;
    Quickshell.execDetached(["sh", "-c", action.command]);
  }

  IpcHandler {
    target: "power"

    function toggle(): void {
      root.open = !root.open;
    }
  }

  Row {
    id: buttons

    spacing: 8
    Keys.onLeftPressed: root.current = Math.max(0, root.current - 1)
    Keys.onRightPressed: root.current = Math.min(root.actions.length - 1, root.current + 1)
    // or holding enter would confirm it
    Keys.onReturnPressed: event => {
      if (!event.isAutoRepeat) {
        root.press(root.current);
      }
    }
    Keys.onEnterPressed: event => {
      if (!event.isAutoRepeat) {
        root.press(root.current);
      }
    }

    Repeater {
      model: root.actions

      Rectangle {
        id: button

        required property int index
        required property var modelData
        readonly property bool selected: root.current === index
        readonly property bool asking: selected && root.asking
        readonly property color contentColor: asking ? Colors.surface : Colors.surfaceText

        width: 104
        height: 96
        radius: 8
        scale: press.value
        color: asking ? Colors.error : Qt.alpha(Colors.surfaceText, selected ? 0.2 : 0.1)

        PressScale {
          id: press
          area: buttonArea
        }

        Column {
          anchors.centerIn: parent
          spacing: 10

          Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: button.modelData.icon
            size: 32
            color: button.contentColor
          }

          StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: button.asking ? "Sure?" : button.modelData.name
            color: button.contentColor
          }
        }

        MouseArea {
          id: buttonArea

          anchors.fill: parent
          anchors.margins: pressed ? -4 : 0
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onPositionChanged: root.current = button.index
          onClicked: root.press(button.index)
        }
      }
    }
  }
}
