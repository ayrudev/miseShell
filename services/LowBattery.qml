import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

Scope {
  id: root

  readonly property UPowerDevice battery: UPower.displayDevice // all batteries as one
  readonly property bool discharging: UPower.onBattery && battery.ready && battery.isLaptopBattery
  readonly property int step: !discharging || battery.percentage > 0.2 ? 0 : battery.percentage > 0.1 ? 1 : 2

  property int warned: 0 // the last step it warned about
  property int notificationId: 0

  onStepChanged: warn()
  Component.onCompleted: warn() // it can be low already

  // only when it gets worse, or it repeats around 20%
  function warn() {
    if (step <= warned) {
      return;
    }

    warned = step;
    const urgent = step === 2;
    sender.exec(["notify-send", "--print-id", `--replace-id=${notificationId}`, "--app-name=Battery",
      `--app-icon=${urgent ? "battery-empty" : "battery-low"}`, `--urgency=${urgent ? "critical" : "normal"}`,
      urgent ? "Battery almost empty" : "Battery low",
      `${Math.round(battery.percentage * 100)}% left. Plug in the charger.`]);
  }

  onDischargingChanged: {
    if (!discharging) {
      warned = 0;
      Notifications.all.find(notification => notification.id === notificationId)?.dismiss();
      notificationId = 0;
    }
  }

  Process {
    id: sender
    stdout: StdioCollector {
      onStreamFinished: root.notificationId = parseInt(text) || 0
    }
  }
}
