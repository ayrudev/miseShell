import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import qs.services
import qs.widgets

PanelWindow {
  id: root

  required property int cornerRadius

  property bool open: false
  property string path: "" // empty: it didn't work
  property string pickedColor: "" // when it's a color and not a picture
  property bool saved: false
  property string message: ""

  readonly property bool overFullscreen: WindowFocus.fullscreen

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
  // reserve no space, but stay inside the frame. fullscreen windows cover the frame, so
  // there it comes out of the edge of the screen
  exclusiveZone: overFullscreen ? -1 : 0
  WlrLayershell.layer: overFullscreen ? WlrLayer.Overlay : WlrLayer.Top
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
    pickedColor = "";
    saved = false;
    message = path ? "Copied" : "Couldn't take the screenshot";
    open = true;
  }

  function showColor(newColor) {
    path = "";
    pickedColor = newColor;
    saved = false;
    message = newColor ? `Copied ${newColor}` : "Couldn't get the color";
    open = true;
  }

  function save() {
    saver.exec(["sh", "-c", 'mkdir -p ~/Pictures/screenshots && cp "$1" ~/Pictures/screenshots/', "sh", path]);
  }

  function remove() {
    Clipboard.removePicture(`${picture.size.width}x${picture.size.height}`, path);
    open = false;
  }

  Process {
    id: saver
    onExited: exitCode => {
      root.saved = exitCode === 0;
      root.message = root.saved ? "Saved in Pictures/screenshots" : "Couldn't save it";
    }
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
    // there's no frame corner behind it over fullscreen, so it can't just disappear
    radius: root.overFullscreen ? Math.min(root.cornerRadius, root.height - panel.y) : root.cornerRadius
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

      ClippingRectangle {
        // small ones keep their size
        readonly property real zoom: Math.min(1, parent.width / picture.size.width, 160 / picture.size.height)

        anchors.horizontalCenter: parent.horizontalCenter
        width: picture.size.width * zoom
        height: picture.size.height * zoom
        visible: root.path !== ""
        radius: Math.min(8, height / 4)
        color: "transparent"

        Image {
          id: picture

          property size size: Qt.size(1, 1) // in pixels

          anchors.fill: parent
          source: root.path ? `file://${root.path}` : ""
          asynchronous: true
          mipmap: true
          onStatusChanged: {
            if (status === Image.Ready) {
              size = sourceSize;
            }
          }
        }
      }

      Rectangle {
        visible: root.pickedColor !== ""
        width: parent.width
        height: 60
        radius: 8
        color: root.pickedColor || "transparent"
        border.width: 1
        border.color: Qt.alpha(Colors.surfaceText, 0.2)
      }

      StyledText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.message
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
