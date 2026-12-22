import QtQuick

// localsend's logo, in two parts so the ring can turn around the dot
Item {
  id: root

  property int size: 18
  property color color
  property bool active: false
  property bool busy: false // keeps turning

  property real kick: 0 // the turns from switching it, in degrees
  property real spin: 0 // the ones from being busy

  implicitWidth: size
  implicitHeight: size

  onActiveChanged: {
    turnOn.stop();
    turnOff.stop();
    (active ? turnOn : turnOff).start();
  }

  // winds up a bit, then the ring bursts out of the dot
  ParallelAnimation {
    id: turnOn

    SequentialAnimation {
      NumberAnimation {
        target: root
        property: "kick"
        to: -50
        duration: 180
        easing.type: Easing.OutQuad
      }

      NumberAnimation {
        target: root
        property: "kick"
        to: 720
        duration: 1000
        easing.type: Easing.OutQuart
      }

      PropertyAction {
        target: root
        property: "kick"
        value: 0 // looks the same
      }
    }

    SequentialAnimation {
      NumberAnimation {
        target: ring
        property: "scale"
        to: 0.4
        duration: 180
        easing.type: Easing.InQuad
      }

      ParallelAnimation {
        NumberAnimation {
          target: ring
          property: "scale"
          to: 1
          duration: 600
          easing.type: Easing.OutBack
          easing.overshoot: 3
        }

        NumberAnimation {
          target: ring
          property: "opacity"
          to: 1
          duration: 100
        }
      }
    }

    SequentialAnimation {
      NumberAnimation {
        target: dot
        property: "scale"
        to: 0.5
        duration: 180
        easing.type: Easing.InQuad
      }

      NumberAnimation {
        target: dot
        property: "scale"
        to: 1
        duration: 700
        easing.type: Easing.OutElastic
      }
    }
  }

  // spins the other way while the dot swallows the ring, then it comes back slowly
  SequentialAnimation {
    id: turnOff

    ParallelAnimation {
      NumberAnimation {
        target: root
        property: "kick"
        to: -270
        duration: 450
        easing.type: Easing.InCubic
      }

      NumberAnimation {
        target: ring
        property: "scale"
        to: 0.4
        duration: 450
        easing.type: Easing.InBack
      }

      SequentialAnimation {
        PauseAnimation {
          duration: 300
        }

        NumberAnimation {
          target: ring
          property: "opacity"
          to: 0
          duration: 150
        }
      }
    }

    // gulp
    NumberAnimation {
      target: dot
      property: "scale"
      to: 1.35
      duration: 90
      easing.type: Easing.OutQuad
    }

    ParallelAnimation {
      NumberAnimation {
        target: dot
        property: "scale"
        to: 1
        duration: 350
        easing.type: Easing.OutBack
      }

      NumberAnimation {
        target: root
        property: "kick"
        to: -360
        duration: 500
        easing.type: Easing.OutCubic
      }

      NumberAnimation {
        target: ring
        property: "scale"
        to: 1
        duration: 500
        easing.type: Easing.OutCubic
      }

      NumberAnimation {
        target: ring
        property: "opacity"
        to: 1
        duration: 400
      }
    }

    PropertyAction {
      target: root
      property: "kick"
      value: 0
    }
  }

  NumberAnimation {
    target: root
    property: "spin"
    running: root.busy && root.visible
    loops: Animation.Infinite
    alwaysRunToEnd: true // or it jumps back
    from: 0
    to: 360
    duration: 1600
  }

  Icon {
    id: ring

    anchors.fill: parent
    size: root.size
    name: "localsend-ring"
    color: root.color
    rotation: root.kick + root.spin
  }

  Icon {
    id: dot

    anchors.fill: parent
    size: root.size
    name: "localsend-dot"
    color: root.color
  }
}
