import QtQuick
import qs.services

Rectangle {
  id: root

  required property string placeholder
  property bool inGrid: false
  property alias text: input.text
  // so "calendario" finds "Calendário"
  readonly property string search: normalize(text.trim())

  signal accepted
  signal up
  signal down
  // left and right, when there's a grid below. otherwise they move the cursor
  signal previous
  signal next
  signal cancelled

  height: 40
  radius: 8
  color: Qt.alpha(Colors.surfaceText, 0.1)

  function normalize(text) {
    return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  }

  function focusInput() {
    input.forceActiveFocus();
  }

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
    font.pixelSize: 12
    onAccepted: root.accepted()
    Keys.onUpPressed: root.up()
    Keys.onDownPressed: root.down()
    Keys.onLeftPressed: event => {
      event.accepted = root.inGrid;

      if (root.inGrid) {
        root.previous();
      }
    }
    Keys.onRightPressed: event => {
      event.accepted = root.inGrid;

      if (root.inGrid) {
        root.next();
      }
    }
    onVisibleChanged: {
      if (!visible) {
        focus = false; // or it still gets esc
      }
    }
    Keys.onEscapePressed: root.cancelled()

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      visible: input.text === ""
      text: root.placeholder
      opacity: 0.5
    }
  }
}
