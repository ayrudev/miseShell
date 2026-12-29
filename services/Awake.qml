pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// keeps the laptop awake, also with the lid closed. hypridle doesn't lock or turn off the
// screen meanwhile. choosing sleep in the power menu still works
Singleton {
  id: root

  property alias active: persistent.active

  // stays on when the config reloads
  PersistentProperties {
    id: persistent
    reloadableId: "awake"
    property bool active: false
  }

  Process {
    command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=idle:handle-lid-switch", "--who=miseShell", "--why=Keep awake is on", "sleep", "infinity"]
    running: root.active
    onExited: root.active = false // it didn't work, or something else stopped it
  }

  IpcHandler {
    target: "keepAwake"

    function toggle(): void {
      root.active = !root.active;
    }
  }
}
