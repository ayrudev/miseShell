import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.services

Scope {
  id: root

  required property int cornerRadius

  // idle -> (waiting) -> choosing -> taking -> idle, and sometimes editing after that
  property string stage: "idle"
  property int countdown: 0
  property ShellScreen screen: null

  // in memory, only the last one stays
  readonly property string folder: `${Quickshell.env("XDG_RUNTIME_DIR")}/miseshell-screenshots`

  function start() {
    screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];

    if (preview.visible) {
      // don't get the last preview in the picture
      preview.open = false;
      countdown = 0;
      stage = "waiting";
      hideTimer.start();
    } else {
      choose();
    }
  }

  function startLater() {
    countdown = 3;
    stage = "waiting";
    countdownTimer.start();
  }

  function choose() {
    Hyprland.refreshMonitors();
    Hyprland.refreshToplevels();
    stage = "choosing";
  }

  function cancel() {
    // too late once grim is running, and don't lose the drawings
    if (stage === "taking" || stage === "editing") {
      return;
    }

    countdownTimer.stop();
    hideTimer.stop();
    stage = "idle";
  }

  function newPath() {
    return `${folder}/${Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")}.png`;
  }

  // area is in logical pixels, from the corner of the screen
  function take(area) {
    stage = "taking";
    grim.path = newPath();
    grim.area = `${screen.x + area.x},${screen.y + area.y} ${area.width}x${area.height}`;
    grimTimer.start();
  }

  // when the monitor is unplugged, its windows are gone but the stage would stay
  Connections {
    target: Quickshell

    function onScreensChanged() {
      if (root.stage === "idle" || Quickshell.screens.length === 0 || Quickshell.screens.includes(root.screen)) {
        return;
      }

      if (root.stage === "editing") {
        // open it again on another one, the drawings are still there
        root.stage = "idle";
        root.screen = Quickshell.screens[0];
        reopenTimer.start();
      } else {
        root.stage = "idle";
        countdownTimer.stop();
        hideTimer.stop();
        grimTimer.stop();
      }
    }
  }

  Timer {
    id: reopenTimer
    interval: 100
    onTriggered: root.stage = "editing"
  }

  IpcHandler {
    target: "screenshot"

    function toggle(): void {
      if (root.stage === "idle") {
        root.start();
      } else {
        root.cancel();
      }
    }
  }

  Timer {
    id: countdownTimer
    interval: 1000
    repeat: true
    onTriggered: {
      root.countdown--;

      if (root.countdown === 0) {
        stop();
        hideTimer.start();
      }
    }
  }

  // for the countdown or the old preview to slide away
  Timer {
    id: hideTimer
    interval: 350
    onTriggered: root.choose()
  }

  // grim takes the frozen picture, so everything on top of it has to be gone first
  Timer {
    id: grimTimer
    interval: 60
    onTriggered: grim.running = true
  }

  Process {
    id: grim

    property string path
    property string area

    // level 1 is a bit bigger but a lot faster
    command: ["sh", "-c", 'mkdir -p "$1" && rm -f "$1"/*.png && exec grim -l 1 -g "$2" "$3"', "sh", root.folder, area, path]
    onExited: exitCode => {
      root.stage = "idle";

      if (exitCode === 0) {
        Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", path]);
      }

      preview.show(exitCode === 0 ? path : "");
    }
  }

  ScreenshotPicker {
    screen: root.screen
    stage: root.stage
    countdown: root.countdown
    cornerRadius: root.cornerRadius
    onTaken: area => root.take(area)
    onPostponed: root.startLater()
    onCanceled: root.cancel()
  }

  ScreenshotPreview {
    id: preview
    screen: root.screen
    cornerRadius: root.cornerRadius
    onEdited: {
      root.stage = "editing";
      editor.edit(path);
    }
  }

  ScreenshotEditor {
    id: editor
    screen: root.screen
    open: root.stage === "editing"
    cornerRadius: root.cornerRadius
    onCanceled: root.stage = "idle"
    onDone: (result, size) => {
      root.stage = "idle";
      saveTimer.result = result;
      saveTimer.size = size;
      saveTimer.start();
    }
  }

  // saving a big one takes half a second, so let the editor close first
  Timer {
    id: saveTimer

    property var result: null
    property string size

    interval: 50
    onTriggered: {
      const path = root.newPath();
      const saved = result.saveToFile(path);
      result = null; // or it stays in memory

      if (saved) {
        Clipboard.replacePicture(size, editor.path, path);
      }

      preview.show(saved ? path : "");
    }
  }
}
