pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

// goes to an app's window after you click its notification or tray icon. hyprland doesn't
// let apps take the focus, it only sends "urgent" for the window that wanted it
Singleton {
  id: root

  property var names: []

  // the frame is hidden then. the last window stays active on an empty workspace, and
  // hasFullscreen is also true for maximized ones, so it takes both
  readonly property bool fullscreen: (ToplevelManager.activeToplevel?.fullscreen ?? false) && (Hyprland.focusedWorkspace?.hasFullscreen ?? false)

  signal going // panels have to close, they hold the focus

  // names: what the app may be called. without them it only goes if the app asks
  function follow(names) {
    root.names = names.filter(name => name).map(name => name.toLowerCase());
    Hyprland.refreshToplevels(); // for the last used one
    askTimer.restart();
    fallbackTimer.restart();
  }

  function stop() {
    askTimer.stop();
    fallbackTimer.stop();
  }

  function goTo(address) {
    stop();
    going();
    Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${address}" })`);
  }

  function isFromApp(toplevel) {
    const id = toplevel?.wayland?.appId ?? "";
    const entry = DesktopEntries.heuristicLookup(id);
    return id !== "" && [id, entry?.id, entry?.name].some(name => name && names.includes(name.toLowerCase()));
  }

  // some don't ask at all
  function goToApp() {
    const windows = Hyprland.toplevels.values.filter(isFromApp);

    // it's still the active one after going to an empty workspace
    const active = Hyprland.activeToplevel;

    if (windows.length === 0 || (active?.workspace?.active && isFromApp(active))) {
      return;
    }

    const lastUsed = toplevel => toplevel.lastIpcObject.focusHistoryID ?? Infinity;
    goTo(windows.reduce((best, toplevel) => lastUsed(toplevel) < lastUsed(best) ? toplevel : best).address);
  }

  Timer {
    id: askTimer
    interval: 1000
  }

  Timer {
    id: fallbackTimer
    interval: 300
    onTriggered: root.goToApp()
  }

  Connections {
    target: Hyprland

    function onRawEvent(event) {
      if (event.name === "urgent" && askTimer.running) {
        root.goTo(event.data);
      }
    }
  }
}
