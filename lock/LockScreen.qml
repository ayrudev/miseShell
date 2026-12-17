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

  readonly property bool checking: pam.active
  property string error: ""

  Component.onCompleted: Wallpaper.refresh() // to know which one it is

  signal started
  signal failed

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
        password = "";
        root.animate(shrinkAnimation, 0);
        unlockTimer.restart();
      } else {
        // like too many tries
        root.fail(lastError || "Wrong password");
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
