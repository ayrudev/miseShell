import Quickshell
import QtQuick
import qs.widgets

StyledText {
  id: root

  readonly property date date: clock.date

  signal clicked

  text: Qt.formatDateTime(date, "hh:mm")

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  HoverBackground {
    area: mouseArea
    z: -1
  }

  MouseArea {
    id: mouseArea

    anchors {
      fill: parent
      leftMargin: -6
      rightMargin: -6
      topMargin: -5
      bottomMargin: -5
    }
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
