import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import qs.services
import qs.widgets

// right click opens the menu in the same place
Item {
  id: root

  required property int cornerRadius
  required property int frameThickness
  property bool quiet: false

  readonly property var items: SystemTray.items.values
  readonly property bool shown: items.length > 0 && !quiet
  readonly property bool open: shown && (hover.hovered || closeTimer.running)
  readonly property alias hoverArea: hoverArea // the part that takes the mouse

  // menu, submenu, ... empty = show the apps
  property var menus: []

  property string lightIcons: "" // papirus-light's folder, not every distro has it in /usr/share

  Process {
    running: true
    command: ["sh", "-c", `
      IFS=:
      for folder in "\${XDG_DATA_HOME:-$HOME/.local/share}" \${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
        panel="$folder/icons/Papirus-Light/22x22/panel"
        [ -d "$panel" ] && echo "$panel" && exit
      done`]
    stdout: StdioCollector {
      onStreamFinished: root.lightIcons = text.trim()
    }
  }

  function click(item) {
    if (item.onlyMenu) {
      openMenu(item);
    } else {
      // electron's ids are like "vesktop_status_icon_1"
      WindowFocus.follow([item.id.replace(/_status_icon_\d+$/, ""), item.title]);
      item.activate();
    }
  }

  function openMenu(item) {
    if (item.hasMenu) {
      menus = [item.menu];
    }
  }

  // biggest size since it opened, so the mouse isn't outside when a smaller menu opens
  property real reachedWidth: 0
  property real reachedHeight: 0

  onOpenChanged: {
    if (!open) {
      menus = [];
      reachedWidth = 0;
      reachedHeight = 0;
    }
  }
  onItemsChanged: menus = [] // the menu's app may be gone

  Timer {
    id: closeTimer
    interval: 500
  }

  Item {
    id: hoverArea

    readonly property int extra: 16 // around the tab, so it's easier to hit

    anchors {
      right: parent.right
      rightMargin: -root.frameThickness
      bottom: parent.bottom
    }
    width: root.shown ? root.frameThickness + Math.max(panel.width, root.reachedWidth) + extra : 0
    height: root.shown ? Math.max(panel.height, root.reachedHeight + (root.open ? extra : 0), extra) : 0

    HoverHandler {
      id: hover
      onHoveredChanged: {
        if (hovered) {
          closeTimer.stop();
        } else {
          closeTimer.restart();
        }
      }
    }

    // has to be in here, mouse areas block the hover of things behind them

    // or it falls on the bar too
    Item {
      anchors {
        fill: panel
        topMargin: -shadow.size
        leftMargin: -shadow.size
      }
      clip: true

      Shadow {
        id: shadow

        x: size
        y: size
        width: panel.width + root.cornerRadius
        height: panel.height + root.cornerRadius
        radius: panel.radius
        opacity: Math.min(1, panel.height / size)
      }
    }

    FrameCorner {
      anchors {
        right: panel.left
        bottom: parent.bottom
      }
      radius: panel.radius
    }

    FrameCorner {
      anchors {
        right: panel.right
        bottom: panel.top
      }
      radius: panel.radius
    }

    Rectangle {
      id: panel

      readonly property Item page: root.menus.length > 0 ? menuPages : icons

      onWidthChanged: {
        if (root.open) {
          root.reachedWidth = Math.max(root.reachedWidth, width);
        }
      }
      onHeightChanged: {
        if (root.open) {
          root.reachedHeight = Math.max(root.reachedHeight, height);
        }
      }

      anchors {
        right: parent.right
        rightMargin: root.frameThickness
        bottom: parent.bottom
      }
      width: root.open ? page.width + 24 : 48
      height: root.open ? page.height + 16 : root.shown ? 6 : 0
      radius: Math.min(root.cornerRadius, height / 2)
      topRightRadius: 0
      bottomLeftRadius: 0
      bottomRightRadius: 0
      color: Colors.surface
      clip: true

      Behavior on width {
        NumberAnimation {
          duration: 200
          easing.type: Easing.OutCubic
        }
      }

      Behavior on height {
        NumberAnimation {
          duration: 200
          easing.type: Easing.OutCubic
        }
      }

      SharpEdges {
        atBottom: true
        atRight: true
      }

      Rectangle {
        anchors.centerIn: parent
        width: 24
        height: 2
        radius: 1
        color: Colors.surfaceText
        opacity: root.open ? 0 : 0.5

        Behavior on opacity {
          NumberAnimation {
            duration: 100
          }
        }
      }

      Row {
        id: icons

        anchors {
          right: parent.right // stays in place while the panel grows
          rightMargin: 12
          bottom: parent.bottom
          bottomMargin: 8
        }
        spacing: 4
        visible: panel.page === this
        opacity: root.open ? 1 : 0

        Behavior on opacity {
          NumberAnimation {
            duration: 150
          }
        }

        Repeater {
          model: SystemTray.items

          Item {
            id: app

            required property SystemTrayItem modelData

            width: 30
            height: 30

            Rectangle {
              anchors.fill: parent
              radius: 5
              color: Qt.alpha(Colors.surfaceText, mouseArea.containsMouse ? 0.12 : 0)
            }

            // papirus-dark icons are white, so try papirus-light first in light mode
            IconImage {
              // "image://icon/name?path=..."
              readonly property string name: app.modelData.icon.match(/^image:\/\/icon\/([^?]+)/)?.[1] ?? ""
              readonly property string lightIcon: Colors.dark || name === "" || root.lightIcons === "" ? "" : `file://${root.lightIcons}/${name}.svg`
              property string missing: "" // the one that turned out not to exist

              anchors.centerIn: parent
              implicitSize: 20
              source: lightIcon !== "" && lightIcon !== missing ? lightIcon : app.modelData.icon
              onStatusChanged: {
                if (status === Image.Error && source == lightIcon) {
                  missing = lightIcon;
                }
              }
            }

            MouseArea {
              id: mouseArea

              anchors.fill: parent
              hoverEnabled: true
              acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
              cursorShape: Qt.PointingHandCursor
              onClicked: mouse => {
                if (mouse.button === Qt.LeftButton) {
                  root.click(app.modelData);
                } else if (mouse.button === Qt.RightButton) {
                  root.openMenu(app.modelData);
                } else {
                  app.modelData.secondaryActivate();
                }
              }
            }
          }
        }
      }

      Item {
        id: menuPages

        readonly property Item current: pages.count > 0 ? pages.itemAt(pages.count - 1) : null

        anchors {
          right: parent.right
          rightMargin: 12
          bottom: parent.bottom
          bottomMargin: 8
        }
        width: 200
        height: current?.height ?? 0
        visible: panel.page === this

        Repeater {
          id: pages

          // ScriptModel keeps the ones that didn't change
          model: ScriptModel {
            values: root.menus
          }

          Column {
            id: menuPage

            required property var modelData
            required property int index

            width: menuPages.width
            visible: menuPages.current === this

            QsMenuOpener {
              id: opener
              menu: menuPage.modelData
            }

            Repeater {
              model: opener.children

              Item {
                id: entry

                required property QsMenuEntry modelData

                width: menuPage.width
                height: modelData.isSeparator ? 9 : 28

                Rectangle {
                  visible: entry.modelData.isSeparator
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width
                  height: 1
                  color: Qt.alpha(Colors.surfaceText, 0.15)
                }

                MenuEntry {
                  visible: !entry.modelData.isSeparator
                  enabled: entry.modelData.enabled
                  text: entry.modelData.text
                  checked: entry.modelData.checkState === Qt.Checked
                  hasMore: entry.modelData.hasChildren
                  onClicked: {
                    if (entry.modelData.hasChildren) {
                      root.menus = [...root.menus, entry.modelData];
                    } else {
                      WindowFocus.follow([]); // it can be "Open"
                      entry.modelData.triggered();
                      root.menus = [];
                    }
                  }
                }
              }
            }

            // last, or a double right click hits "Quit"
            MenuEntry {
              text: "Back"
              icon: "caret-left"
              onClicked: root.menus = root.menus.slice(0, -1)
            }
          }
        }
      }
    }
  }
}
