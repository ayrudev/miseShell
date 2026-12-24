import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  readonly property int columns: 5
  readonly property int spacing: 12
  readonly property int cellWidth: Math.min(320, ((screen?.width ?? 1920) - 120) / columns - spacing)

  // 1 to 5 always, special ones last
  readonly property var used: {
    const numbers = new Set([1, 2, 3, 4, 5]);
    const names = [];

    for (const workspace of Hyprland.workspaces.values) {
      if (workspace.id > 0) {
        numbers.add(workspace.id);
      } else if (workspace.toplevels.values.length > 0) {
        names.push(workspace.name);
      }
    }

    return [...[...numbers].sort((a, b) => a - b).map(String), ...names.sort()];
  }
  // while dragging, also the next number and the special one, to drop on. they go last,
  // so nothing moves under the cursor
  readonly property var unused: {
    let next = 6;

    while (used.includes(String(next))) {
      next++;
    }

    return [String(next), "special:magic"].filter(key => !used.includes(key));
  }
  readonly property var keys: dragging ? [...used, ...unused] : used
  property bool dragging: false
  property string currentKey: "" // the one Enter goes to
  readonly property int current: Math.max(0, keys.indexOf(currentKey))

  panelWidth: columns * (cellWidth + spacing) - spacing + 32
  atTop: true
  onOpenChanged: {
    if (open) {
      refresh();
      currentKey = keyOf(Hyprland.focusedWorkspace);
      grid.forceActiveFocus();
    }
  }

  function keyOf(workspace) {
    return workspace?.id > 0 ? String(workspace.id) : workspace?.name ?? "";
  }

  // no event when windows move, so ask
  function refresh() {
    Hyprland.refreshWorkspaces();
    Hyprland.refreshToplevels();
  }

  function goToWindow(toplevel) {
    open = false;
    Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${toplevel.address}" })`);
  }

  function goTo(key) {
    if (Number(key) > 0) {
      open = false;
      Hyprland.dispatch(`hl.dsp.focus({ workspace = "${key}" })`);
      return;
    }

    // toggling it again would close it, so focus its window
    const window = Hyprland.workspaces.values.find(w => w.name === key)?.toplevels.values[0];

    if (window) {
      goToWindow(window);
    }
  }

  function moveWindow(toplevel, key) {
    Hyprland.dispatch(`hl.dsp.window.move({ window = "address:0x${toplevel.address}", workspace = "${key}", follow = false })`);
  }

  function move(step) {
    currentKey = keys[Math.max(0, Math.min(keys.length - 1, current + step))];
  }

  IpcHandler {
    target: "workspaces"

    function toggle(): void {
      root.open = !root.open;
    }
  }

  // wait a bit, the list still has windows that are just closing
  Timer {
    id: refreshTimer
    interval: 50
    onTriggered: root.refresh()
  }

  Connections {
    target: Hyprland
    enabled: root.open

    function onRawEvent(event) {
      if (["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen"].includes(event.name)) {
        refreshTimer.restart();
      }
    }
  }

  Item {
    width: grid.width
    height: grid.height

    Grid {
      id: grid

      columns: root.columns
      spacing: root.spacing
      Keys.onLeftPressed: root.move(-1)
      Keys.onRightPressed: root.move(1)
      Keys.onUpPressed: root.move(-root.columns)
      Keys.onDownPressed: root.move(root.columns)
      Keys.onReturnPressed: root.goTo(root.keys[root.current])
      Keys.onEnterPressed: root.goTo(root.keys[root.current])
      Keys.onPressed: event => {
        if (event.text >= "1" && event.text <= "9") {
          root.goTo(event.text);
        }
      }

      Repeater {
        // ScriptModel keeps the ones that didn't change
        model: ScriptModel {
          values: root.keys
        }

        Column {
          id: cell

          required property int index
          required property string modelData
          readonly property HyprlandWorkspace workspace: Hyprland.workspaces.values.find(w => root.keyOf(w) === modelData) ?? null
          readonly property HyprlandMonitor monitor: workspace?.monitor ?? Hyprland.focusedMonitor
          readonly property bool isNew: !root.used.includes(modelData)
          readonly property bool focused: workspace !== null && workspace === Hyprland.focusedWorkspace
          // window positions are logical pixels, monitor size isn't
          readonly property real screenWidth: (monitor?.width ?? 1920) / (monitor?.scale ?? 1)
          readonly property real screenHeight: (monitor?.height ?? 1080) / (monitor?.scale ?? 1)
          readonly property real ratio: root.cellWidth / screenWidth

          spacing: 6

          ClippingRectangle {
            width: root.cellWidth
            height: Math.round(cell.screenHeight * cell.ratio)
            radius: 8
            color: Qt.tint(Colors.surface, Qt.alpha(Colors.surfaceText, 0.08))

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onPositionChanged: root.currentKey = cell.modelData
              onClicked: root.goTo(cell.modelData)
            }

            Icon {
              anchors.centerIn: parent
              visible: cell.isNew
              name: "plus"
              size: 24
              opacity: 0.6
            }

            Item {
              id: windows

              anchors.fill: parent

              Repeater {
                model: cell.workspace?.toplevels ?? null

                Rectangle {
                  id: window

                  required property HyprlandToplevel modelData
                  readonly property var info: modelData.lastIpcObject // empty until refresh() is done
                  readonly property var app: DesktopEntries.heuristicLookup(info.class ?? "")

                  property bool dragged: false
                  property point dragPosition

                  onDraggedChanged: root.dragging = dragged
                  // it goes away when it changes workspace, or gets closed
                  Component.onDestruction: {
                    if (dragged) {
                      root.dragging = false;
                    }
                  }

                  parent: dragged ? dragLayer : windows
                  visible: info.at !== undefined
                  x: dragged ? dragPosition.x : ((info.at?.[0] ?? 0) - (cell.monitor?.x ?? 0)) * cell.ratio
                  y: dragged ? dragPosition.y : ((info.at?.[1] ?? 0) - (cell.monitor?.y ?? 0)) * cell.ratio
                  // last used floating window on top
                  z: info.fullscreen ? 2000 : info.floating ? 1000 - info.focusHistoryID : 0
                  width: (info.size?.[0] ?? 0) * cell.ratio
                  height: (info.size?.[1] ?? 0) * cell.ratio
                  radius: 4
                  color: Qt.tint(Colors.surface, Qt.alpha(Colors.surfaceText, 0.2)) // until there's a picture

                  // no live preview, too many windows
                  ScreencopyView {
                    id: picture

                    property bool startOver: false

                    anchors.fill: parent
                    captureSource: !startOver && (root.open || root.progress > 0) ? window.modelData.wayland : null
                  }

                  // new picture when the size changes, but give the app time to redraw
                  Timer {
                    id: retakeTimer

                    property int tries: 0

                    interval: 250
                    onTriggered: {
                      if (!root.open) {
                        return;
                      }

                      if (picture.hasContent) {
                        picture.captureFrame();
                      } else if (tries < 8) {
                        // fails while hyprland is still moving it, needs the source
                        // again. it doesn't say when it failed, so look again later
                        tries++;
                        picture.startOver = true;
                        picture.startOver = false;
                        restart();
                      }
                    }
                  }

                  onWidthChanged: retake()
                  onHeightChanged: retake()

                  function retake() {
                    retakeTimer.tries = 0;
                    retakeTimer.restart();
                  }

                  Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(44, parent.width * 0.7, parent.height * 0.7)
                    height: width
                    radius: 10
                    color: Qt.alpha(Colors.surface, 0.85)

                    AppIcon {
                      anchors.centerIn: parent
                      width: parent.width * 0.7
                      height: width
                      name: window.app?.name ?? window.info.class ?? ""
                      icon: window.app?.icon ?? ""
                    }
                  }

                  Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    border.width: windowArea.containsMouse ? 2 : 1
                    border.color: windowArea.containsMouse ? Colors.primary : Qt.alpha(Colors.surfaceText, 0.2)
                  }

                  MouseArea {
                    id: windowArea

                    property point start
                    property var target: null

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: window.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                    onPressed: mouse => start = Qt.point(mouse.x, mouse.y)
                    onPositionChanged: mouse => {
                      if (!pressed) {
                        root.currentKey = cell.modelData;
                        return;
                      }

                      // still a click
                      if (!window.dragged && Math.hypot(mouse.x - start.x, mouse.y - start.y) < 8) {
                        return;
                      }

                      const position = mapToItem(dragLayer, mouse.x, mouse.y);
                      window.dragPosition = Qt.point(position.x - start.x, position.y - start.y);
                      window.dragged = true;
                      target = grid.childAt(position.x, position.y);
                      root.currentKey = (target ?? cell).modelData;
                    }
                    onReleased: {
                      if (!window.dragged) {
                        root.goToWindow(window.modelData);
                      } else if (target && target !== cell) {
                        root.moveWindow(window.modelData, target.modelData);
                        returnTimer.start();
                      } else {
                        window.dragged = false;
                      }
                    }
                    onCanceled: window.dragged = false

                    // wait for hyprland to move it, or go back
                    Timer {
                      id: returnTimer
                      interval: 500
                      onTriggered: window.dragged = false
                    }
                  }
                }
              }
            }

            Rectangle {
              anchors.fill: parent
              z: 3000
              visible: root.current === cell.index
              radius: 8
              color: "transparent"
              border.width: 2
              border.color: Colors.primary
            }
          }

          StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: cell.modelData.replace("special:", "")
            color: cell.focused ? Colors.primary : Colors.surfaceText
            font.bold: cell.focused
          }
        }
      }
    }

    // or the workspace cuts it off
    Item {
      id: dragLayer
      anchors.fill: parent
    }
  }
}
