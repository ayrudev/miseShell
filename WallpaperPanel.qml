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

  panelWidth: 1000
  atTop: true
  onOpenChanged: {
    if (open) {
      loaded = true;
      error = "";
      currentQuery.running = true;
      carousel.forceActiveFocus();
    }
  }

  function goToCurrent() {
    carousel.currentIndex = Math.max(0, files.indexOf(`file://${folder}/${current}`));
    carousel.positionViewAtIndex(carousel.currentIndex, PathView.Center); // without the animation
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

  PathView {
    id: carousel

    readonly property int pictureWidth: 320
    readonly property int pictureHeight: 180
    readonly property int step: 230 // less than a picture, so they overlap

    width: parent.width
    height: pictureHeight
    clip: true
    pathItemCount: 5
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    snapMode: PathView.SnapToItem
    highlightMoveDuration: 250
    Keys.onLeftPressed: decrementCurrentIndex()
    Keys.onRightPressed: incrementCurrentIndex()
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

    // small, big in the middle, small again. the line is longer than the panel
    path: Path {
      startX: (carousel.width - carousel.pathItemCount * carousel.step) / 2
      startY: carousel.height / 2

      PathAttribute {
        name: "size"
        value: 0.35
      }

      PathAttribute {
        name: "brightness"
        value: 0.1
      }

      PathLine {
        x: carousel.width / 2
        y: carousel.height / 2
      }

      PathAttribute {
        name: "size"
        value: 1
      }

      PathAttribute {
        name: "brightness"
        value: 1
      }

      PathLine {
        x: (carousel.width + carousel.pathItemCount * carousel.step) / 2
        y: carousel.height / 2
      }

      PathAttribute {
        name: "size"
        value: 0.35
      }

      PathAttribute {
        name: "brightness"
        value: 0.1
      }
    }

    delegate: Item {
      id: cell

      required property int index
      required property string fileName
      required property url fileUrl
      readonly property bool selected: root.current === `${root.mode}/${fileName}`

      width: carousel.pictureWidth
      height: carousel.pictureHeight
      scale: PathView.size ?? 1
      z: scale

      ClippingRectangle {
        anchors.fill: parent
        radius: 12
        color: Qt.tint(Colors.surface, Qt.alpha(Colors.surfaceText, 0.1)) // while it loads

        Image {
          anchors.fill: parent
          source: root.loaded ? cell.fileUrl : ""
          sourceSize.width: width * Screen.devicePixelRatio
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
        }

        // not opacity, you'd see the ones behind
        Rectangle {
          anchors.fill: parent
          color: Colors.surface
          opacity: 1 - (cell.PathView.brightness ?? 1)
        }
      }

      Rectangle {
        anchors.fill: parent
        visible: cell.selected
        radius: 12
        color: "transparent"
        border.width: 4
        border.color: Colors.primary
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          carousel.currentIndex = cell.index;
          root.apply(cell.fileName);
        }
      }
    }

    MouseArea {
      id: scrollArea

      readonly property int swipeDistance: 80 // for one picture, in pixels. Higher is slower
      property real total: 0 // 1 is a whole picture

      anchors.fill: parent
      z: 2
      acceptedButtons: Qt.NoButton
      onWheel: wheel => {
        // only touchpads have pixelDelta, a wheel notch is 120
        const touchpad = wheel.pixelDelta.x !== 0 || wheel.pixelDelta.y !== 0;
        const delta = touchpad ? wheel.pixelDelta : wheel.angleDelta;
        const longest = Math.abs(delta.x) > Math.abs(delta.y) ? delta.x : delta.y;
        total += longest / (touchpad ? swipeDistance : 120);
        pauseTimer.restart();

        if (total >= 1) {
          total = 0;
          carousel.decrementCurrentIndex();
        } else if (total <= -1) {
          total = 0;
          carousel.incrementCurrentIndex();
        }
      }

      Timer {
        id: pauseTimer
        interval: 200
        onTriggered: scrollArea.total = 0
      }
    }

    StyledText {
      anchors.centerIn: parent
      visible: carousel.count === 0
      text: `No pictures in ${root.folder}/${root.mode}`
      color: Qt.alpha(Colors.surfaceText, 0.6)
      font.pixelSize: 12
    }
  }
}
