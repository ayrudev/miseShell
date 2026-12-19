import Quickshell
import QtQuick
import qs.services
import qs.widgets

PanelWindow {
  id: root

  required property int cornerRadius

  property bool open: false
  property string path: "" // empty: it didn't work
  property bool saved: false

  property real progress: open && backingWindowVisible && picture.status !== Image.Loading ? 1 : 0
  Behavior on progress {
    NumberAnimation {
      duration: 250
      easing.type: Easing.OutCubic
    }
  }

  anchors {
    bottom: true
    left: true
  }
  exclusiveZone: 0 // reserve no space, but stay inside the frame
  implicitWidth: panel.width + cornerRadius
  implicitHeight: panel.height + cornerRadius
  color: "transparent"
  visible: open || progress > 0
  mask: Region {
    item: panel
  }

  signal edited

  function show(newPath) {
    path = newPath;
    saved = false;
    open = true;
  }

  function save() {
    Quickshell.execDetached(["sh", "-c", 'mkdir -p ~/Pictures/screenshots && cp "$1" ~/Pictures/screenshots/', "sh", path]);
    saved = true;
  }

  function remove() {
    Clipboard.removePicture(`${picture.size.width}x${picture.size.height}`);
    Quickshell.execDetached(["rm", "-f", path]);
    open = false;
  }

  Timer {
    interval: root.saved ? 1500 : 5000
    running: root.open && !hover.hovered
    onTriggered: root.open = false
  }

  // goes past the frame so there are no corners on that side
  Shadow {
    anchors {
      fill: panel
      leftMargin: -root.cornerRadius
      bottomMargin: -root.cornerRadius
    }
    radius: root.cornerRadius
    opacity: root.progress
  }

  FrameCorner {
    y: panel.y - height
    radius: root.cornerRadius
    mirrored: true
  }

  FrameCorner {
    anchors.left: panel.right
    y: Math.max(panel.y, root.height - height)
    radius: root.cornerRadius
    mirrored: true
  }

  Rectangle {
    id: panel

    y: root.height - height * root.progress
    width: 264
    height: column.height + 24
    topRightRadius: root.cornerRadius
    color: Colors.surface

    SharpEdges {
      atLeft: true
      atBottom: true
    }

    HoverHandler {
      id: hover
    }

    Column {
      id: column

      anchors {
        top: parent.top
        left: parent.left
        right: parent.right
        margins: 12
      }
      spacing: 12

      Image {
        id: picture

        property size size // in pixels
        readonly property bool small: size.width <= width && size.height <= 160

        width: parent.width
        height: small ? size.height : Math.min(160, width * size.height / size.width)
        visible: root.path !== ""
        source: root.path ? `file://${root.path}` : ""
        asynchronous: true
        fillMode: small ? Image.Pad : Image.PreserveAspectFit
        mipmap: true
        onStatusChanged: {
          if (status === Image.Ready) {
            size = sourceSize;
          }
        }
      }

      StyledText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: !root.path ? "Couldn't take the screenshot" : root.saved ? "Saved in Pictures/screenshots" : "Copied"
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.path !== "" && !root.saved
        spacing: 8

        TextButton {
          icon: "floppy-disk"
          text: "Save"
          onClicked: root.save()
        }

        TextButton {
          icon: "pencil-simple"
          text: "Edit"
          onClicked: {
            root.open = false;
            root.edited();
          }
        }

        TextButton {
          icon: "trash"
          text: "Delete"
          onClicked: root.remove()
        }
      }
    }
  }
}
