import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

PanelWindow {
  id: root

  required property int cornerRadius

  required property bool open
  property string path: ""

  property string tool: "arrow"
  property color markColor: Colors.primary
  property int markSize: 4
  readonly property var tools: [
    {
      tool: "arrow",
      icon: "arrow-up-right",
      name: "Arrow",
      key: "A"
    },
    {
      tool: "box",
      icon: "rectangle-outline",
      name: "Box",
      key: "B"
    },
    {
      tool: "pen",
      icon: "pencil-simple",
      name: "Pen",
      key: "P"
    },
    {
      tool: "text",
      icon: "text-t",
      name: "Text",
      key: "T"
    },
    {
      tool: "pixelate",
      icon: "checkerboard",
      name: "Pixelate",
      key: "X"
    },
    {
      tool: "cover",
      icon: "rectangle",
      name: "Solid box",
      key: "S"
    },
    {
      tool: "crop",
      icon: "crop",
      name: "Crop",
      key: "C"
    }
  ]

  property var marks: []
  property var current: null // the one being drawn

  readonly property real scale: devicePixelRatio // the screen's one is rounded up
  readonly property size pictureSize: Qt.size(image.implicitWidth, image.implicitHeight)
  // the last one counts, so undo brings the old one back
  readonly property rect crop: marks.filter(mark => mark.tool === "crop").pop()?.area ?? Qt.rect(0, 0, pictureSize.width, pictureSize.height)
  // small ones are shown up to twice as big
  readonly property real zoom: Math.min(2 / scale, (width - 80) / crop.width, (height - toolbar.height - 80) / crop.height)

  signal done(var result, string size)
  signal canceled

  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  visible: open
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  WlrLayershell.layer: WlrLayer.Overlay

  function selectTool(newTool) {
    input.accept();
    tool = newTool;
  }

  // text is being typed when the input has the keyboard, so this doesn't get those
  function press(key) {
    const pressed = tools.find(tool => tool.key === key.toUpperCase());

    if (pressed) {
      selectTool(pressed.tool);
    }
  }

  function edit(newPath) {
    path = newPath;
    marks = [];
    current = null;
    input.stop();
  }

  function addMark(mark) {
    marks = [...marks, mark];
  }

  // whole pixels, and not outside what's left of the picture
  function addCrop(from, to) {
    const left = Math.round(Math.max(crop.x, Math.min(from.x, to.x)));
    const top = Math.round(Math.max(crop.y, Math.min(from.y, to.y)));
    const right = Math.round(Math.min(crop.x + crop.width, Math.max(from.x, to.x)));
    const bottom = Math.round(Math.min(crop.y + crop.height, Math.max(from.y, to.y)));

    // smaller is probably a mistake
    if (right - left >= 10 && bottom - top >= 10) {
      addMark({
        tool: "crop",
        points: [from, to],
        area: Qt.rect(left, top, right - left, bottom - top)
      });
    }
  }

  function undo() {
    if (input.visible) {
      input.stop();
      return;
    }

    marks = marks.slice(0, -1);
  }

  function finish() {
    input.accept();
    // it multiplies the size by the scale of the screen
    paper.grabToImage(result => root.done(result, `${pictureSize.width}x${pictureSize.height}`), Qt.size(crop.width / scale, crop.height / scale));
  }

  Rectangle {
    id: keys

    anchors.fill: parent
    color: Qt.alpha("black", 0.7)
    Keys.onEscapePressed: root.canceled()
    Keys.onReturnPressed: root.finish()
    Keys.onEnterPressed: root.finish()
    Keys.onPressed: event => {
      if (event.matches(StandardKey.Undo)) {
        root.undo();
      } else {
        root.press(event.text);
      }
    }
  }

  // as big as the pixels that are left, then scaled to fit the screen
  Item {
    id: paper

    x: (parent.width - width * scale) / 2
    y: (parent.height - toolbar.height - height * scale) / 2
    width: root.crop.width
    height: root.crop.height
    transformOrigin: Item.TopLeft
    scale: root.zoom
    clip: true

    Item {
      x: -root.crop.x
      y: -root.crop.y
      width: root.pictureSize.width
      height: root.pictureSize.height

      Image {
        id: image
        source: root.path ? `file://${root.path}` : ""
        mipmap: true
      }

      Repeater {
        // ScriptModel keeps the ones that didn't change
        model: ScriptModel {
          values: root.marks
        }

        Mark {
          required property var modelData
          mark: modelData
          visible: modelData.tool !== "crop"
          picture: image
        }
      }

      Mark {
        mark: root.current
        picture: image
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: root.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
        onPressed: event => {
          input.accept();

          if (root.tool === "text") {
            input.start(event.x, event.y);
            return;
          }

          root.current = {
            tool: root.tool,
            color: root.markColor,
            size: root.markSize * root.scale,
            points: [Qt.point(event.x, event.y)]
          };
        }
        onPositionChanged: event => {
          if (!root.current) {
            return;
          }

          const point = Qt.point(event.x, event.y);
          const points = root.current.points;
          // the others only need the first and the last
          root.current = Object.assign({}, root.current, {
            points: root.current.tool === "pen" ? [...points, point] : [points[0], point]
          });
        }
        onReleased: {
          const mark = root.current;

          if (!mark) {
            return;
          }

          if (mark.tool === "crop") {
            root.addCrop(mark.points[0], mark.points[mark.points.length - 1]);
          } else if (mark.points.length > 1 || mark.tool === "pen") {
            // a dot is fine for the pen
            root.addMark(mark);
          }

          root.current = null;
        }
        onCanceled: root.current = null
      }

      TextInput {
        id: input

        function start(startX, startY) {
          x = startX;
          middle = startY;
          visible = true;
          forceActiveFocus();
        }

        function stop() {
          visible = false;
          text = "";
          keys.forceActiveFocus();
        }

        function accept() {
          if (visible && text.trim() !== "") {
            root.addMark({
              tool: "text",
              color: root.markColor,
              size: font.pixelSize,
              points: [Qt.point(x, middle)],
              text: text
            });
          }

          stop();
        }

        property real middle

        visible: false
        y: middle - height / 2
        color: root.markColor
        font.family: "Fira Code"
        font.pixelSize: (root.markSize * 4 + 8) * root.scale
        font.bold: true
        cursorDelegate: Rectangle {
          width: 2 * root.scale
          color: root.markColor
          visible: input.cursorVisible
        }
        onAccepted: accept()
        Keys.onEscapePressed: stop()
      }
    }
  }

  Item {
    id: toolbar

    property real progress: root.open && root.backingWindowVisible ? 1 : 0
    Behavior on progress {
      NumberAnimation {
        duration: 250
        easing.type: Easing.OutCubic
      }
    }

    anchors.horizontalCenter: parent.horizontalCenter
    y: parent.height - height * progress
    width: buttons.width + 32
    height: 60

    FrameCorner {
      anchors.right: parent.left
      y: Math.max(0, parent.height * toolbar.progress - height)
      radius: root.cornerRadius
    }

    FrameCorner {
      anchors.left: parent.right
      y: Math.max(0, parent.height * toolbar.progress - height)
      radius: root.cornerRadius
      mirrored: true
    }

    Rectangle {
      anchors.fill: parent
      topLeftRadius: root.cornerRadius
      topRightRadius: root.cornerRadius
      color: Colors.surface
    }

    Row {
      id: buttons

      anchors.centerIn: parent
      spacing: 20

      Row {
        spacing: 6

        Repeater {
          model: root.tools

          IconButton {
            required property var modelData
            width: 36
            icon: modelData.icon
            tooltip: `${modelData.name} (${modelData.key})`
            selected: root.tool === modelData.tool
            onClicked: root.selectTool(modelData.tool)
          }
        }
      }

      Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Repeater {
          model: [Colors.primary, "#ff453a", "#ffd60a", "#ffffff", "#000000"]

          Rectangle {
            id: swatch

            required property color modelData

            width: 24
            height: 24
            radius: 12
            color: modelData
            border.width: 1
            border.color: Qt.alpha(Colors.surfaceText, 0.3)

            // ring around the selected one
            Rectangle {
              anchors {
                fill: parent
                margins: -3
              }
              visible: root.markColor === swatch.modelData
              radius: width / 2
              color: "transparent"
              border.width: 2
              border.color: Colors.surfaceText
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: root.markColor = swatch.modelData
            }
          }
        }
      }

      Row {
        spacing: 6

        Repeater {
          model: [2, 4, 8]

          Rectangle {
            id: sizeButton

            required property int modelData
            readonly property bool selected: root.markSize === modelData

            width: 32
            height: 32
            radius: 5
            color: selected ? Colors.primary : Qt.alpha(Colors.surfaceText, sizeArea.containsMouse ? 0.2 : 0.1)

            Rectangle {
              anchors.centerIn: parent
              width: sizeButton.modelData + 4
              height: width
              radius: width / 2
              color: sizeButton.selected ? Colors.surface : Colors.surfaceText
            }

            MouseArea {
              id: sizeArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.markSize = sizeButton.modelData
            }
          }
        }
      }

      Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        IconButton {
          width: 36
          icon: "arrow-counter-clockwise"
          tooltip: "Undo"
          enabled: root.marks.length > 0 || input.visible
          onClicked: root.undo()
        }

        TextButton {
          anchors.verticalCenter: parent.verticalCenter
          height: 32 // like the icons
          text: "Cancel"
          onClicked: root.canceled()
        }

        TextButton {
          anchors.verticalCenter: parent.verticalCenter
          height: 32
          icon: "check"
          text: "Done"
          selected: true
          onClicked: root.finish()
        }
      }
    }
  }
}
