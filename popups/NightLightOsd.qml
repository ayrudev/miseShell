import Quickshell.Io
import qs.services

Osd {
  id: root

  property bool quiet: false

  value: NightLight.level
  icon: "moon"
  label: NightLight.label

  IpcHandler {
    target: "nightLight"

    function toggle(): void {
      NightLight.toggle();

      if (!root.quiet) {
        root.show();
      }
    }
  }
}
