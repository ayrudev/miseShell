import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

Scope {
  id: root

  required property int cornerRadius

  // idle -> (waiting) -> choosing -> taking -> idle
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
    // too late once grim is running
    if (stage === "taking") {
      return;
    }

    countdownTimer.stop();
    hideTimer.stop();
    stage = "idle";
  }

  // area is in logical pixels, from the corner of the screen
  function take(area) {
    stage = "taking";
    const name = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss");
    grim.path = `${folder}/${name}.png`;
    grim.area = `${screen.x + area.x},${screen.y + area.y} ${area.width}x${area.height}`;
    grimTimer.start();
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
  }
}
