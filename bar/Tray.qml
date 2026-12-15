import Quickshell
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

  function click(item) {
    if (item.onlyMenu) {
      openMenu(item);
    } else {
      item.activate();
    }
  }

  function openMenu(item) {
    if (item.hasMenu) {
      menus = [item.menu];
    }
  }

  onOpenChanged: {
    if (!open) {
      menus = [];
    }
  }
  onItemsChanged: menus = [] // the menu's app may be gone

  Timer {
    id: closeTimer
    interval: 300
  }

  Item {
    id: hoverArea

    anchors {
      top: parent.top
      topMargin: -root.frameThickness
      horizontalCenter: parent.horizontalCenter
    }
    width: root.shown ? Math.max(panel.width, 80) : 0
    height: root.shown ? root.frameThickness + Math.max(panel.height, 10) : 0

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
  }

  FrameCorner {
    anchors {
      right: panel.left
      top: parent.top
    }
    radius: panel.radius
    rotation: -90 // fill the top right corner
  }

  FrameCorner {
    anchors {
      left: panel.right
      top: parent.top
    }
    radius: panel.radius
    rotation: 180 // fill the top left corner
  }

  Rectangle {
    id: panel

    readonly property Item page: root.menus.length > 0 ? menuPages : icons

    anchors {
      top: parent.top
      horizontalCenter: parent.horizontalCenter
    }
    width: root.open ? page.width + 24 : 48
    height: root.open ? page.height + 16 : root.shown ? 6 : 0
    radius: Math.min(root.cornerRadius, height / 2)
    topLeftRadius: 0
    topRightRadius: 0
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
        bottom: parent.bottom // slides out together with the panel
        bottomMargin: 8
        horizontalCenter: parent.horizontalCenter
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

          IconImage {
            anchors.centerIn: parent
            implicitSize: 20
            source: app.modelData.icon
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
        bottom: parent.bottom
        bottomMargin: 8
        horizontalCenter: parent.horizontalCenter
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

          // first, or a double right click clicks something in the app
          MenuEntry {
            text: "Back"
            icon: "caret-left"
            onClicked: root.menus = root.menus.slice(0, -1)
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
                color: Qt.alpha(Colors.surfaceText, 0.2)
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
                    entry.modelData.triggered();
                    root.menus = [];
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
