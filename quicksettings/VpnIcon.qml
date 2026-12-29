import QtQuick
import QtQuick.Shapes
import qs.services
import qs.widgets

// an empty shield, and the check gets drawn once it's connected
Item {
  id: root

  property int size: 18
  property color color
  property color checkColor: Colors.primary // the button's color, like a hole
  property bool active: false
  property bool busy: false

  property real check: active ? 1 : 0 // how much of it is drawn
  property real wave: 0 // goes from 0 to 1 again and again while busy

  implicitWidth: size
  implicitHeight: size

  Behavior on check {
    NumberAnimation {
      duration: root.active ? 350 : 200
      easing.type: Easing.InOutQuad
    }
  }

  onActiveChanged: {
    on.stop();
    off.stop();
    (active ? on : off).start();
  }

  component Scale: NumberAnimation {
    target: shield
    property: "scale"
    easing.type: Easing.OutBack
  }

  // braces itself, then pops
  SequentialAnimation {
    id: on

    Scale {
      to: 0.8
      duration: 120
      easing.type: Easing.OutQuad
    }
    Scale {
      to: 1.25
      duration: 200
      easing.type: Easing.OutQuad
    }
    Scale {
      to: 1
      duration: 400
    }
  }

  SequentialAnimation {
    id: off

    Scale {
      to: 0.75
      duration: 200
      easing.type: Easing.InQuad
    }
    Scale {
      to: 1
      duration: 400
    }
  }

  NumberAnimation on wave {
    running: root.busy && root.visible
    alwaysRunToEnd: true // or it jumps back
    loops: Animation.Infinite
    from: 0
    to: 1
    duration: 1100
  }

  // a shield that grows out of the other one while it's connecting
  Icon {
    anchors.fill: parent
    size: root.size
    name: "shield"
    color: root.color
    visible: root.wave > 0 && root.wave < 1
    scale: 1 + 0.8 * root.wave
    opacity: 0.5 * (1 - root.wave)
  }

  Item {
    id: shield

    anchors.fill: parent

    Icon {
      anchors.fill: parent
      size: root.size
      name: "shield"
      color: root.color
    }

    // the same lines as in phosphor's icon, those are 256 wide
    Shape {
      anchors.fill: parent
      visible: root.check > 0
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeWidth: root.size / 14
        strokeColor: root.checkColor
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        scale: Qt.size(root.size / 256, root.size / 256)
        startX: 88
        startY: 136
        trim.end: root.check

        PathLine {
          x: 112
          y: 160
        }

        PathLine {
          x: 168
          y: 104
        }
      }
    }
  }
}
