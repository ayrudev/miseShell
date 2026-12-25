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

  // small copies for the switcher, the big ones take up to a second to load
  readonly property string thumbnails: Quickshell.cachePath("wallpapers")
  property var versions: ({}) // goes up when a small copy is made again, by name

  property var next: ({ name: "", dark: true })

  signal refreshed

  function refresh() {
    failed = false;
    query.running = true;
    thumbnailer.running = true;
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

  // only the new and changed ones
  Process {
    id: thumbnailer

    command: ["nice", "sh", "-c", `
      cd "$1" || exit
      mkdir -p "$2/dark" "$2/light"
      for file in dark/* light/*; do
        small="$2/$file.jpg"
        [ -f "$file" ] || continue
        # they get the date of the big one. a renamed file keeps its date, so older counts too
        [ -f "$small" ] && ! [ "$small" -nt "$file" ] && ! [ "$small" -ot "$file" ] && continue
        # 2x the size in the switcher. moved at the end, so nobody loads half of one
        ffmpeg -nostdin -v error -y -i "file:$file" -frames:v 1 -vf scale=640:360:force_original_aspect_ratio=increase -q:v 2 "$2/new.jpg" && touch -r "$file" "$2/new.jpg" && mv "$2/new.jpg" "$small" && echo "$file"
      done`, "sh", root.folder, root.thumbnails]
    running: true
    stdout: SplitParser {
      onRead: name => root.versions = Object.assign({}, root.versions, { [name]: (root.versions[name] ?? 0) + 1 })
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
