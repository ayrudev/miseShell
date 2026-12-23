pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  readonly property int coldest: 6000 // no visible change
  readonly property int warmest: 2500

  property bool available: false
  property bool active: false
  property int temperature: 4500 // in kelvin, lower is warmer
  readonly property real level: active ? (coldest - temperature) / (coldest - warmest) : 0 // 1 is the warmest
  readonly property string label: active ? `${temperature}K` : "Off"

  function setTemperature(kelvin) {
    // don't wait for hyprsunset
    const rounded = Math.round(Math.max(warmest, kelvin) / 100) * 100;

    if (rounded >= coldest) {
      turnOff();
      return;
    }

    temperature = rounded;
    active = true;
    run(["temperature", `${temperature}`]);
  }

  function turnOff() {
    active = false;
    run(["identity", "true"]); // identity: show the colors unchanged
  }

  function toggle() {
    if (active) {
      turnOff();
    } else {
      setTemperature(temperature);
    }
  }

  // something else could have changed it
  function refresh() {
    reader.running = true;
  }

  // one at a time, dragging sends a lot
  property var pending: null

  function run(args) {
    pending = args;

    if (!setter.running) {
      runPending();
    }
  }

  function runPending() {
    setter.command = ["hyprctl", "hyprsunset", ...pending];
    pending = null;
    setter.running = true;
  }

  Process {
    id: setter
    onExited: exitCode => {
      if (root.pending) {
        root.runPending();
      } else if (exitCode !== 0) {
        root.active = false; // hyprsunset isn't running
      }
    }
  }

  // temperature, then true if it's off
  Process {
    id: reader
    command: ["sh", "-c", "hyprctl hyprsunset temperature; hyprctl hyprsunset identity get"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        const state = text.match(/^(\d+)\s+(true|false)/);
        root.available = state !== null;

        if (!state || setter.running) {
          return;
        }

        // 6000K = off
        root.active = state[2] === "false" && Number(state[1]) < root.coldest;

        if (root.active) {
          root.temperature = Number(state[1]);
        }
      }
    }
  }
}
