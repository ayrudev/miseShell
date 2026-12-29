import Quickshell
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

  function changed(brightness) {
    if (max > 0) {
      current = brightness;
      show();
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

        if (change) {
          root.changed(Number(change[1]));
        }
      }
    }
  }

  // upower doesn't notice it with some kernels, like the one from nixos. with the others
  // this stops right away
  Process {
    command: ["python3", Quickshell.shellPath("services/keyboard-light.py")]
    running: true
    stdinEnabled: true // it stops when this closes
    stdout: SplitParser {
      onRead: line => root.changed(Number(line))
    }
  }
}
