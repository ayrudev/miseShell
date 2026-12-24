import QtQuick
import qs.services

Rectangle {
  id: root

  required property string text
  required property bool hovered
  property bool below: false
  property int maxWidth: 360 // longer texts get more lines

  property bool waited: false
  readonly property bool shown: hovered && waited && text !== ""

  readonly property int screenMargin: 20 // the frame, plus a small gap

  // centered unless it would touch the frame. reading "shown" is there to update the
  // position
  x: {
    const centered = (parent.width - width) / 2;
    const itemX = shown || visible ? parent.mapToItem(null, 0, 0).x : 0; // null: in the window
    return Math.max(screenMargin - itemX, Math.min(centered, Window.width - screenMargin - width - itemX));
  }
  anchors {
    bottom: below ? undefined : parent.top
    bottomMargin: 14
    top: below ? parent.bottom : undefined
    topMargin: 8
  }
  width: label.width + 20
  height: label.height + 13
  radius: 8
  color: Colors.surface
  opacity: shown ? 1 : 0
  visible: opacity > 0

  Behavior on opacity {
    NumberAnimation {
      duration: 150
    }
  }

  onHoveredChanged: waited = false

  Timer {
    interval: 300
    running: root.hovered
    onTriggered: root.waited = true
  }

  Shadow {
    anchors.fill: parent
    z: -1
    radius: root.radius
    strength: 0.2
  }

  // pointer, a rotated square
  Rectangle {
    // in the middle of the parent, but not past the round corners
    x: Math.max(root.radius, Math.min(root.width - root.radius - width, root.parent.width / 2 - root.x - width / 2))
    y: root.below ? 1 - height / 2 : parent.height - height / 2 - 1
    width: 10
    height: 10
    radius: 2
    rotation: 45
    color: root.color
  }

  StyledText {
    id: label

    anchors.centerIn: parent
    width: Math.min(implicitWidth, root.maxWidth)
    wrapMode: Text.Wrap
    maximumLineCount: 4
    elide: Text.ElideRight
    text: root.text
    textFormat: Text.PlainText // network and device names can contain anything
  }
}
