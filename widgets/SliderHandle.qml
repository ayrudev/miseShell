import QtQuick
import qs.services

// a small upright bar, a bit taller under the mouse
Rectangle {
  property bool grabbed: false
  readonly property int gap: 6 // from its middle to the line

  width: 5
  height: grabbed ? 24 : 18
  radius: width / 2
  color: Colors.primary

  Behavior on height {
    NumberAnimation {
      duration: 120
      easing.type: Easing.OutCubic
    }
  }
}
