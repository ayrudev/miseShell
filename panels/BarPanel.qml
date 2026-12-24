import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQml
import QtQuick
import qs.services
import qs.widgets

// base for all the panels
PanelWindow {
  id: root

  required property var bar
  required property int cornerRadius
  required property int panelWidth
  // default is bottom middle
  property int fromLeft: -1 // distance from the left border
  property bool atRight: false
  property bool atTop: false

  property bool open: false
  property bool modal: false // clicking somewhere else doesn't close it

  // children go in the column
  default property alias contents: column.data

  // these come in one after the other when it opens
  property var steps: []
  readonly property alias rows: column.children

  // panels go a bit too far and come back. the longer the way, the less overshoot it
  // takes for the same 10px
  readonly property int bounceRoom: 12

  function overshoot(distance) {
    return Math.min(1.7, 16 / Math.sqrt(Math.max(1, distance)));
  }

  function mix(from, to, amount) {
    return from + (to - from) * amount;
  }

  // opening a panel where another one is open turns that one into it: the old content
  // fades out, the new panel shows up with the same shape and then changes to its own
  readonly property string place: modal || fromLeft >= 0 ? "" : `${atTop} ${atRight}`
  readonly property alias shape: panel
  property var previous: null // still visible, until this one covers it
  property bool waiting: false // for the old content to fade out
  property bool leaving: false // the next one is waiting
  property bool instant: false
  property size oldShape: Qt.size(0, 0) // empty if it didn't take over from another one
  property real morph: 1 // 0 is the old shape
  property real fade: 1

  function takeOver(panel) {
    instant = true;
    waiting = true;
    instant = false;
    oldShape = Qt.size(panel.shape.width, panel.shape.height);
    morph = 0;
    fade = 0;
    previous = panel;
    panel.leave();
    morphAnimation.restart();
  }

  function leave() {
    morphAnimation.stop();
    dropPrevious();
    leaving = true;
    open = false;
    leaveAnimation.restart();
  }

  // without an animation, because the next one looks the same now
  function vanish() {
    leaveAnimation.stop();
    instant = true;
    leaving = false;
    instant = false;
  }

  function dropPrevious() {
    previous?.vanish();
    previous = null;
  }

  NumberAnimation {
    id: leaveAnimation
    target: root
    property: "fade"
    to: 0
    duration: 80
  }

  SequentialAnimation {
    id: morphAnimation

    PauseAnimation {
      duration: 80
    }

    ScriptAction {
      script: {
        root.instant = true;
        root.waiting = false;
        root.instant = false;
      }
    }

    // both at once for a moment, or it flickers
    PauseAnimation {
      duration: 40
    }

    ScriptAction {
      script: root.dropPrevious()
    }

    ParallelAnimation {
      NumberAnimation {
        target: root
        property: "morph"
        to: 1
        duration: 350
        easing.type: Easing.OutBack
        easing.overshoot: root.overshoot(Math.max(Math.abs(root.panelWidth - root.oldShape.width), Math.abs(column.implicitHeight + 32 - root.oldShape.height)))
      }

      NumberAnimation {
        target: root
        property: "fade"
        to: 1
        duration: 200
      }
    }
  }

  onProgressChanged: {
    if (progress === 0 && !waiting) {
      morphAnimation.stop();
      oldShape = Qt.size(0, 0);
      morph = 1;
      fade = 1;
    }
  }

  property real progress: (open && !waiting) || leaving ? 1 : 0
  Behavior on progress {
    id: slide

    enabled: !root.instant

    NumberAnimation {
      duration: slide.targetValue === 1 ? 350 : 250
      easing.type: slide.targetValue === 1 ? Easing.OutBack : Easing.OutCubic
      easing.overshoot: root.overshoot(column.implicitHeight + 32)
    }
  }

  anchors {
    top: atTop
    bottom: !atTop
    left: fromLeft >= 0
    right: atRight
  }
  margins.left: Math.max(0, fromLeft - cornerRadius)
  exclusiveZone: 0 // reserve no space, but stay inside the frame
  // Exclusive closes the panel right away, and so does changing this while it's open
  WlrLayershell.keyboardFocus: open && !modal ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  // the ones with a search field move it there
  onOpenChanged: {
    if (open && !modal) {
      nothing.forceActiveFocus();
    }

    if (open && progress === 0) {
      [...steps].filter(item => item.visible && item.height > 0).forEach((item, step) => {
        for (let i = 0; i < stepIns.count; i++) {
          if (stepIns.objectAt(i).modelData === item) {
            stepIns.objectAt(i).start(step);
          }
        }
      });
    }

    if (open) {
      const last = Places.last[place];

      // opened again while it was on its way out
      if (leaving) {
        leaveAnimation.stop();
        leaving = false;
        fade = 1;
      }

      if (place && last && last !== root && last.progress > 0.5) {
        takeOver(last);
      }

      Places.last[place] = root;
    } else if (waiting) {
      morphAnimation.stop();
      waiting = false;
      dropPrevious();
    }
  }

  Instantiator {
    id: stepIns
    model: [...root.steps]
    delegate: StepIn {}
  }

  // room for the corners, the bounce, and for the old shape until it closes
  implicitWidth: Math.max(panelWidth, oldShape.width) + (cornerRadius + (place ? bounceRoom : 0)) * (atRight ? 1 : 2)
  implicitHeight: Math.max(column.implicitHeight + 32, oldShape.height) + cornerRadius + bounceRoom
  color: "transparent"

  // keep the window around, creating it every time made the animation stutter
  mask: Region {
    item: panel
  }

  HyprlandFocusGrab {
    windows: barTimer.done ? [root, root.bar] : [root]
    active: root.open && !root.modal
    onCleared: root.open = false
  }

  // hyprland gives the keyboard to any window in the grab, so only add the bar later
  Timer {
    id: barTimer

    property bool done: false

    interval: 100
    running: root.open
    onTriggered: done = true
    onRunningChanged: {
      if (running) {
        done = false;
      }
    }
  }

  // goes past the frame so there are no corners on that side
  Shadow {
    anchors {
      fill: panel
      topMargin: root.atTop ? -root.cornerRadius : 0
      bottomMargin: root.atTop ? 0 : -root.cornerRadius
      rightMargin: root.atRight ? -root.cornerRadius : 0
    }
    radius: root.cornerRadius
    opacity: Math.min(1, root.progress * panel.height / size) // none while it's hidden
  }

  FrameCorner {
    visible: root.atRight
    anchors.right: parent.right
    y: root.atTop ? panel.y + panel.height : panel.y - height
    radius: root.cornerRadius
    rotation: root.atTop ? -90 : 0 // -90: fill the top right corner instead
  }

  // these stay in place and only sink in at the end
  FrameCorner {
    anchors.right: panel.left
    y: root.atTop ? Math.min(0, panel.y + panel.height - height) : Math.max(panel.y, root.height - height)
    radius: root.cornerRadius
    rotation: root.atTop ? -90 : 0
  }

  FrameCorner {
    visible: !root.atRight
    anchors.left: panel.right
    y: root.atTop ? Math.min(0, panel.y + panel.height - height) : Math.max(panel.y, root.height - height)
    radius: root.cornerRadius
    mirrored: !root.atTop
    rotation: root.atTop ? 180 : 0 // 180: fill the top left corner instead
  }

  Rectangle {
    id: panel

    // the window is a bit late when the content grows, and it would stick out while closed
    readonly property real hiddenHeight: Math.max(height, column.implicitHeight + 32)

    // without an old shape it follows the window
    readonly property bool taken: root.oldShape.height > 0

    x: root.atRight ? root.width - width : (root.width - width) / 2
    y: root.atTop ? hiddenHeight * (root.progress - 1) : root.height - height * root.progress
    width: taken ? root.mix(root.oldShape.width, root.panelWidth, root.morph) : root.panelWidth
    height: taken ? root.mix(root.oldShape.height, column.implicitHeight + 32, root.morph) : root.height - root.cornerRadius - root.bounceRoom
    topLeftRadius: root.atTop ? 0 : root.cornerRadius
    topRightRadius: root.atTop || root.atRight ? 0 : root.cornerRadius
    bottomLeftRadius: root.atTop ? root.cornerRadius : 0
    bottomRightRadius: root.atTop && !root.atRight ? root.cornerRadius : 0
    color: Colors.surface

    SharpEdges {
      atTop: root.atTop
      atBottom: !root.atTop
      atRight: root.atRight
    }

    // fills the gap to the frame while it bounces
    Rectangle {
      y: root.atTop ? -height : parent.height
      width: parent.width
      height: Math.max(0, root.atTop ? panel.y : root.height - panel.y - panel.height)
      color: Colors.surface
    }

    // gets the keys that nothing inside wants, also after a field disappears
    FocusScope {
      anchors {
        fill: parent
        margins: 16
      }
      clip: root.morph !== 1
      opacity: root.fade
      Keys.onEscapePressed: {
        if (!root.modal) {
          root.open = false;
        }
      }

      Item {
        id: nothing
      }

      Column {
        id: column

        // its final width already, so the content doesn't move around
        x: root.atRight ? parent.width - width : (parent.width - width) / 2
        width: root.panelWidth - 32
        spacing: 8
      }
    }
  }
}
