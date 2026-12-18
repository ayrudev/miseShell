import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Shapes
import qs.services

// like the player on android, but the wave follows the sound: low notes on the left.
// only sends moved(), whoever uses it changes the value
Item {
  id: root

  required property bool playing
  property real value: 0

  readonly property real playedWidth: width * Math.max(0, Math.min(1, value))
  property var levels: [] // from 0 to 100, one for each bar in cava.conf
  property bool installed: true
  property real phase: 0
  property real strength: playing && !mouseArea.pressed ? 1 : 0 // 0 is a flat line

  signal moved(real newValue)

  function move(newValue) {
    moved(Math.max(0, Math.min(1, newValue)));
  }

  function levelAt(x) {
    if (levels.length < 2) {
      return 0.4; // without cava it's just a wave
    }

    // at the start of a song there's no room for all of them
    const position = x / Math.max(playedWidth, 120) * (levels.length - 1);
    const index = Math.min(Math.floor(position), levels.length - 2);
    const rest = position - index;
    return Math.min(1, (levels[index] * (1 - rest) + levels[index + 1] * rest) / 100);
  }

  function wave() {
    const middle = height / 2;
    const points = [];
    // the line has round ends, they stick out by 2
    const start = 2;
    const end = playedWidth;

    if (end <= start) {
      return [];
    }

    for (let x = start; x < end; x += 2) {
      const ends = Math.min(1, (x - start) / 12, (end - x) / 12); // flat at both ends
      const size = strength * ends * (1.5 + (middle - 4) * levelAt(x));
      points.push(Qt.point(x, middle + size * Math.sin(x / 24 * 2 * Math.PI - phase)));
    }

    points.push(Qt.point(end, middle));
    return points;
  }

  implicitHeight: 28

  Behavior on strength {
    NumberAnimation {
      duration: 400
      easing.type: Easing.OutCubic
    }
  }

  FrameAnimation {
    running: root.strength > 0
    onTriggered: root.phase = (root.phase + frameTime * 5) % (2 * Math.PI)
  }

  // setpriv stops it with the shell
  Process {
    command: ["setpriv", "--pdeathsig", "TERM", "cava", "-p", Quickshell.shellPath("widgets/cava.conf")]
    running: root.playing && root.installed
    stdout: SplitParser {
      onRead: line => root.levels = line.trim().split(" ").map(Number)
    }
    onExited: exitCode => {
      if (exitCode === 127) {
        root.installed = false;
      }
    }
  }

  // what's left of the song
  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    x: root.playedWidth
    width: root.width - x
    height: 4
    radius: 2
    color: Qt.alpha(Colors.surfaceText, 0.2)
  }

  Shape {
    anchors.fill: parent
    layer.enabled: true
    layer.samples: 4 // smooth edges. CurveRenderer has them too, but leaves small dark dots

    ShapePath {
      strokeColor: Colors.primary
      strokeWidth: 4
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin

      PathPolyline {
        path: root.wave()
      }
    }
  }

  Rectangle {
    x: root.playedWidth - width / 2
    anchors.verticalCenter: parent.verticalCenter
    width: 5
    height: mouseArea.containsMouse || mouseArea.pressed ? 24 : 18
    radius: width / 2
    color: Colors.primary

    Behavior on height {
      NumberAnimation {
        duration: 120
        easing.type: Easing.OutCubic
      }
    }
  }

  MouseArea {
    id: mouseArea

    anchors.fill: parent
    hoverEnabled: true // otherwise it only notices the mouse while pressed
    cursorShape: Qt.PointingHandCursor
    onPressed: mouse => root.move(mouse.x / width)
    onPositionChanged: mouse => {
      // also runs without a click because of hoverEnabled
      if (pressed) {
        root.move(mouse.x / width);
      }
    }
    onWheel: wheel => root.move(root.value + wheel.angleDelta.y / 120 * 0.05)
  }
}
