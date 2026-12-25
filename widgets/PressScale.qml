import QtQuick

// buttons get a bit smaller while you press them: scale: press.value
QtObject {
  id: root

  required property MouseArea area
  // 6px at most, or wide buttons shrink too much. the areas grow by 4 on each side
  // meanwhile, or clicks on the edge would get lost
  property real value: area.pressed ? 1 - 6 / Math.max(60, area.parent.width) : 1

  Behavior on value {
    id: change

    NumberAnimation {
      duration: change.targetValue < 1 ? 90 : 300
      easing.type: change.targetValue < 1 ? Easing.OutCubic : Easing.OutBack
      easing.overshoot: 3
    }
  }
}
