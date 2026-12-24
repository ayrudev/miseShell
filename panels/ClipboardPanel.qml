import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  readonly property var results: Clipboard.entries.filter(entry => input.normalize(entry.text).includes(input.search))
  property bool asking: false // waiting for the second click to clear everything

  // Exclusive closes the panel right away
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  panelWidth: 520
  atTop: true
  onOpenChanged: {
    asking = false;

    if (open) {
      input.text = "";
      Clipboard.refresh();
      selectFirst();
      input.focusInput();
    }
  }
  // callLater, the selection moves with its row when the list changes
  onResultsChanged: Qt.callLater(selectFirst)

  function selectFirst() {
    list.currentIndex = 0;
    list.positionViewAtBeginning();
  }

  function pick(entry) {
    if (entry) {
      Clipboard.copy(entry);
      open = false;
    }
  }

  IpcHandler {
    target: "clipboard"

    function toggle(): void {
      root.open = !root.open;
    }
  }

  Row {
    width: parent.width
    spacing: 8

    SearchField {
      id: input

      width: parent.width - clearButton.width - parent.spacing
      placeholder: "Search clipboard"
      onAccepted: root.pick(root.results[list.currentIndex])
      onUp: list.decrementCurrentIndex()
      onDown: list.incrementCurrentIndex()
      onCancelled: root.open = false
    }

    IconButton {
      id: clearButton

      width: 40
      height: 40
      radius: 8
      icon: "trash"
      enabled: Clipboard.entries.length > 0
      selected: root.asking
      color: root.asking ? Colors.error : Qt.alpha(Colors.surfaceText, 0.1)
      onClicked: {
        if (root.asking) {
          Clipboard.clear();
        }

        root.asking = !root.asking;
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
      objectProp: "id"
    }

    delegate: Rectangle {
      id: entryRow

      required property int index
      required property var modelData

      width: ListView.view.width
      height: modelData.picture ? 96 : 40
      radius: 8
      color: Qt.alpha(Colors.surfaceText, ListView.isCurrentItem ? 0.12 : 0)

      ClippingRectangle {
        id: picture

        visible: entryRow.modelData.picture !== ""
        anchors.verticalCenter: parent.verticalCenter
        x: 8
        width: visible ? 142 : 0
        height: 80
        radius: 6
        color: Qt.alpha(Colors.surfaceText, 0.1)

        Image {
          anchors.fill: parent
          source: entryRow.modelData.picture ? `file://${entryRow.modelData.picture}` : ""
          sourceSize.width: 142 * Screen.devicePixelRatio
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          cache: false // don't keep copied pictures around
        }
      }

      StyledText {
        anchors {
          left: picture.right
          leftMargin: picture.visible ? 12 : 4
          right: removeButton.left
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: entryRow.modelData.text
        textFormat: Text.PlainText // it can contain anything
        elide: Text.ElideRight
        opacity: picture.visible ? 0.6 : 1
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // not when the list moves under the mouse
        onPositionChanged: list.currentIndex = entryRow.index
        onClicked: root.pick(entryRow.modelData)
      }

      Icon {
        id: removeButton

        anchors {
          right: parent.right
          rightMargin: 12
          verticalCenter: parent.verticalCenter
        }
        visible: entryRow.ListView.isCurrentItem
        name: "x-circle"
        opacity: 0.6

        MouseArea {
          anchors.fill: parent
          anchors.margins: -8 // a bit bigger than the icon, so it's easy to hit
          cursorShape: Qt.PointingHandCursor
          onClicked: Clipboard.remove(entryRow.modelData)
        }
      }
    }

    StyledText {
      anchors.centerIn: parent
      visible: list.count === 0
      text: !Clipboard.installed ? "Install cliphist to use this" : input.search ? "Nothing found" : "Nothing copied yet"
      color: Qt.alpha(Colors.surfaceText, 0.6)
    }
  }
}
