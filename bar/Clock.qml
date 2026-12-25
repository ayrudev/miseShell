import Quickshell
import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  property bool quiet: false
  readonly property date date: clock.date

  signal clicked

  implicitWidth: time.width
  implicitHeight: time.height

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  HoverBackground {
    area: mouseArea
  }

  RollingText {
    id: time
    text: Qt.formatDateTime(root.date, "hh:mm")
    topPadding: 2 // numbers have nothing below the line, so they look too high
  }

  Tooltip {
    anchors.bottomMargin: 16 // the text is shorter than the volume, so go higher
    text: [Qt.formatDateTime(root.date, "dddd, d MMMM"), Weather.summary(root.date)].filter(part => part).join(" - ")
    hovered: mouseArea.containsMouse && !root.quiet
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
    onEntered: Weather.refresh()
    onClicked: root.clicked()
  }
}
