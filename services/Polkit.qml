pragma Singleton

import Quickshell
import Quickshell.Services.Polkit
import QtQuick

// asks for your password when an app wants to do something as admin. same requests as
// Pinentry, so they share the window
Singleton {
  id: root

  property bool locked: false // asks after you unlock
  property var request: null
  property bool checking: false // a wrong password takes 2 seconds

  readonly property PolkitAgent agent: loader.item
  property AuthFlow flow: null
  property var waiting: []

  function update() {
    if (locked || !flow?.isResponseRequired) {
      request = null;
      checking = checking && flow !== null;
      return;
    }

    checking = false;
    request = {
      type: "pin",
      icon: "lock",
      reason: "Admin password",
      description: flow.message,
      prompt: flow.inputPrompt,
      echo: flow.responseVisible,
      error: flow.failed ? flow.supplementaryMessage || "Wrong password" : ""
    };
  }

  function answer(reply) {
    request = null;

    if (reply.answer === "ok") {
      checking = true;
      flow?.submit(reply.pin);
    } else {
      checking = false;
      flow?.cancelAuthenticationRequest();
    }
  }

  onLockedChanged: update()
  onFlowChanged: update()
  Component.onCompleted: flow = agent?.flow ?? null // it survives a reload

  // quickshell forgets the first one when two apps ask at once. ask that one after, it
  // can't be answered before the new one
  Connections {
    target: root.agent

    function onFlowChanged() {
      if (!root.agent.flow || root.agent.flow === root.flow) {
        return;
      }

      if (root.flow && !root.flow.isCompleted) {
        root.waiting.push(root.flow);
      }

      root.flow = root.agent.flow;
    }
  }

  // not a binding, or a late message would clear what you typed
  Connections {
    target: root.flow

    function onIsCompletedChanged() {
      root.flow = root.waiting.pop() ?? null;
    }

    function onIsResponseRequiredChanged() {
      Qt.callLater(root.update); // the prompt comes right after
    }
  }

  LazyLoader {
    id: loader
    active: true

    PolkitAgent {}
  }

  // there can only be one, and after a restart the old shell may still be closing.
  // it only asks once when it's made, so make a new one until it works
  Timer {
    interval: 1000
    repeat: true
    running: !(root.agent?.isRegistered ?? false)
    onTriggered: {
      loader.active = false;
      loader.active = true;
    }
  }
}
