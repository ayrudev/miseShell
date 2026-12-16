import QtQuick
import qs.widgets

BarPanel {
  id: root

  required property date today

  panelWidth: calendar.width + 32
  onOpenChanged: {
    if (open) {
      calendar.monthOffset = 0;
    }
  }

  Calendar {
    id: calendar
    today: root.today
  }
}
