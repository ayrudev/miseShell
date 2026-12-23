import Quickshell.Io
import QtQuick

Osd {
  id: root

  property int current: 0
  property int max: 0 // stays 0 if the keyboard has no backlight

  value: max > 0 ? current / max : 0
  icon: "keyboard"
  label: current > 0 ? `${Math.round(value * 100)}%` : "Off"

  Process {
    command: ["sh", "-c", "cat /sys/class/leds/*kbd_backlight/max_brightness"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: root.max = Number(text.trim().split("\n")[0])
    }
  }

  // the key changes it without telling anyone, but upower sends a signal:
  // "...KbdBacklight.BrightnessChanged (2,)". setpriv stops it with the shell
  Process {
    command: ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.UPower"]
    running: true
    stdout: SplitParser {
      onRead: line => {
        const change = line.match(/KbdBacklight\.BrightnessChanged \((?:int32 )?(\d+)/);

        if (change && root.max > 0) {
          root.current = Number(change[1]);
          root.show();
        }
      }
    }
  }
}
