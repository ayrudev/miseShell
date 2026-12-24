pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  // what to record besides the screen, remembered for the next time
  property alias sound: settings.sound
  property alias microphone: settings.microphone

  property bool active: false
  property int seconds: 0
  property double startedAt: 0
  readonly property string time: {
    const minutes = `${Math.floor(seconds / 60) % 60}`.padStart(2, "0");
    const rest = `${minutes}:${`${seconds % 60}`.padStart(2, "0")}`;
    return seconds >= 3600 ? `${Math.floor(seconds / 3600)}:${rest}` : rest;
  }

  // area is like 800x600+0+0, in logical pixels
  function start(area) {
    if (active) {
      return;
    }

    // with | they go in the same track, most players only play the first one
    const audio = [sound ? "default_output" : "", microphone ? "default_input" : ""].filter(source => source).join("|");
    recorder.command = ["sh", "-c", recordScript, "sh", `${Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")}.mp4`, area, audio];
    active = true;
    seconds = 0;
    startedAt = Date.now();
    recorder.running = true;
  }

  // it still has to finish the file after this
  function stop() {
    recorder.signal(2); // like ctrl+c
  }

  // pdeathsig also stops it when the shell does, and the video is saved
  readonly property string recordScript: `
    command -v gpu-screen-recorder > /dev/null || { echo "Install gpu-screen-recorder to use this" >&2; exit 127; }
    folder=$(xdg-user-dir VIDEOS)/Recordings
    mkdir -p "$folder" && echo "$folder/$1" || exit 1
    exec setpriv --pdeathsig INT gpu-screen-recorder -w region -region "$2" \${3:+-a "$3"} -v no -o "$folder/$1" > /dev/null`

  // waits until you click it or close it
  readonly property string savedScript: `
    case $(notify-send --app-name="Screen recording" --app-icon=gpu-screen-recorder --action=default=Open --action=folder="Show folder" --action=delete=Delete "Recording saved" "$2") in
      default) xdg-open "$1" ;;
      folder) xdg-open "$(dirname "$1")" ;;
      delete) gio trash "$1" || rm -f "$1" ;;
    esac`

  Timer {
    interval: 250
    repeat: true
    running: root.active
    onTriggered: root.seconds = Math.floor((Date.now() - root.startedAt) / 1000)
  }

  Process {
    id: recorder

    stdout: StdioCollector {
      id: output
    }
    stderr: StdioCollector {
      id: errors
    }
    onExited: exitCode => {
      root.active = false;

      if (exitCode === 0) {
        Quickshell.execDetached(["sh", "-c", root.savedScript, "sh", output.text.trim(), `${root.time}, in Videos/Recordings`]);
      } else {
        const lines = errors.text.trim().split("\n");
        const reason = lines.find(line => line.includes("error")) ?? lines[0];
        Quickshell.execDetached(["notify-send", "--app-name=Screen recording", "--app-icon=gpu-screen-recorder", "Couldn't record the screen", reason]);
      }
    }
  }

  FileView {
    path: Quickshell.statePath("recorder.json")
    printErrors: false // it doesn't exist until you change something
    onAdapterUpdated: writeAdapter()

    JsonAdapter {
      id: settings
      property bool sound: true
      property bool microphone: false
    }
  }
}
