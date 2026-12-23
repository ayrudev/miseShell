import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

// copies the one you pick
BarPanel {
  id: root

  property bool loaded: false // don't read the list before the first time
  property var all: [] // a list of { emoji, name, words }
  property var results: []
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
    usage.counts = Object.assign({}, usage.counts, {
      [entry.emoji]: (usage.counts[entry.emoji] ?? 0) + 1
    });
    usageFile.writeAdapter();
    open = false;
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
    onLoaded: root.all = root.parse(text())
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

  SearchField {
    id: input

    width: parent.width
    placeholder: "Search emojis"
    inGrid: true
    onSearchChanged: root.find()
    onAccepted: root.pick(root.selected)
    onUp: grid.moveCurrentIndexUp()
    onDown: grid.moveCurrentIndexDown()
    onPrevious: grid.moveCurrentIndexLeft()
    onNext: grid.moveCurrentIndexRight()
    onCancelled: root.open = false
  }

  GridView {
    id: grid

    width: parent.width
    height: 6 * cellHeight
    cellWidth: Math.floor(width / 10)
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
        anchors.centerIn: parent
        text: cell.modelData.emoji
        textFormat: Text.PlainText
        font.family: "Noto Color Emoji"
        font.pixelSize: 26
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
      text: "No emojis found"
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
