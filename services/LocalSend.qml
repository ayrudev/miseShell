pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// see localsend/main.py
Singleton {
  id: root

  property alias enabled: settings.enabled
  readonly property bool busy: scanning || sending !== null || transfer?.state === "receiving"
  property string name: "" // what other devices see, empty until it's ready
  property string error: ""

  // what's being received, or null. the state is one of:
  //   ask: someone wants to send files, or a text
  //   receiving, done
  property var transfer: null

  property var devices: [] // a list of { id, name, kind }
  property bool scanning: false

  // what to send, either files or a text
  property var files: []
  property string text: ""
  readonly property bool hasSomething: files.length > 0 || text !== ""

  // what's being sent, or null: { device, size, sent }. the size is 0 until they accept
  property var sending: null
  property string result: "" // how the last one went
  property bool failed: false
  property bool pageOpen: false

  signal picked

  function write(message) {
    process.write(`${JSON.stringify(message)}\n`);
  }

  function scan() {
    if (name && !scanning) {
      scanning = true;
      write({
        type: "scan"
      });
    }
  }

  function pickFiles() {
    result = "";
    picker.running = true;
  }

  function paste() {
    result = "";
    paster.running = true;
  }

  function addFiles(paths) {
    if (paths.length > 0) {
      text = "";
      files = [...new Set([...files, ...paths])];
    }
  }

  function clear() {
    files = [];
    text = "";
  }

  function sendTo(device) {
    result = "";
    sending = {
      device: device.name,
      size: 0,
      sent: 0
    };
    write({
      type: "send",
      device: device.id,
      files: files,
      text: text || null
    });
  }

  function stopSending() {
    write({
      type: "stop"
    });
  }

  function finish(message, wrong) {
    sending = null;
    result = message;
    failed = wrong;

    if (message && !pageOpen) {
      Quickshell.execDetached(["notify-send", "--app-name=LocalSend", "--app-icon=localsend", "LocalSend", message]);
    }
  }

  function answer(accept) {
    write({
      type: "answer",
      id: transfer.id,
      accept: accept
    });
  }

  function accept() {
    answer(true);

    if (typeof transfer.text === "string") {
      transfer = null; // that was all of it
    } else {
      update({
        state: "receiving"
      });
    }
  }

  // declines it, or cancels it when it already started
  function cancel() {
    answer(false);
    transfer = null;
  }

  function close() {
    transfer = null;
  }

  function update(changes) {
    transfer = Object.assign({}, transfer, changes);
  }

  function handle(message) {
    if (message.type === "ready") {
      name = message.name;
    } else if (message.type === "error") {
      error = message.message;
    } else if (message.type === "devices") {
      devices = message.devices;
    } else if (message.type === "scanned") {
      scanning = false;
    } else if (message.type === "sending") {
      sending = Object.assign({}, sending, {
        size: message.size
      });
    } else if (message.type === "sending_progress") {
      sending = Object.assign({}, sending, {
        sent: message.sent
      });
    } else if (message.type === "not_sent") {
      finish(message.message, true);
    } else if (message.type === "sent") {
      const device = sending.device;

      if (message.failed > 0) {
        finish(`${message.failed} of ${files.length} didn't get to ${device}`, true);
      } else {
        clear();
        finish(`Sent to ${device}`, false);
      }
    } else if (message.type === "ask") {
      transfer = Object.assign(message, {
        state: "ask",
        received: 0
      });
    } else if (message.id !== transfer?.id) {
      return; // you already closed it
    } else if (message.type === "progress") {
      update({
        received: message.received
      });
    } else if (message.type === "done") {
      update({
        state: "done",
        files: message.files,
        failed: message.failed
      });
    } else if (message.type === "cancel") {
      transfer = null;
    }
  }

  onEnabledChanged: error = ""

  Process {
    id: process

    command: ["python3", "-B", Quickshell.shellPath("services/localsend/main.py"), Quickshell.statePath("localsend")]
    running: root.enabled
    stdinEnabled: true // it stops when this closes
    stdout: SplitParser {
      onRead: line => root.handle(JSON.parse(line))
    }
    onExited: {
      root.name = "";
      root.devices = [];
      root.scanning = false;

      if (root.sending) {
        root.finish("It stopped in the middle", true);
      }

      if (root.transfer?.state !== "done") {
        root.transfer = null;
      }

      if (root.enabled && !root.error) {
        root.error = "It stopped working";
      }
    }
  }

  Process {
    id: picker
    command: ["python3", Quickshell.shellPath("services/pick-files.py")]
    stdout: StdioCollector {
      onStreamFinished: root.addFiles(JSON.parse(text || "[]"))
    }
    onExited: exitCode => {
      if (exitCode !== 0) {
        root.result = "Couldn't open the file picker";
        root.failed = true;
      }

      root.picked();
    }
  }

  // files copied in a file manager are a list of links, one per line
  Process {
    id: paster
    command: ["sh", "-c", `
      types=$(wl-paste --list-types 2> /dev/null)
      case "$types" in
        *text/uri-list*) echo files; wl-paste --type text/uri-list ;;
        *text/plain* | *STRING*) echo text; wl-paste --no-newline --type text ;;
      esac`]
    stdout: StdioCollector {
      onStreamFinished: {
        const end = text.indexOf("\n");
        const content = text.slice(end + 1);

        if (text.startsWith("files\n")) {
          root.addFiles(content.split(/\r?\n/).filter(line => line.startsWith("file://")).map(line => decodeURIComponent(line.slice(7))));
        } else if (text.startsWith("text\n") && content.trim() !== "") {
          root.files = [];
          root.text = content;
        } else {
          root.result = "No files or text copied";
          root.failed = true;
        }
      }
    }
  }

  FileView {
    path: Quickshell.statePath("localsend.json")
    printErrors: false // it doesn't exist until you turn it on
    onAdapterUpdated: writeAdapter()

    JsonAdapter {
      id: settings
      property bool enabled: false
    }
  }
}
