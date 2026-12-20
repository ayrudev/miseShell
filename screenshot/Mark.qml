import QtQuick
import QtQuick.Shapes
import qs.services
import qs.widgets

// one drawing on the picture. everything is in pixels of the picture
Item {
  id: root

  required property var mark // { tool, color, size, points, text }, or null
  required property Item picture

  readonly property string tool: mark?.tool ?? ""
  readonly property var from: mark?.points[0] ?? Qt.point(0, 0)
  readonly property var to: mark?.points[mark.points.length - 1] ?? Qt.point(0, 0)
  // whole pixels and inside the picture, or the pixelated part would be shifted
  readonly property rect box: {
    const left = Math.round(Math.max(0, Math.min(from.x, to.x)));
    const top = Math.round(Math.max(0, Math.min(from.y, to.y)));
    const right = Math.round(Math.min(picture.width, Math.max(from.x, to.x)));
    const bottom = Math.round(Math.min(picture.height, Math.max(from.y, to.y)));
    return Qt.rect(left, top, Math.max(0, right - left), Math.max(0, bottom - top));
  }

  readonly property int blockSize: 24

  // the triangle at the end of the arrow, shorter when the arrow is
  readonly property var head: {
    const length = Math.hypot(to.x - from.x, to.y - from.y);

    if (tool !== "arrow" || length === 0) {
      return null;
    }

    const size = Math.min(length, mark.size * 4 + 8);
    const x = (to.x - from.x) / length;
    const y = (to.y - from.y) / length;
    const base = Qt.point(to.x - x * size, to.y - y * size);
    const half = size * 0.45;
    return {
      base: base,
      left: Qt.point(base.x - y * half, base.y + x * half),
      right: Qt.point(base.x + y * half, base.y - x * half)
    };
  }

  readonly property string line: {
    if (tool === "arrow" && head) {
      return `M ${from.x} ${from.y} L ${head.base.x} ${head.base.y}`;
    }

    if (tool === "box") {
      return `M ${from.x} ${from.y} H ${to.x} V ${to.y} H ${from.x} Z`;
    }

    if (tool === "pen") {
      const points = mark.points;
      let path = `M ${from.x} ${from.y}`;

      // curves through the middle of every two points, so it isn't jagged
      for (let i = 1; i < points.length - 1; i++) {
        path += ` Q ${points[i].x} ${points[i].y} ${(points[i].x + points[i + 1].x) / 2} ${(points[i].y + points[i + 1].y) / 2}`;
      }

      return `${path} L ${to.x} ${to.y}`;
    }

    return "";
  }

  anchors.fill: parent

  Shape {
    anchors.fill: parent
    visible: root.line !== ""
    preferredRendererType: Shape.CurveRenderer // the default has jagged edges

    ShapePath {
      strokeColor: root.mark?.color ?? "transparent"
      strokeWidth: root.mark?.size ?? 1
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin

      PathSvg {
        path: root.line
      }
    }

    ShapePath {
      strokeColor: root.head ? root.mark.color : "transparent"
      strokeWidth: root.head ? root.mark.size / 2 : 0
      fillColor: root.head ? root.mark.color : "transparent"
      joinStyle: ShapePath.RoundJoin // rounds the corners of the triangle

      PathSvg {
        path: root.head ? `M ${root.to.x} ${root.to.y} L ${root.head.left.x} ${root.head.left.y} L ${root.head.right.x} ${root.head.right.y} Z` : ""
      }
    }
  }

  StyledText {
    visible: root.tool === "text"
    x: root.from.x
    y: root.from.y - height / 2
    text: root.mark?.text ?? ""
    textFormat: Text.PlainText
    color: root.mark?.color ?? "transparent"
    font.pixelSize: root.mark?.size ?? 1
    font.bold: true
  }

  Rectangle {
    visible: root.tool === "cover"
    x: root.box.x
    y: root.box.y
    width: root.box.width
    height: root.box.height
    color: root.mark?.color ?? "transparent"
  }

  // a tiny copy of that part, stretched without smoothing
  ShaderEffectSource {
    visible: root.tool === "pixelate" && width > 0 && height > 0
    x: root.box.x
    y: root.box.y
    width: root.box.width
    height: root.box.height
    sourceItem: visible ? root.picture : null
    sourceRect: root.box
    textureSize: Qt.size(Math.max(1, Math.round(width / root.blockSize)), Math.max(1, Math.round(height / root.blockSize)))
    smooth: false
  }

  // darker around the part you're cropping. the hole is the box, like in the picker
  Rectangle {
    visible: root.tool === "crop"
    x: root.box.x - border.width
    y: root.box.y - border.width
    width: root.box.width + 2 * border.width
    height: root.box.height + 2 * border.width
    color: "transparent"
    border.width: Math.max(root.width, root.height)
    border.color: Qt.alpha("black", 0.5)
  }
}
