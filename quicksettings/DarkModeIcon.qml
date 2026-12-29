import QtQuick
import qs.widgets

// the dark half goes to the other side, like day and night
Icon {
  id: root

  property bool dark: false

  size: 18
  name: "circle-half"
  rotation: dark ? 180 : 0

  Behavior on rotation {
    SequentialAnimation {
      // winds up a bit first
      NumberAnimation {
        target: root
        property: "scale"
        to: 0.8
        duration: 120
        easing.type: Easing.OutQuad
      }

      ParallelAnimation {
        NumberAnimation {
          duration: 650
          easing.type: Easing.OutBack
          easing.overshoot: 2
        }

        NumberAnimation {
          target: root
          property: "scale"
          to: 1
          duration: 450
          easing.type: Easing.OutBack
          easing.overshoot: 3
        }
      }
    }
  }
}
