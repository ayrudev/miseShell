import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  readonly property var results: DesktopEntries.applications.values
    .map(app => ({ app: app, rank: rank(app), opened: usage.counts[app.id] ?? 0 }))
    .filter(result => result.rank < 4)
    .sort((a, b) => a.rank - b.rank || b.opened - a.opened || a.app.name.localeCompare(b.app.name))
    .map(result => result.app)

  // Exclusive closes the panel right away
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  panelWidth: 520
  atTop: true
  onOpenChanged: {
    if (open) {
      input.text = "";
      selectFirst();
      input.focusInput();
    }
  }

  function selectFirst() {
    list.currentIndex = 0;
    list.positionViewAtBeginning();
  }

  // 0 is the best match, 4 is none
  function rank(app) {
    const search = input.search;
    const name = input.normalize(app.name);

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
    return [app.genericName, ...app.keywords].some(text => input.normalize(text).startsWith(search)) ? 3 : 4;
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

  SearchField {
    id: input

    width: parent.width
    placeholder: "Search apps"
    // callLater, the selection moves with its row when the list changes
    onTextChanged: Qt.callLater(root.selectFirst)
    onAccepted: root.launch(root.results[list.currentIndex])
    onUp: list.decrementCurrentIndex()
    onDown: list.incrementCurrentIndex()
    onCancelled: root.open = false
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
        x: 10
        width: 28
        height: 28
        name: appRow.modelData?.name ?? ""
        icon: appRow.modelData?.icon ?? ""
      }

      StyledText {
        anchors {
          left: appIcon.right
          leftMargin: 12
          right: parent.right
          rightMargin: 12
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
