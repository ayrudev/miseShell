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
  readonly property int topWidth: 40
  readonly property int bottomWidth: 110

  function between(from, to) {
    return from + (to - from) * shrink;
  }

  Rectangle {
    anchors.fill: parent
    color: Colors.surface
  }

  // starts exactly over the real wallpaper
  Image {
    width: root.width
    height: root.height
    y: root.between(0, (root.topWidth - root.bottomWidth) / 2)
    scale: root.between(1, Math.max((width - 2 * root.sideWidth) / width, (height - root.topWidth - root.bottomWidth) / height))
    source: Wallpaper.current ? `file://${Wallpaper.folder}/${Wallpaper.current}` : ""
    sourceSize.height: height * Screen.devicePixelRatio
    fillMode: Image.PreserveAspectCrop
  }

  Rectangle {
    anchors.fill: parent
    color: Qt.alpha(Colors.surface, 0.3)
    opacity: root.shrink
  }

  Item {
    id: opening

    anchors {
      fill: parent
      topMargin: root.between(root.lock.frameThickness, root.topWidth)
      leftMargin: root.between(root.lock.frameThickness, root.sideWidth)
      rightMargin: root.between(root.lock.frameThickness, root.sideWidth)
      bottomMargin: root.between(root.lock.barHeight, root.bottomWidth)
    }
  }

  Shadow {
    anchors.fill: opening
    inner: true
    radius: root.lock.cornerRadius
  }

  // hollow rectangle like in shell.qml, ClippingRectangle was too slow in 4k
  Rectangle {
    anchors {
      fill: opening
      margins: -border.width
    }
    color: "transparent"
    border.width: Math.max(root.sideWidth, root.bottomWidth) // enough to reach the edges of the screen
    border.color: Colors.surface
    radius: border.width + root.lock.cornerRadius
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
