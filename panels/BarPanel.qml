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

  required property var bar // its windows
  required property int cornerRadius
  required property int panelWidth
  // default is bottom middle
  property int fromLeft: -1 // distance from the left border
  property bool atRight: false
  property bool atTop: false

  property bool open: false
  property bool modal: false // clicking somewhere else doesn't close it
  property bool asks: false // for something urgent, the others close

  // children go in the column
  default property alias contents: column.data
  property alias overlay: overlayItem.data // on top of the whole panel, without margins

  // these come in one after the other when it opens
  property var steps: []
  readonly property alias rows: column.children

  // a button in the bar that turns into the panel, only together with fromLeft
  property Item growsFrom: null
  property int barHeight: 0 // the window covers the bar then

  // panels go a bit too far and come back. the longer the way, the less overshoot it
  // takes for the same 10px
  readonly property int bounceRoom: 12

  // these have to go on top of fullscreen windows, or they open behind them and still take
  // the keyboard
  readonly property bool overFullscreen: WindowFocus.fullscreen
  onOverFullscreenChanged: dropWindow()

  // not while another panel is open, hyprland would give the keyboard back to the app
  function dropWindow() {
    if (overFullscreen && !open && progress === 0 && !Places.panel) {
      visible = false;
    }
  }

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
      dropWindow();
    }
  }

  property real progress: (open && !waiting && backingWindowVisible) || leaving ? 1 : 0
  Behavior on progress {
    id: slide

    enabled: !root.instant

    SequentialAnimation {
      // time to draw it on top of the button first, or it jumps at the start
      PauseAnimation {
        duration: root.growsFrom && slide.targetValue === 1 && root.progress === 0 ? 50 : 0
      }

      NumberAnimation {
        readonly property bool opening: slide.targetValue === 1

        duration: root.growsFrom ? (opening ? 420 : 320) : opening ? 350 : 250
        // out of a button it has to start slowly, you see all of it from the first frame.
        // and no bounce, it looks like it jumps back
        easing.type: root.growsFrom ? Easing.BezierSpline : opening ? Easing.OutBack : Easing.OutCubic
        easing.overshoot: root.overshoot(column.implicitHeight + 32)
        // only for the player, setting a curve also resets the overshoot
        easing.bezierCurve: root.growsFrom ? [0.4, 0, 0.2, 1, 1, 1] : []
      }
    }
  }

  anchors {
    top: atTop
    bottom: !atTop
    left: fromLeft >= 0
    right: atRight
  }
  margins.left: Math.max(0, fromLeft - cornerRadius)
  margins.bottom: overFullscreen ? 0 : -barHeight
  // reserve no space, but stay inside the frame. fullscreen windows cover the frame, so
  // there it comes out of the edge of the screen
  exclusiveZone: overFullscreen ? -1 : 0
  WlrLayershell.layer: overFullscreen ? WlrLayer.Overlay : WlrLayer.Top
  // Exclusive closes the panel right away, and so does changing this while it's open
  WlrLayershell.keyboardFocus: open && !modal ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  // the ones with a search field move it there
  onOpenChanged: {
    if (open && !modal && Places.asking) {
      open = false;
      return;
    }

    if (open) {
      visible = true;
    }

    if (!modal) {
      if (open) {
        Places.panel = root;
      } else if (Places.panel === root) {
        Places.panel = null;
      }
    }

    if (asks) {
      if (open) {
        Places.asker = root;
      } else if (Places.asker === root) {
        Places.asker = null;
      }
    }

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

  Connections {
    target: Places

    function onAskerChanged() {
      if (Places.asker && !root.modal) {
        root.open = false;
      }
    }

    function onPanelChanged() {
      root.dropWindow();
    }
  }

  Instantiator {
    id: stepIns
    model: [...root.steps]
    delegate: StepIn {}
  }

  // room for the corners, the bounce, and for the old shape until it closes
  implicitWidth: Math.max(panelWidth, oldShape.width) + (cornerRadius + (place ? bounceRoom : 0)) * (atRight ? 1 : 2)
  implicitHeight: Math.max(column.implicitHeight + 32, oldShape.height) + cornerRadius + bounceRoom + barHeight
  color: "transparent"

  // keep the window around, creating it every time made the animation stutter. but not over
  // fullscreen, hyprland doesn't move hidden windows to the top, and one on top slows games
  // down. it comes back the next time it opens, all of them at once would freeze
  visible: true
  mask: Region {
    item: panel.visible ? panel : null
  }

  HyprlandFocusGrab {
    windows: barTimer.done ? [root, ...root.bar] : [root]
    active: root.open && !root.modal && !Places.asking // it would take the keyboard for a moment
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

  Item {
    anchors {
      fill: parent
      bottomMargin: root.barHeight
    }
    clip: root.barHeight > 0 // not over the bar
    visible: panel.visible

    // goes past the frame so there are no corners on that side
    Shadow {
      x: panel.x
      y: panel.y - (root.atTop ? root.cornerRadius : 0)
      width: panel.width + (root.atRight ? root.cornerRadius : 0)
      height: panel.height + panel.gap + root.cornerRadius
      radius: panel.corner
      // none while it's hidden, or while the old panel still has the same one
      opacity: root.previous ? 0 : Math.min(1, panel.shown / size)
    }

    FrameCorner {
      visible: root.atRight && panel.shown > 0
      anchors.right: parent.right
      y: root.atTop ? panel.y + panel.height : panel.y - height
      // there's no frame corner behind it over fullscreen, so it can't just disappear
      radius: root.overFullscreen ? Math.min(root.cornerRadius, panel.shown) : root.cornerRadius
      rotation: root.atTop ? -90 : 0 // -90: fill the top right corner instead
    }

    FrameCorner {
      x: panel.x - width
      y: root.atTop ? 0 : parent.height - height
      radius: panel.corner
      rotation: root.atTop ? -90 : 0
    }

    FrameCorner {
      visible: !root.atRight
      x: panel.x + panel.width
      y: root.atTop ? 0 : parent.height - height
      radius: panel.corner
      mirrored: !root.atTop
      rotation: root.atTop ? 180 : 0 // 180: fill the top left corner instead
    }
  }

  Rectangle {
    id: panel

    readonly property real edge: root.height - root.barHeight // where the bar starts

    // the window is a bit late when the content grows, and it would stick out while closed
    readonly property real hiddenHeight: Math.max(height, column.implicitHeight + 32)

    // without an old shape it follows the window
    readonly property bool taken: root.oldShape.height > 0
    readonly property real fullHeight: edge - root.cornerRadius - root.bounceRoom
    readonly property real fullX: root.atRight ? root.width - width : (root.width - width) / 2

    // how much of it is past the frame. at the start there's no room for the round corners
    // on both ends, so they start small, or the shadow has a dent
    readonly property real shown: Math.max(0, root.atTop ? y + height : edge - y)
    readonly property real corner: Math.min(root.cornerRadius, shown / 2)
    readonly property real gap: Math.max(0, root.atTop ? y : edge - y - height) // while it bounces

    readonly property Item button: root.growsFrom
    readonly property real buttonX: button ? (root.width - root.panelWidth) / 2 + button.x - root.fromLeft : 0
    readonly property real buttonBottom: button ? edge + (root.barHeight + button.height) / 2 : 0

    visible: !button || root.open || root.progress > 0
    x: button ? root.mix(buttonX, (root.width - root.panelWidth) / 2, root.progress) : fullX
    y: {
      if (button) {
        // leaves the bar quickly, so it doesn't cover what's next to the button. at the
        // very start it stays, that's when the button hides behind it
        return root.mix(buttonBottom, edge, Math.max(0, Math.min(1, 3 * root.progress - 0.24))) - height;
      }

      return root.atTop ? hiddenHeight * (root.progress - 1) : edge - height * root.progress;
    }
    width: button ? root.mix(button.width, root.panelWidth, root.progress) : taken ? root.mix(root.oldShape.width, root.panelWidth, root.morph) : root.panelWidth
    height: button ? root.mix(button.height, fullHeight, root.progress) : taken ? root.mix(root.oldShape.height, column.implicitHeight + 32, root.morph) : fullHeight
    topLeftRadius: root.atTop ? 0 : corner
    topRightRadius: root.atTop || root.atRight ? 0 : corner
    bottomLeftRadius: root.atTop ? corner : 0
    bottomRightRadius: root.atTop && !root.atRight ? corner : 0
    color: Colors.surface

    SharpEdges {
      atTop: root.atTop
      atBottom: !root.atTop
      atRight: root.atRight
    }

    // fills the gap to the frame
    Rectangle {
      y: root.atTop ? -height : parent.height
      width: parent.width
      height: panel.gap
      color: Colors.surface
    }

    // gets the keys that nothing inside wants, also after a field disappears
    FocusScope {
      anchors {
        fill: parent
        margins: 16
      }
      clip: root.morph !== 1 || (panel.button !== null && root.progress !== 1)
      opacity: panel.button ? Math.max(0, 2 * root.progress - 1) : root.fade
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

    Item {
      id: overlayItem
      anchors.fill: parent
    }
  }
}
