pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  readonly property string folder: `${Quickshell.env("HOME")}/Pictures/wallpapers`

  property string current: "" // like "dark/01.png"
  property bool failed: false
  readonly property bool dark: matugen.running ? next.dark : Colors.dark

  property var next: ({ name: "", dark: true })

  signal refreshed

  function refresh() {
    failed = false;
    query.running = true;
  }

  function set(name) {
    current = name;
    apply(name.startsWith("dark/"));
  }

  // same wallpaper, only the colors change
  function setDark(dark) {
    if (current !== "") {
      apply(dark);
    }
  }

  function apply(dark) {
    next = { name: current, dark: dark };
    failed = false;

    if (!matugen.running) {
      matugen.running = true;
    }
  }

  // takes a moment, so remember what was picked meanwhile
  Process {
    id: matugen

    property var applied: null

    command: ["matugen", "image", "--mode", root.next.dark ? "dark" : "light", "--prefer", "saturation", `${root.folder}/${root.next.name}`]
    onStarted: applied = root.next
    onExited: exitCode => {
      if (applied !== root.next) {
        running = true;
      } else if (exitCode !== 0) {
        query.running = true; // go back to the old one
        root.failed = true;
      }
    }
  }

  Process {
    id: query

    command: ["awww", "query"]
    stdout: StdioCollector {
      onStreamFinished: {
        // just folder/name, the path can be a symlink
        const match = text.match(/image: .*\/((dark|light)\/[^\/\n]+)/);

        if (match && !matugen.running) {
          root.current = match[1];
          root.refreshed();
        }
      }
    }
  }
}
