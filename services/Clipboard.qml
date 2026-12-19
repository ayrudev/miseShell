pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// cliphist skips passwords from password managers
Singleton {
  id: root

  // in memory, so it's gone after logging out
  readonly property string folder: `${Quickshell.env("XDG_RUNTIME_DIR")}/miseshell-clipboard`
  readonly property var environment: ({
      CLIPHIST_DB_PATH: `${folder}/history`,
      CLIPHIST_MAX_ITEMS: "100",
      PICTURES: `${folder}/pictures`
    })

  // $1: size, like 800x600
  readonly property string removeScript: `
    newest=$(cliphist list 2> /dev/null | head -n 1)
    case "$newest" in
      *" png $1 ]]") printf '%s' "$newest" | cliphist delete && wl-copy --clear ;;
    esac`

  property bool installed: true
  property var entries: [] // newest first: { id, text, picture }. The picture is a path or empty

  function refresh() {
    lister.running = true;
    // if cliphist was installed later
    textWatcher.running = true;
    imageWatcher.running = true;
  }

  function copy(entry) {
    Quickshell.execDetached({
      command: ["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", entry.id],
      environment: environment
    });
  }

  function remove(entry) {
    entries = entries.filter(other => other.id !== entry.id);
    remover.exec(["sh", "-c", 'echo "$1" | cliphist delete; rm -f "$PICTURES/$1"', "sh", entry.id]);
  }

  // only if it's still the newest one, or something copied after it would be gone
  function removePicture(size) {
    remover.exec(["sh", "-c", removeScript, "sh", size]);
  }

  // so the one without the edits isn't in the history either
  function replacePicture(size, path) {
    remover.exec(["sh", "-c", `${removeScript}; wl-copy --type image/png < "$2"`, "sh", size, path]);
  }

  function clear() {
    entries = [];
    remover.exec(["sh", "-c", 'cliphist wipe; rm -rf "$PICTURES"']);
  }

  // setpriv kills them with the bar, or there'd be two more after every restart
  Process {
    id: textWatcher
    command: ["sh", "-c", 'command -v cliphist > /dev/null && mkdir -p "$PICTURES" && exec setpriv --pdeathsig TERM wl-paste --type text --watch cliphist store']
    environment: root.environment
    running: true
  }

  Process {
    id: imageWatcher
    command: ["sh", "-c", 'command -v cliphist > /dev/null && mkdir -p "$PICTURES" && exec setpriv --pdeathsig TERM wl-paste --type image --watch cliphist store']
    environment: root.environment
    running: true
  }

  // Image can only show files, so save the pictures. also deletes old ones
  Process {
    id: lister

    command: ["sh", "-c", `
      command -v cliphist > /dev/null || exit 127
      mkdir -p "$PICTURES" && cd "$PICTURES" || exit 1
      list=$(cliphist -preview-width 300 list)
      ids=$(printf '%s\\n' "$list" | sed -nE 's/^([0-9]+)\\t\\[\\[ binary data .* (png|jpg|jpeg|gif|bmp|webp|tiff) [0-9]+x[0-9]+ \\]\\]$/\\1/p')
      for id in $ids; do [ -f "$id" ] || cliphist decode "$id" > "$id"; done
      for file in *; do printf '%s\\n' "$ids" | grep -qx "$file" || rm -f "$file"; done
      printf '%s\\n' "$list"
    `]
    environment: root.environment
    stdout: StdioCollector {
      onStreamFinished: root.entries = text.split("\n").filter(line => line.includes("\t")).map(line => {
        const id = line.slice(0, line.indexOf("\t"));
        const preview = line.slice(id.length + 1);
        const binary = preview.match(/^\[\[ binary data (.*?)( [0-9]+x[0-9]+)? \]\]$/);
        return {
          id: id,
          text: binary ? binary[1] + (binary[2] ?? "") : preview,
          picture: binary?.[2] ? `${root.folder}/pictures/${id}` : ""
        };
      })
    }
    onExited: exitCode => root.installed = exitCode !== 127
  }

  Process {
    id: remover
    environment: root.environment
  }
}
