import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import Qt.labs.folderlistmodel
import qs.services
import qs.widgets

BarPanel {
  id: root

  property bool loaded: false // don't load any pictures before the first time

  panelWidth: 1000
  atTop: true
  onOpenChanged: {
    if (open) {
      // it starts with another folder if this one is missing, and doesn't notice a new one
      if (!loaded || files.count === 0) {
        files.folder = "";
        files.folder = `file://${Wallpaper.folder}`;
      }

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
      root.goToCurrent();
    }
  }

  Item {
    z: 1 // the tooltip goes over the pictures
    width: parent.width
    height: 32

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      text: Wallpaper.failed ? "Couldn't set it" : "Wallpapers"
      color: Wallpaper.failed ? Colors.error : Colors.surfaceText
    }

    IconButton {
      id: darkButton

      anchors.right: parent.right
      width: 40
      customIcon: DarkModeIcon {
        color: darkButton.selected ? Colors.surface : Colors.surfaceText
        dark: Wallpaper.dark
      }
      selected: Wallpaper.dark
      tooltip: "Dark mode"
      tooltipBelow: true
      onClicked: Wallpaper.setDark(!Wallpaper.dark)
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
    Keys.onReturnPressed: Wallpaper.set(files.get(currentIndex, "fileName"))
    Keys.onEnterPressed: Wallpaper.set(files.get(currentIndex, "fileName"))
    Keys.onTabPressed: Wallpaper.setDark(!Wallpaper.dark)

    model: FolderListModel {
      id: files

      folder: `file://${Wallpaper.folder}`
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
      readonly property bool selected: Wallpaper.current === fileName

      width: carousel.pictureWidth
      height: carousel.pictureHeight
      scale: PathView.size ?? 1
      z: scale

      ClippingRectangle {
        anchors.fill: parent
        radius: 8
        color: Qt.tint(Colors.surface, Qt.alpha(Colors.surfaceText, 0.1)) // while it loads

        Image {
          // the # does nothing, but with the same url it would show the old one from memory
          readonly property int version: Wallpaper.versions[cell.fileName] ?? 0
          readonly property url small: `file://${Wallpaper.thumbnails}/${encodeURIComponent(cell.fileName)}.jpg#${version}`
          property int missing: -1 // the version that wasn't there

          anchors.fill: parent
          source: !root.loaded ? "" : missing === version ? cell.fileUrl : small
          onStatusChanged: {
            if (status === Image.Error) {
              missing = version;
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
        radius: 8
        color: "transparent"
        border.width: 4
        border.color: Colors.primary
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          carousel.currentIndex = cell.index;
          Wallpaper.set(cell.fileName);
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
      text: `No pictures in ${Wallpaper.folder}`
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }
  }
}
