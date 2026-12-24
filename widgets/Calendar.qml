import QtQuick
import qs.services

Column {
  id: root

  required property date today

  property int monthOffset: 0 // 0 is this month, -1 the last one, 1 the next
  readonly property date firstDay: new Date(today.getFullYear(), today.getMonth() + monthOffset, 1)
  readonly property int cellSize: 36

  width: 7 * cellSize
  spacing: 8

  component Arrow: Item {
    id: arrow

    required property string icon

    signal clicked

    width: root.cellSize
    height: root.cellSize

    HoverBackground {
      area: arrowArea
    }

    Icon {
      anchors.centerIn: parent
      name: arrow.icon
    }

    MouseArea {
      id: arrowArea

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: arrow.clicked()
    }
  }

  Item {
    width: parent.width
    height: root.cellSize

    Arrow {
      anchors.left: parent.left
      icon: "caret-left"
      onClicked: root.monthOffset--
    }

    StyledText {
      anchors.centerIn: parent
      text: Qt.formatDate(root.firstDay, "MMMM yyyy")

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.monthOffset = 0
      }
    }

    Arrow {
      anchors.right: parent.right
      icon: "caret-right"
      onClicked: root.monthOffset++
    }
  }

  Grid {
    columns: 7

    Repeater {
      model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]

      StyledText {
        required property string modelData

        width: root.cellSize
        height: root.cellSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: modelData
        color: Qt.alpha(Colors.surfaceText, 0.6)
      }
    }

    // always 6 weeks, so it keeps its size
    Repeater {
      model: 42

      Rectangle {
        id: cell

        required property int index
        // days like 0 or 32 roll over by themselves
        readonly property date day: new Date(root.firstDay.getFullYear(), root.firstDay.getMonth(), 1 - root.firstDay.getDay() + index)
        readonly property bool isToday: day.toDateString() === root.today.toDateString()
        readonly property bool inMonth: day.getMonth() === root.firstDay.getMonth()

        width: root.cellSize
        height: root.cellSize
        radius: width / 2
        color: isToday ? Colors.primary : "transparent"

        StyledText {
          anchors.centerIn: parent
          text: cell.day.getDate()
          color: cell.isToday ? Colors.surface : Qt.alpha(Colors.surfaceText, cell.inMonth ? 1 : 0.3)
        }
      }
    }
  }
}
