import QtQuick
import QtQuick.Shapes
import qs.services

// play is cut in two halves, and they turn into the bars of pause. looks the same as
// the phosphor icons, with the thick outline making the round corners
Shape {
  id: root

  required property bool playing
  property color color: Colors.surfaceText
  property real pause: playing ? 1 : 0

  Behavior on pause {
    NumberAnimation {
      duration: 250
      easing.type: Easing.OutCubic
    }
  }

  // the phosphor icons are 256 wide
  function point(playX, playY, pauseX, pauseY) {
    const size = width / 256;
    return Qt.point((playX + (pauseX - playX) * pause) * size, (playY + (pauseY - playY) * pause) * size);
  }

  preferredRendererType: Shape.CurveRenderer
  layer.enabled: !enabled // or you see where the halves overlap, it's see-through then

  component Half: ShapePath {
    required property list<point> points

    strokeWidth: root.width / 8
    strokeColor: root.color
    fillColor: root.color
    joinStyle: ShapePath.RoundJoin

    PathPolyline {
      path: points
    }
  }

  Half {
    points: [root.point(80, 40, 56, 48), root.point(140, 76.7, 96, 48), root.point(140, 179.3, 96, 208), root.point(80, 216, 56, 208), root.point(80, 40, 56, 48)]
  }

  Half {
    points: [root.point(140, 76.7, 160, 48), root.point(224, 128, 200, 48), root.point(224, 128, 200, 208), root.point(140, 179.3, 160, 208), root.point(140, 76.7, 160, 48)]
  }
}
