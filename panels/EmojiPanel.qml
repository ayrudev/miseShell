import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

// types the one you pick, and copies it for the apps where typing doesn't work
BarPanel {
  id: root

  property bool loaded: false // don't read the lists before the first time
  property bool faces: false // the ones made of text, like :3
  property var emojiList: [] // of { emoji, name, words }
  property var faceList: []
  readonly property var all: faces ? faceList : emojiList
  property var results: []
  // $1: the window, then what to type.
  // it takes a moment to get the keyboard back, and it doesn't when the mouse is between windows
  readonly property string typeScript: `
    sleep 0.2
    if [ -n "$1" ] && [ "$(hyprctl activewindow -j)" = "{}" ]; then
      hyprctl dispatch "hl.dsp.focus({ window = 'address:0x$1' })"
      sleep 0.1
    fi
    shift
    for part; do wtype -p F13 -- "$part" || exit; done`
  readonly property var selected: results[grid.currentIndex] ?? null

  // Exclusive closes the panel right away
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  panelWidth: 520
  atTop: true
  onOpenChanged: {
    if (open) {
      loaded = true;
      input.text = "";
      find();
      input.focusInput();
    }
  }

  onAllChanged: find()

  function find() {
    const search = input.search;

    if (search === "") {
      const used = all.filter(entry => usage.counts[entry.emoji]).sort((a, b) => usage.counts[b.emoji] - usage.counts[a.emoji]);
      const first = used.slice(0, 20);
      results = [...first, ...all.filter(entry => !first.includes(entry))];
    } else {
      const ranks = [[], [], [], []];
      all.forEach(entry => ranks[rank(entry, search)]?.push(entry));
      results = [].concat(...ranks);
    }

    grid.currentIndex = 0;
    grid.positionViewAtBeginning();
  }

  // 0 is the best match, 4 is none
  function rank(entry, search) {
    if (entry.name.startsWith(search)) {
      return 0;
    }

    if (entry.name.includes(` ${search}`)) {
      return 1;
    }

    // like "lol" for the laughing ones
    if (entry.words.includes(search)) {
      return 2;
    }

    return entry.words.some(word => word.startsWith(search) || word.includes(` ${search}`)) ? 3 : 4;
  }

  function pick(entry) {
    if (!entry) {
      return;
    }

    Quickshell.execDetached(["wl-copy", "--", entry.emoji]);
    type(entry.emoji);
    usage.counts = Object.assign({}, usage.counts, {
      [entry.emoji]: (usage.counts[entry.emoji] ?? 0) + 1
    });
    usageFile.writeAdapter();
    open = false;
  }

  // wtype gives each character a key, starting at esc, and electron apps take that literally.
  // so F13 gets that one without being pressed, and the 12 after it are safe, then comes backspace
  function type(text) {
    const characters = [...text];
    const parts = [];

    while (characters.length > 0) {
      parts.push(characters.splice(0, 12).join(""));
    }

    // hyprland still says it's active after going to an empty workspace
    const window = Hyprland.activeToplevel?.workspace?.active ? Hyprland.activeToplevel.address : "";
    Quickshell.execDetached(["sh", "-c", typeScript, "sh", window, ...parts]);
  }

  IpcHandler {
    target: "emojis"

    function toggle(): void {
      root.open = !root.open;
    }
  }

  // one per line: emoji, name, other words for it
  function parse(text) {
    return text.trim().split("\n").map(line => {
      const [emoji, name, words] = line.split("\t");
      return {
        emoji: emoji,
        name: input.normalize(name),
        words: input.normalize(words).split("|")
      };
    });
  }

  // from unicode
  FileView {
    path: root.loaded ? Quickshell.shellPath("services/emojis.txt") : ""
    onLoaded: root.emojiList = root.parse(text())
  }

  FileView {
    path: root.loaded ? Quickshell.shellPath("services/faces.txt") : ""
    onLoaded: root.faceList = root.parse(text())
  }

  FileView {
    id: usageFile

    path: Quickshell.statePath("emojis.json")
    printErrors: false // it doesn't exist until you pick the first one

    JsonAdapter {
      id: usage
      property var counts: ({})
    }
  }

  Row {
    width: parent.width
    spacing: 8

    SearchField {
      id: input

      width: parent.width - 2 * (40 + parent.spacing)
      placeholder: root.faces ? "Search faces" : "Search emojis"
      inGrid: true
      onSearchChanged: root.find()
      onAccepted: root.pick(root.selected)
      onUp: grid.moveCurrentIndexUp()
      onDown: grid.moveCurrentIndexDown()
      onPrevious: grid.moveCurrentIndexLeft()
      onNext: grid.moveCurrentIndexRight()
      onCancelled: root.open = false
      Keys.onTabPressed: root.faces = !root.faces
    }

    TextButton {
      width: 40
      height: 40
      radius: 8
      text: "😀"
      textSize: 18
      selected: !root.faces
      onClicked: root.faces = false
    }

    TextButton {
      width: 40
      height: 40
      radius: 8
      text: ":3"
      textSize: 14
      selected: root.faces
      onClicked: root.faces = true
    }
  }

  GridView {
    id: grid

    width: parent.width
    height: 6 * cellHeight
    cellWidth: Math.floor(width / (root.faces ? 3 : 10))
    cellHeight: 48
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: 0
    model: root.results

    delegate: Rectangle {
      id: cell

      required property int index
      required property var modelData

      width: grid.cellWidth
      height: grid.cellHeight
      radius: 8
      color: Qt.alpha(Colors.surfaceText, GridView.isCurrentItem ? 0.12 : 0)

      StyledText {
        anchors.fill: parent
        anchors.margins: root.faces ? 8 : 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: cell.modelData.emoji
        textFormat: Text.PlainText
        // qt can't find the japanese characters by itself
        font.family: root.faces ? "Droid Sans Fallback" : "Noto Color Emoji"
        font.pixelSize: root.faces ? 14 : 26
        fontSizeMode: root.faces ? Text.HorizontalFit : Text.FixedSize
        minimumPixelSize: 7
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // not when the list moves under the mouse
        onPositionChanged: grid.currentIndex = cell.index
        onClicked: root.pick(cell.modelData)
      }
    }

    StyledText {
      anchors.centerIn: parent
      visible: grid.count === 0 && root.all.length > 0
      text: root.faces ? "No faces found" : "No emojis found"
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }
  }

  StyledText {
    width: parent.width
    text: root.selected?.name ?? ""
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    elide: Text.ElideRight
    color: Qt.alpha(Colors.surfaceText, 0.6)
  }
}
