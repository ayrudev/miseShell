pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// the vpns that were imported into networkmanager. quickshell only knows wifi and cables,
// so this asks nmcli
Singleton {
  id: root

  property var connections: [] // { id, wireguard, usedAt, startup, state, device, name }
  readonly property var current: connections.find(connection => connection.state !== "") ?? null
  readonly property bool connected: current?.state === "activated"
  readonly property var last: connections.reduce((best, connection) => connection.usedAt > (best?.usedAt ?? -1) ? connection : best, null)
  readonly property bool atStartup: connections.some(connection => connection.startup)

  property string target: "" // the id of the one we're connecting to
  property string error: ""

  // wireguard says it's connected right away, even if the server is gone
  property bool silent: false
  onCurrentChanged: {
    if (!connected) {
      silent = false;
      answerTimer.tries = 0;
    }
  }

  function connectTo(id) {
    error = "";
    target = id;
    // one at a time, they'd fight over the traffic. the last part makes the next start use
    // this one too
    runner.exec(["sh", "-c", `
      id=$1 startup=$2; shift 2
      for other; do nmcli connection down uuid "$other"; done
      nmcli --wait 20 connection up uuid "$id" || exit
      [ "$startup" = true ] || exit 0
      for other; do nmcli connection modify uuid "$other" connection.autoconnect no; done
      nmcli connection modify uuid "$id" connection.autoconnect yes`,
      "sh", id, atStartup, ...connections.filter(other => other.id !== id && (other.state !== "" || other.startup)).map(other => other.id)]);
  }

  function disconnect() {
    const id = current?.id || target;
    error = "";
    target = "";

    if (id) {
      runner.exec(["nmcli", "connection", "down", "uuid", id]);
    }
  }

  function toggle() {
    if (current || target !== "") {
      disconnect();
    } else if (last) {
      connectTo(last.id);
    }
  }

  function setAtStartup(on) {
    const id = (current ?? last)?.id ?? "";
    runner.exec(["sh", "-c", `
      id=$1; shift
      for other; do
        [ "$other" = "$id" ] && auto=yes || auto=no
        nmcli connection modify uuid "$other" connection.autoconnect $auto
      done`, "sh", on ? id : "", ...connections.map(connection => connection.id)]);
  }

  function refresh() {
    reader.running = true;
  }

  Process {
    id: reader

    command: ["nmcli", "-t", "-f", "UUID,TYPE,TIMESTAMP,AUTOCONNECT,STATE,DEVICE,NAME", "connection", "show"]
    environment: ({
        LC_ALL: "C.UTF-8" // or the states are translated
      })
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        // the name is last, it has \ before a :
        root.connections = text.split("\n")
          .map(line => line.match(/^([^:]+):(wireguard|vpn):(\d*):(yes|no):([^:]*):([^:]*):(.*)$/))
          .filter(match => match !== null)
          .map(match => ({
              id: match[1],
              wireguard: match[2] === "wireguard",
              usedAt: Number(match[3]),
              startup: match[4] === "yes",
              state: match[5],
              device: match[6],
              name: match[7].replace(/\\(.)/g, "$1")
            }))
          .sort((a, b) => a.name.localeCompare(b.name));
      }
    }
  }

  // also when something else changes it. setpriv stops it with the shell
  Process {
    command: ["setpriv", "--pdeathsig", "TERM", "nmcli", "monitor"]
    running: true
    stdout: SplitParser {
      onRead: changeTimer.restart()
    }
  }

  // it sends a few lines for every change
  Timer {
    id: changeTimer
    interval: 100
    onTriggered: {
      if (reader.running) {
        restart();
      } else {
        root.refresh();
      }
    }
  }

  Process {
    id: runner
    onExited: exitCode => {
      if (exitCode !== 0 && root.target !== "") {
        root.error = "Couldn't connect";
      }

      root.target = "";
      root.refresh();
    }
  }

  // look whether anything came back yet
  Timer {
    id: answerTimer

    property int tries: 0

    interval: 2000
    repeat: true
    running: root.connected && root.current.wireguard && (tries < 3 || root.silent)
    onTriggered: counter.exec(["cat", `/sys/class/net/${root.current.device}/statistics/rx_bytes`, `/sys/class/net/${root.current.device}/statistics/tx_bytes`])
  }

  Process {
    id: counter
    stdout: StdioCollector {
      onStreamFinished: {
        const [received, sent] = text.trim().split("\n").map(Number);
        answerTimer.tries++;

        if (received > 0) {
          root.silent = false;
          answerTimer.tries = 3; // it works, stop looking
        } else if (sent > 0 && answerTimer.tries >= 3) {
          root.silent = true;
        }
      }
    }
  }
}
