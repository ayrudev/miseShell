import Quickshell.Widgets
import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  required property var lock
  property real shrink: 0 // 0: the wallpaper is where it always is
  property bool interactive: false // false: only the wallpaper
  // no room for the drawers on small screens
  readonly property int sideWidth: width >= 1400 ? 340 : 40

  function between(from, to) {
    return from + (to - from) * shrink;
  }

  Rectangle {
    anchors.fill: parent
    color: Colors.surface
  }

  ClippingRectangle {
    id: frame

    anchors {
      fill: parent
      topMargin: root.between(root.lock.frameThickness, 40)
      leftMargin: root.between(root.lock.frameThickness, root.sideWidth)
      rightMargin: root.between(root.lock.frameThickness, root.sideWidth)
      bottomMargin: root.between(root.lock.barHeight, 110)
    }
    radius: root.lock.cornerRadius
    color: "transparent"

    // starts exactly over the real wallpaper
    Image {
      readonly property real smallest: Math.max((root.width - 2 * root.sideWidth) / root.width, (root.height - 150) / root.height)

      width: root.width
      height: root.height
      x: root.between(-root.lock.frameThickness, (frame.width - width) / 2)
      y: root.between(-root.lock.frameThickness, (frame.height - height) / 2)
      scale: root.between(1, smallest)
      source: Wallpaper.current ? `file://${Wallpaper.folder}/${Wallpaper.current}` : ""
      sourceSize.height: height * Screen.devicePixelRatio
      fillMode: Image.PreserveAspectCrop
    }

    Rectangle {
      anchors.fill: parent
      color: Qt.alpha(Colors.surface, 0.3)
      opacity: root.shrink
    }
  }

  Loader {
    anchors.fill: parent
    active: root.interactive
    focus: true
    sourceComponent: LockDrawers {
      focus: true
      lock: root.lock
      progress: root.shrink
      hasSides: root.sideWidth > 40
    }
  }
}
