import QtQuick

// icons in the bar pop in and shrink away: visible: appear.value > 0, scale: appear.value
QtObject {
  id: root

  required property bool shown
  property real value: shown ? 1 : 0

  Behavior on value {
    id: change

    NumberAnimation {
      duration: change.targetValue === 1 ? 400 : 200
      easing.type: change.targetValue === 1 ? Easing.OutBack : Easing.InCubic
      easing.overshoot: 2.5
    }
  }
}
