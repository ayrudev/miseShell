import QtQuick
import qs.services
import qs.widgets

Column {
  id: root

  required property string title
  required property var entries // a list of { id, name }

  property bool open: false
  property string asking: "" // the id of the entry waiting for a second click
  readonly property int listHeight: open ? list.height + spacing : 0

  signal forget(string id)

  width: parent.width
  spacing: 4
  onOpenChanged: asking = ""

  Item {
    width: parent.width
    height: 28

    HoverBackground {
      area: headerArea
    }

    Icon {
      id: arrow

      anchors.verticalCenter: parent.verticalCenter
      x: 6
      name: root.open ? "caret-down" : "caret-right"
    }

    StyledText {
      anchors {
        left: arrow.right
        leftMargin: 10
        verticalCenter: parent.verticalCenter
      }
      text: root.title
    }

    MouseArea {
      id: headerArea

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.open = !root.open
    }
  }

  ListView {
    id: list

    visible: root.open
    width: parent.width
    height: Math.min(4, count) * 28 // scrolls when there are more
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: root.entries

    delegate: Item {
      id: savedRow

      required property var modelData
      readonly property bool asking: root.asking === modelData.id

      width: ListView.view.width
      height: 28

      StyledText {
        anchors {
          left: parent.left
          leftMargin: 32
          right: forgetItem.left
          rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        text: savedRow.modelData.name
        textFormat: Text.PlainText
        elide: Text.ElideRight
      }

      Item {
        id: forgetItem

        anchors {
          right: parent.right
          rightMargin: 6
        }
        width: savedRow.asking ? forgetText.width : 16
        height: parent.height

        Icon {
          anchors.centerIn: parent
          visible: !savedRow.asking
          name: "trash"
          opacity: 0.6
        }

        StyledText {
          id: forgetText

          anchors.verticalCenter: parent.verticalCenter
          visible: savedRow.asking
          text: "Forget?"
          color: Colors.error
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (savedRow.asking) {
              root.forget(savedRow.modelData.id);
            } else {
              root.asking = savedRow.modelData.id;
            }
          }
        }
      }
    }
  }
}
