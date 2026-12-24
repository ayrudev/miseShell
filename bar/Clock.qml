import Quickshell
import QtQuick
import qs.widgets

StyledText {
  id: root

  readonly property date date: clock.date

  signal clicked

  text: Qt.formatDateTime(date, "hh:mm")
  topPadding: 2 // numbers have nothing below the line, so they look too high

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
      topMargin: -4
      bottomMargin: -4
    }
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
