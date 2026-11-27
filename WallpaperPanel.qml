import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import Qt.labs.folderlistmodel

BarPanel {
  id: root

  readonly property string folder: `${Quickshell.env("HOME")}/Pictures/wallpapers`

  property string mode: "dark"
  property string current: "" // like "dark/01.png"
  property bool loaded: false // don't load any pictures before the first time
  property string error: ""

  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  panelWidth: 4 * grid.cellWidth + 32 - 8
  atTop: true
  onOpenChanged: {
    if (open) {
      loaded = true;
      error = "";
      currentQuery.running = true;
      grid.forceActiveFocus();
    }
  }

  function goToCurrent() {
    grid.currentIndex = Math.max(0, files.indexOf(`file://${folder}/${current}`));
  }

  function apply(name) {
    current = `${mode}/${name}`;
    error = "";

    if (!matugen.running) {
      matugen.running = true;
    }
  }

  IpcHandler {
    target: "wallpapers"

    function toggle(): void {
      root.open = !root.open;
    }
  }

  // takes a moment, so remember what was picked meanwhile
  Process {
    id: matugen

    property string applied: ""

    command: ["matugen", "image", "--mode", root.current.split("/")[0], "--prefer", "saturation", `${root.folder}/${root.current}`]
    onStarted: applied = root.current
    onExited: exitCode => {
      if (applied !== root.current) {
        running = true;
      } else if (exitCode !== 0) {
        root.error = "Couldn't set it";
        currentQuery.running = true; // mark the old one again
      }
    }
  }

  Process {
    id: currentQuery

    command: ["awww", "query"]
    stdout: StdioCollector {
      onStreamFinished: {
        // just folder/name, the path can be a symlink
        const match = text.match(/image: .*\/((dark|light)\/[^\/\n]+)/);

        if (match && !matugen.running) {
          root.current = match[1];
          root.mode = match[2];
          root.goToCurrent();
        }
      }
    }
  }

  Item {
    width: parent.width
    height: 32

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      text: root.error || "Wallpapers"
      color: root.error ? Colors.error : Colors.surfaceText
    }

    Row {
      anchors.right: parent.right
      spacing: 6

      IconButton {
        width: 40
        icon: "moon"
        selected: root.mode === "dark"
        onClicked: root.mode = "dark"
      }

      IconButton {
        width: 40
        icon: "sun"
        selected: root.mode === "light"
        onClicked: root.mode = "light"
      }
    }
  }

  GridView {
    id: grid

    width: parent.width + 8 // each cell has a gap of 8 on the right
    height: 3 * cellHeight - 8
    cellWidth: 168
    cellHeight: 98
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    keyNavigationEnabled: true
    Keys.onReturnPressed: root.apply(files.get(currentIndex, "fileName"))
    Keys.onEnterPressed: root.apply(files.get(currentIndex, "fileName"))
    Keys.onEscapePressed: root.open = false
    Keys.onTabPressed: root.mode = root.mode === "dark" ? "light" : "dark"

    model: FolderListModel {
      id: files

      folder: `file://${root.folder}/${root.mode}`
      nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
      showDirs: false
      onStatusChanged: {
        if (status === FolderListModel.Ready) {
          root.goToCurrent();
        }
      }
    }

    delegate: Item {
      id: cell

      required property int index
      required property string fileName
      required property url fileUrl
      readonly property bool selected: root.current === `${root.mode}/${fileName}`

      width: 160
      height: 90

      ClippingRectangle {
        anchors.fill: parent
        radius: 8
        color: Qt.alpha(Colors.surfaceText, 0.1) // while it loads

        Image {
          anchors.fill: parent
          source: root.loaded ? cell.fileUrl : ""
          sourceSize.width: width * Screen.devicePixelRatio
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
        }
      }

      // on top or the picture covers it
      Rectangle {
        anchors.fill: parent
        radius: 8
        color: "transparent"
        border.width: cell.selected ? 3 : cell.GridView.isCurrentItem || mouseArea.containsMouse ? 2 : 0
        border.color: cell.selected ? Colors.primary : Colors.surfaceText
      }

      MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          grid.currentIndex = cell.index;
          root.apply(cell.fileName);
        }
      }
    }

    StyledText {
      anchors.centerIn: parent
      visible: grid.count === 0
      text: `No pictures in ${root.folder}/${root.mode}`
      color: Qt.alpha(Colors.surfaceText, 0.6)
      font.pixelSize: 12
    }
  }
}
