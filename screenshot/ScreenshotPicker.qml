import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

// a frozen picture of the screen to choose from
PanelWindow {
  id: root

  required property string stage
  required property int countdown
  required property int cornerRadius

  readonly property bool choosing: stage === "choosing" && picture.hasContent
  readonly property real scale: devicePixelRatio // the screen's one is rounded up

  property bool dragging: false
  property point start
  property point mouse: Qt.point(-1, -1)

  // rounded, because grim only takes whole numbers
  readonly property rect dragged: {
    const left = Math.round(Math.max(0, Math.min(start.x, mouse.x)));
    const top = Math.round(Math.max(0, Math.min(start.y, mouse.y)));
    const right = Math.round(Math.min(width, Math.max(start.x, mouse.x)));
    const bottom = Math.round(Math.min(height, Math.max(start.y, mouse.y)));
    return Qt.rect(left, top, right - left, bottom - top);
  }

  // the ones you can see, topmost first
  readonly property var windows: {
    const monitor = Hyprland.monitors.values.find(m => m.name === screen?.name);
    const special = monitor?.lastIpcObject.specialWorkspace?.name ?? "";

    if (stage !== "choosing" || !monitor) {
      return [];
    }

    // specials cover the normal ones, then fullscreen, floating and the last used
    const order = info => (info.workspace.name === special ? 0 : 10000) + (info.fullscreen ? 0 : info.floating ? 1000 : 2000) + info.focusHistoryID;

    return Hyprland.toplevels.values.map(toplevel => toplevel.lastIpcObject).filter(info => info.at && [monitor.activeWorkspace?.name, special].includes(info.workspace.name)).sort((a, b) => order(a) - order(b)).map(info => {
      // floating windows can go past the screen
      const left = Math.max(0, info.at[0] - monitor.x);
      const top = Math.max(0, info.at[1] - monitor.y);
      const right = Math.min(width, info.at[0] - monitor.x + info.size[0]);
      const bottom = Math.min(height, info.at[1] - monitor.y + info.size[1]);
      return Qt.rect(left, top, right - left, bottom - top);
    });
  }
  readonly property var hovered: windows.find(w => mouse.x >= w.x && mouse.x < w.x + w.width && mouse.y >= w.y && mouse.y < w.y + w.height) ?? null
  readonly property rect selection: dragging ? dragged : hovered ?? Qt.rect(0, 0, 0, 0)
  readonly property bool selected: selection.width > 0 && selection.height > 0

  signal taken(rect area)
  signal postponed
  signal canceled

  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  visible: ["waiting", "choosing", "taking"].includes(stage)

  // menus close when they lose the keyboard, so only take it after the picture
  WlrLayershell.keyboardFocus: choosing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  WlrLayershell.layer: WlrLayer.Overlay
  mask: Region {
    width: root.choosing ? root.width : 0
    height: root.choosing ? root.height : 0
  }

  onStageChanged: {
    if (stage === "choosing") {
      dragging = false;
      mouse = Qt.point(-1, -1);
      keys.forceActiveFocus();
    }
  }

  ScreencopyView {
    id: picture
    anchors.fill: parent
    captureSource: root.stage === "choosing" || root.stage === "taking" ? root.screen : null
  }

  Item {
    id: keys

    anchors.fill: parent
    visible: root.choosing
    Keys.onEscapePressed: root.canceled()
    Keys.onReturnPressed: root.taken(Qt.rect(0, 0, root.width, root.height))
    Keys.onEnterPressed: root.taken(Qt.rect(0, 0, root.width, root.height))

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      hoverEnabled: true
      cursorShape: Qt.CrossCursor
      onEntered: root.mouse = Qt.point(mouseX, mouseY) // it may not move at all
      onPressed: event => {
        if (event.button === Qt.RightButton) {
          root.canceled();
          return;
        }

        root.start = Qt.point(event.x, event.y);
        root.mouse = root.start;
      }
      onPositionChanged: event => {
        root.mouse = Qt.point(event.x, event.y);

        // less than that is still a click
        if (pressed && Math.hypot(event.x - root.start.x, event.y - root.start.y) > 5) {
          root.dragging = true;
        }
      }
      onReleased: {
        if (root.selected && root.stage === "choosing") {
          root.taken(root.selection);
        }

        root.dragging = false;
      }
    }

    // same trick as the frame in shell.qml, the hole is the selection
    Rectangle {
      x: root.selection.x - border.width
      y: root.selection.y - border.width
      width: root.selection.width + 2 * border.width
      height: root.selection.height + 2 * border.width
      color: "transparent"
      border.width: Math.max(root.width, root.height)
      border.color: Qt.alpha("black", 0.5)
    }

    Rectangle {
      visible: root.selected
      x: root.selection.x - border.width
      y: root.selection.y - border.width
      width: root.selection.width + 2 * border.width
      height: root.selection.height + 2 * border.width
      color: "transparent"
      border.width: 2
      border.color: Colors.primary
    }

    Rectangle {
      visible: root.selected
      x: Math.max(8, Math.min(root.width - width - 8, root.selection.x + (root.selection.width - width) / 2))
      // below it, or inside when there's no room
      y: Math.min(root.selection.y + root.selection.height + 8, root.height - height - 8)
      width: sizeText.width + 16
      height: 24
      radius: height / 2
      color: Colors.surface

      StyledText {
        id: sizeText
        anchors.centerIn: parent
        text: `${Math.round(root.selection.width * root.scale)} × ${Math.round(root.selection.height * root.scale)}`
      }
    }
  }

  Item {
    id: toolbar

    readonly property bool open: root.stage === "waiting" ? root.countdown > 0 : root.choosing && !root.dragging

    property real progress: open ? 1 : 0
    Behavior on progress {
      NumberAnimation {
        duration: 250
        easing.type: Easing.OutCubic
      }
    }

    anchors.horizontalCenter: parent.horizontalCenter
    y: parent.height - height * progress
    width: (root.stage === "waiting" ? countdownText.width : buttons.width) + 32
    height: 60
    visible: root.stage !== "taking"

    FrameCorner {
      anchors.right: parent.left
      y: Math.max(0, parent.height * toolbar.progress - height)
      radius: root.cornerRadius
    }

    FrameCorner {
      anchors.left: parent.right
      y: Math.max(0, parent.height * toolbar.progress - height)
      radius: root.cornerRadius
      mirrored: true
    }

    Rectangle {
      anchors.fill: parent
      topLeftRadius: root.cornerRadius
      topRightRadius: root.cornerRadius
      color: Colors.surface

      // or clicking between the buttons takes the window behind
      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: root.mouse = Qt.point(-1, -1)
      }
    }

    StyledText {
      id: countdownText
      anchors.centerIn: parent
      visible: root.stage === "waiting"
      text: Math.max(1, root.countdown)
      font.pixelSize: 24
      font.bold: true
      color: Colors.primary
    }

    Row {
      id: buttons

      anchors.centerIn: parent
      visible: root.stage !== "waiting"
      spacing: 8

      StyledText {
        anchors.verticalCenter: parent.verticalCenter
        rightPadding: 8
        text: "Drag an area or click a window"
      }

      TextButton {
        icon: "monitor"
        text: "Screen"
        onClicked: root.taken(Qt.rect(0, 0, root.width, root.height))
      }

      TextButton {
        icon: "timer"
        text: "3 s"
        onClicked: root.postponed()
      }

      TextButton {
        icon: "x-circle"
        text: "Cancel"
        onClicked: root.canceled()
      }
    }
  }
}
