pragma Singleton

import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import QtQuick

// see bluetooth-agent.py
Singleton {
  id: root

  property bool pageOpen: false

  // The question to answer, or null. The type is one of:
  //   show: type this code on the device
  //   confirm: does the device show the same code?
  //   pin, passkey: enter the device's code. A passkey only has digits
  //   accept: a device wants to pair, without a code
  property var request: null
  readonly property BluetoothDevice device: Bluetooth.devices.values.find(device => device.address === request?.address) ?? null

  function answer(text) {
    accepted.target = device;
    process.write(`${text}\n`);
    request = null;
  }

  function reject() {
    if (request?.type === "show") {
      device?.cancelPair();
    } else {
      process.write("no\n");
    }

    request = null;
  }

  function receive(message) {
    if (message.type === "cancel") {
      request = null;
    } else if (message.type === "accept" && Bluetooth.devices.values.some(device => device.address === message.address && device.pairing)) {
      process.write("yes\n"); // "pairing" means it was started here, so you clicked it
    } else {
      request = message;
    }
  }

  Process {
    id: process

    command: ["python3", Quickshell.shellPath("services/bluetooth-agent.py")]
    running: (Bluetooth.defaultAdapter?.enabled ?? false) && (root.pageOpen || Bluetooth.defaultAdapter.discoverable || Bluetooth.devices.values.some(device => device.pairing))
    stdinEnabled: true
    stdout: SplitParser {
      onRead: line => root.receive(JSON.parse(line))
    }
    onExited: root.request = null
  }

  // no event for a typed code, only when pairing ends
  Connections {
    target: root.device

    function onPairingChanged() {
      if (!root.device.pairing) {
        root.request = null;
      }
    }

    function onPairedChanged() {
      root.request = null;
    }
  }

  Connections {
    id: accepted

    target: null

    function onPairedChanged() {
      if (target.paired) {
        target.trusted = true; // lets it reconnect by itself later
      }
    }
  }
}
