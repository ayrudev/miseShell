import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

BarPanel {
  id: root

  // so "calendario" finds "Calendário"
  readonly property string search: normalize(input.text.trim())
  readonly property var results: DesktopEntries.applications.values
    .map(app => ({ app: app, rank: rank(app), opened: usage.counts[app.id] ?? 0 }))
    .filter(result => result.rank < 4)
    .sort((a, b) => a.rank - b.rank || b.opened - a.opened || a.app.name.localeCompare(b.app.name))
    .map(result => result.app)

  // Exclusive closes the panel right away
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  panelWidth: 420
  atTop: true
  onOpenChanged: {
    if (open) {
      input.text = "";
      selectFirst();
      input.forceActiveFocus();
    }
  }

  function selectFirst() {
    list.currentIndex = 0;
    list.positionViewAtBeginning();
  }

  function normalize(text) {
    return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  }

  // 0 is the best match, 4 is none
  function rank(app) {
    const name = normalize(app.name);

    if (name.startsWith(search)) {
      return 0;
    }

    if (name.split(/[\s-]+/).some(word => word.startsWith(search))) {
      return 1;
    }

    if (name.includes(search)) {
      return 2;
    }

    // like "browser" for zen
    return [app.genericName, ...app.keywords].some(text => normalize(text).startsWith(search)) ? 3 : 4;
  }

  function launch(app) {
    if (!app) {
      return;
    }

    // execute() doesn't open a terminal
    if (app.runInTerminal) {
      Quickshell.execDetached({
        command: ["kitty", ...app.command],
        workingDirectory: app.workingDirectory
      });
    } else {
      app.execute();
    }

    usage.counts = Object.assign({}, usage.counts, {
      [app.id]: (usage.counts[app.id] ?? 0) + 1
    });
    usageFile.writeAdapter();
    open = false;
  }

  IpcHandler {
    target: "launcher"

    function toggle(): void {
      root.open = !root.open;
    }
  }

  FileView {
    id: usageFile

    path: Quickshell.statePath("launcher.json")
    printErrors: false // it doesn't exist until you open the first app

    JsonAdapter {
      id: usage
      property var counts: ({})
    }
  }

  Rectangle {
    width: parent.width
    height: 40
    radius: 8
    color: Qt.alpha(Colors.surfaceText, 0.1)

    Icon {
      id: searchIcon

      anchors.verticalCenter: parent.verticalCenter
      x: 12
      name: "magnifying-glass"
      opacity: 0.6
    }

    TextInput {
      id: input

      anchors {
        top: parent.top
        bottom: parent.bottom
        left: searchIcon.right
        leftMargin: 10
        right: parent.right
        rightMargin: 12
      }
      verticalAlignment: TextInput.AlignVCenter
      clip: true
      color: Colors.surfaceText
      selectionColor: Colors.primary
      selectedTextColor: Colors.surface
      font.family: "Fira Code"
      // callLater, the selection moves with its row when the list changes
      onTextChanged: Qt.callLater(root.selectFirst)
      onAccepted: root.launch(root.results[list.currentIndex])
      Keys.onUpPressed: list.decrementCurrentIndex()
      Keys.onDownPressed: list.incrementCurrentIndex()
      Keys.onEscapePressed: root.open = false

      StyledText {
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text === ""
        text: "Search apps"
        opacity: 0.5
      }
    }
  }

  ListView {
    id: list

    width: parent.width
    height: 8 * 40
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: 0

    model: ScriptModel {
      values: root.results
    }

    delegate: Rectangle {
      id: appRow

      required property int index
      required property DesktopEntry modelData

      width: ListView.view.width
      height: 40
      radius: 8
      color: Qt.alpha(Colors.surfaceText, ListView.isCurrentItem ? 0.12 : 0)

      AppIcon {
        id: appIcon

        anchors.verticalCenter: parent.verticalCenter
        x: 8
        width: 24
        height: 24
        name: appRow.modelData?.name ?? ""
        icon: appRow.modelData?.icon ?? ""
      }

      StyledText {
        anchors {
          left: appIcon.right
          leftMargin: 12
          right: parent.right
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: appRow.modelData?.name ?? ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // not when the list moves under the mouse
        onPositionChanged: list.currentIndex = appRow.index
        onClicked: root.launch(appRow.modelData)
      }
    }

    StyledText {
      anchors.centerIn: parent
      visible: list.count === 0
      text: "No apps found"
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }
  }
}
