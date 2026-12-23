import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import Qt.labs.folderlistmodel
import qs.services
import qs.widgets

BarPanel {
  id: root

  property string mode: "dark" // the folder it shows
  property bool loaded: false // don't load any pictures before the first time

  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  panelWidth: 1000
  atTop: true
  onOpenChanged: {
    if (open) {
      loaded = true;
      Wallpaper.refresh();
      carousel.forceActiveFocus();
    }
  }

  function goToCurrent() {
    carousel.currentIndex = Math.max(0, files.indexOf(`file://${Wallpaper.folder}/${Wallpaper.current}`));
    carousel.positionViewAtIndex(carousel.currentIndex, PathView.Center); // without the animation
  }

  IpcHandler {
    target: "wallpapers"

    function toggle(): void {
      root.open = !root.open;
    }
  }

  Connections {
    target: Wallpaper

    function onRefreshed() {
      root.mode = Wallpaper.current.split("/")[0];
      root.goToCurrent();
    }
  }

  Item {
    width: parent.width
    height: 32

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      text: Wallpaper.failed ? "Couldn't set it" : "Wallpapers"
      color: Wallpaper.failed ? Colors.error : Colors.surfaceText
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

    width: parent.width
    height: pictureHeight
    clip: true
    pathItemCount: 5
    cacheItemCount: 4 // the next ones on both sides
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    snapMode: PathView.SnapToItem
    highlightMoveDuration: 250
    Keys.onLeftPressed: decrementCurrentIndex()
    Keys.onRightPressed: incrementCurrentIndex()
    Keys.onReturnPressed: Wallpaper.set(`${root.mode}/${files.get(currentIndex, "fileName")}`)
    Keys.onEnterPressed: Wallpaper.set(`${root.mode}/${files.get(currentIndex, "fileName")}`)
    Keys.onEscapePressed: root.open = false
    Keys.onTabPressed: root.mode = root.mode === "dark" ? "light" : "dark"

    model: FolderListModel {
      id: files

      folder: `file://${Wallpaper.folder}/${root.mode}`
      nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
      showDirs: false
      onStatusChanged: {
        if (status === FolderListModel.Ready) {
          root.goToCurrent();
        }
      }
    }

    // small, big in the middle, small again. the smaller ones are closer together, or there
    // are gaps between them. it starts and ends outside of the panel
    path: Path {
      startX: carousel.width / 2 - 550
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
        x: carousel.width / 2 - 395
        y: carousel.height / 2
      }

      PathPercent {
        value: 0.1
      }

      PathAttribute {
        name: "size"
        value: 0.48
      }

      PathAttribute {
        name: "brightness"
        value: 0.28
      }

      PathLine {
        x: carousel.width / 2 - 230
        y: carousel.height / 2
      }

      PathPercent {
        value: 0.3
      }

      PathAttribute {
        name: "size"
        value: 0.74
      }

      PathAttribute {
        name: "brightness"
        value: 0.64
      }

      PathLine {
        x: carousel.width / 2
        y: carousel.height / 2
      }

      PathPercent {
        value: 0.5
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
        x: carousel.width / 2 + 230
        y: carousel.height / 2
      }

      PathPercent {
        value: 0.7
      }

      PathAttribute {
        name: "size"
        value: 0.74
      }

      PathAttribute {
        name: "brightness"
        value: 0.64
      }

      PathLine {
        x: carousel.width / 2 + 395
        y: carousel.height / 2
      }

      PathPercent {
        value: 0.9
      }

      PathAttribute {
        name: "size"
        value: 0.48
      }

      PathAttribute {
        name: "brightness"
        value: 0.28
      }

      PathLine {
        x: carousel.width / 2 + 550
        y: carousel.height / 2
      }

      PathPercent {
        value: 1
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
      readonly property bool selected: Wallpaper.current === `${root.mode}/${fileName}`

      width: carousel.pictureWidth
      height: carousel.pictureHeight
      scale: PathView.size ?? 1
      z: scale

      ClippingRectangle {
        anchors.fill: parent
        radius: 12
        color: Qt.tint(Colors.surface, Qt.alpha(Colors.surfaceText, 0.1)) // while it loads

        Image {
          readonly property url small: `file://${Wallpaper.thumbnails}/${root.mode}/${encodeURIComponent(cell.fileName)}.jpg`
          property int missing: -1 // the run after which it still wasn't there

          anchors.fill: parent
          source: !root.loaded ? "" : missing === Wallpaper.thumbnailRuns ? cell.fileUrl : small
          onStatusChanged: {
            if (status === Image.Error) {
              missing = Wallpaper.thumbnailRuns;
            }
          }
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
          Wallpaper.set(`${root.mode}/${cell.fileName}`);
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
      text: `No pictures in ${Wallpaper.folder}/${root.mode}`
      color: Qt.alpha(Colors.surfaceText, 0.6)
      font.pixelSize: 12
    }
  }
}
