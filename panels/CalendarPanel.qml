import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  required property date today

  // only to type the city. Exclusive closes the panel right away
  WlrLayershell.keyboardFocus: open && weather.choosing ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  panelWidth: content.width + 32
  onOpenChanged: {
    if (open) {
      calendar.monthOffset = 0;
      weather.reset();
      Weather.refresh();
    }
  }

  Row {
    id: content

    spacing: 16

    Calendar {
      id: calendar
      today: root.today
    }

    Rectangle {
      width: 1
      height: calendar.height
      color: Qt.alpha(Colors.surfaceText, 0.15)
    }

    WeatherReport {
      id: weather
      height: calendar.height
    }
  }
}
