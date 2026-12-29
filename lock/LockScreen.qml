import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import QtQuick
import qs.services

// wallpaper covers the windows -> lock -> wallpaper shrinks -> drawers. unlocking is the
// same backwards
Scope {
  id: root

  required property int frameThickness
  required property int barHeight
  required property int cornerRadius
  required property var battery // the one in the bar, for its texts

  property bool active: false // from the first animation to the last one
  property real cover: 0 // 1: the wallpaper covers the windows
  property real shrink: 0 // 1: the wallpaper is small and the drawers are out

  readonly property bool locked: persistent.locked
  readonly property bool checking: pam.active
  readonly property bool fingerprintReady: fingerprint.active && fingerprint.ready
  property string error: ""

  Component.onCompleted: Wallpaper.refresh() // to know which one it is

  signal started
  signal failed
  signal fingerprintFailed

  function lock() {
    if (persistent.locked) {
      return;
    }

    unlockTimer.stop();
    active = true;
    error = "";
    Wallpaper.refresh();
    started();
    lockTimer.restart();
    // give the wallpaper time to load
    Qt.callLater(() => animate(coverAnimation, 1));
  }

  function tryPassword(password) {
    if (checking || password === "" || unlockTimer.running) {
      return;
    }

    error = "";
    pam.lastError = "";
    pam.password = password;

    if (!pam.start()) {
      fail("Couldn't check the password");
    }
  }

  function fail(text) {
    pam.password = "";
    error = text;
    failed();
  }

  function unlock() {
    pam.password = "";
    error = "";
    animate(shrinkAnimation, 0);
    unlockTimer.restart();
  }

  function animate(animation, to) {
    animation.to = to;
    animation.restart();
  }

  // no unlock here on purpose, anything can call this
  IpcHandler {
    target: "lock"

    function lock(): void {
      root.lock();
    }

    function isLocked(): bool {
      return session.secure;
    }
  }

  // or saving a file would unlock the screen
  PersistentProperties {
    id: persistent

    property bool locked: false

    reloadableId: "lock"
    onReloaded: {
      if (locked) {
        root.active = true;
        root.cover = 1;
        root.shrink = 1;
      }
    }
  }

  // animations can stop while the screen is off, so use timers
  Timer {
    id: lockTimer
    interval: 300
    onTriggered: persistent.locked = true
  }

  Timer {
    id: unlockTimer
    interval: 400
    onTriggered: {
      persistent.locked = false;
      root.animate(coverAnimation, 0);
    }
  }

  NumberAnimation {
    id: coverAnimation

    target: root
    property: "cover"
    duration: 250
    easing.type: Easing.OutCubic
    onFinished: {
      if (root.cover === 0) {
        root.active = false;
      }
    }
  }

  NumberAnimation {
    id: shrinkAnimation

    target: root
    property: "shrink"
    duration: 400
    easing.type: Easing.InOutCubic
  }

  PamContext {
    id: pam

    property string password: ""
    property string lastError: ""

    config: "login"
    onPamMessage: {
      if (responseRequired) {
        respond(password);
      } else if (messageIsError) {
        lastError = message;
      }
    }
    onCompleted: result => {
      if (result === PamResult.Success) {
        root.unlock();
      } else {
        // like too many tries
        root.fail(lastError || "Wrong password");
      }
    }
  }

  // the reader turns itself off after scanning for about 3 minutes, so only scan when
  // someone is there. any key or mouse movement starts it again
  IdleMonitor {
    id: idle
    enabled: persistent.locked
    timeout: 60
    respectInhibitors: false // a playing video shouldn't keep it on
  }

  // nixos keeps pam_fprintd.so somewhere else, so there the system has its own file
  FileView {
    id: systemFile
    path: "/etc/pam.d/miseshell-fingerprint"
    blockLoading: true
    printErrors: false
  }

  // pam only does one thing at a time, so the finger gets its own
  PamContext {
    id: fingerprint

    readonly property bool wanted: persistent.locked && session.secure && !unlockTimer.running && !idle.isIdle
    property bool ready: false // false: no reader, or no saved finger
    property int failures: 0

    configDirectory: systemFile.loaded ? "/etc/pam.d" : Quickshell.shellPath("lock/pam")
    config: systemFile.loaded ? "miseshell-fingerprint" : "fingerprint"
    onWantedChanged: {
      failures = 0;

      if (!wanted) {
        abort();
      }
    }
    onActiveChanged: ready = false
    onPamMessage: {
      if (!messageIsError) {
        ready = true;
      } else if (ready) {
        // wrong finger or moved too fast
        root.error = message;
        root.fingerprintFailed();
      }
    }
    onCompleted: result => {
      if (result === PamResult.Success && wanted) {
        pam.abort();
        root.unlock();
      } else {
        failures++;
      }
    }
  }

  // start again if it stops, like after sleep. wait longer every time in case there's no
  // reader
  Timer {
    interval: Math.min(30000, 250 * 2 ** fingerprint.failures)
    running: fingerprint.wanted && !fingerprint.active
    onTriggered: {
      if (!fingerprint.start()) {
        fingerprint.failures++;
      }
    }
  }

  // stays behind the lock, or the windows flash when unlocking
  Variants {
    model: root.active ? Quickshell.screens : []

    PanelWindow {
      required property ShellScreen modelData

      screen: modelData
      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"
      WlrLayershell.layer: WlrLayer.Overlay
      // don't type into a window while locking
      WlrLayershell.keyboardFocus: lockTimer.running ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

      LockView {
        anchors.fill: parent
        lock: root
        opacity: root.cover
      }
    }
  }

  WlSessionLock {
    id: session

    locked: persistent.locked
    onSecureChanged: {
      if (secure) {
        root.animate(shrinkAnimation, 1);
      }
    }

    WlSessionLockSurface {
      color: Colors.surface

      LockView {
        anchors.fill: parent
        lock: root
        shrink: root.shrink
        interactive: true
      }
    }
  }
}
