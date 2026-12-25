import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.panels
import qs.services

Scope {
  id: root

  required property int cornerRadius

  // idle -> (waiting) -> choosing -> taking -> idle, and sometimes editing after that
  property string stage: "idle"
  property bool recording: false // choosing what to record, not a picture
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

  function record(area) {
    // the video chip can't make anything smaller than 128 pixels
    const smallest = Math.ceil(128 / picker.scale);
    const width = Math.max(smallest, area.width);
    const height = Math.max(smallest, area.height);
    const x = Math.max(0, Math.min(area.x, screen.width - width));
    const y = Math.max(0, Math.min(area.y, screen.height - height));
    recordTimer.area = `${width}x${height}+${screen.x + x}+${screen.y + y}`;
    recordTimer.start();
    stage = "idle";
  }

  // area is in logical pixels, from the corner of the screen
  function take(area) {
    stage = "taking";
    grim.path = newPath();
    grim.area = `${screen.x + area.x},${screen.y + area.y} ${area.width}x${area.height}`;
    grimTimer.start();
  }

  function takeColor(pixel) {
    stage = "taking";
    // a few more around it. they start at a whole pixel at any common scale, like 1.25
    const x = Math.floor(pixel.x / picker.scale / 4) * 4;
    const y = Math.floor(pixel.y / picker.scale / 4) * 4;
    colorReader.area = `${screen.x + x},${screen.y + y} 4x4`;
    colorReader.offset = Qt.point(pixel.x - Math.round(x * picker.scale), pixel.y - Math.round(y * picker.scale));
    colorTimer.start();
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
        colorTimer.stop();
      }
    }
  }

  // or it asks for a password behind the frozen picture
  Connections {
    target: Places

    function onAskerChanged() {
      if (Places.asker && root.stage === "choosing") {
        root.cancel();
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
        root.recording = false;
        root.start();
      } else {
        root.cancel();
      }
    }

    function record(): void {
      if (Recorder.active) {
        Recorder.stop();
      } else if (root.stage === "idle") {
        root.recording = true;
        root.start();
      } else {
        root.cancel();
      }
    }
  }

  // so the frozen picture isn't in the video
  Timer {
    id: recordTimer

    property string area

    interval: 100
    onTriggered: Recorder.start(area)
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

  Timer {
    id: colorTimer
    interval: 60 // same
    onTriggered: colorReader.running = true
  }

  // a ppm is three lines of text and then the colors
  Process {
    id: colorReader

    property string area
    property point offset

    command: ["sh", "-c", `
      grim -t ppm -g "$1" - | {
        read -r type; read -r width height; read -r max
        x=$(($2 < width ? $2 : width - 1)) y=$(($3 < height ? $3 : height - 1))
        tail -c +$(((y * width + x) * 3 + 1)) | head -c 3 | od -An -tx1 | tr -d ' \\n'
      }`, "sh", area, offset.x, offset.y]
    stdout: StdioCollector {
      onStreamFinished: {
        const color = /^[0-9a-f]{6}$/.test(text) ? `#${text}` : "";
        root.stage = "idle";

        if (color) {
          Quickshell.execDetached(["wl-copy", color]);
        }

        preview.showColor(color);
      }
    }
  }

  ScreenshotPicker {
    id: picker
    screen: root.screen
    stage: root.stage
    recording: root.recording
    countdown: root.countdown
    cornerRadius: root.cornerRadius
    onTaken: area => root.recording ? root.record(area) : root.take(area)
    onColorPicked: pixel => root.takeColor(pixel)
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
    open: root.stage === "editing" && !Places.asking // comes back after, with the drawings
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
