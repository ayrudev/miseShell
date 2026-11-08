import Quickshell
import QtQuick

StyledText {
  id: root

  readonly property date date: clock.date

  signal clicked

  text: Qt.formatDateTime(date, "hh:mm")

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
