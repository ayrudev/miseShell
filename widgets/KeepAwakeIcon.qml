import QtQuick

// phosphor's coffee cup in two parts, it's hot while it's on
Item {
  id: root

  property int size: 18
  property color color
  property bool active: false

  property real heat: active ? 1 : 0

  implicitWidth: size
  implicitHeight: size

  Behavior on heat {
    NumberAnimation {
      duration: root.active ? 700 : 350
      easing.type: root.active ? Easing.OutCubic : Easing.InCubic
    }
  }

  onActiveChanged: {
    pour.stop();
    sip.stop();
    (active ? pour : sip).start();
  }

  component Move: NumberAnimation {
    target: cup
    easing.type: Easing.OutQuad
  }

  // someone put it down
  ParallelAnimation {
    id: pour

    SequentialAnimation {
      Move {
        property: "scale"
        to: 1.25
        duration: 130
      }
      Move {
        property: "scale"
        to: 1
        duration: 450
        easing.type: Easing.OutBack
        easing.overshoot: 3
      }
    }

    // it can still be tipped
    Move {
      property: "rotation"
      to: 0
      duration: 250
    }
  }

  // and drinks it
  ParallelAnimation {
    id: sip

    SequentialAnimation {
      Move {
        property: "rotation"
        to: -35
        duration: 220
      }
      PauseAnimation {
        duration: 120
      }
      Move {
        property: "rotation"
        to: 0
        duration: 400
        easing.type: Easing.OutBack
        easing.overshoot: 2
      }
    }

    Move {
      property: "scale"
      to: 1
      duration: 200
    }
  }

  // rises when it gets hot, and keeps going up when it's gone
  Icon {
    width: root.size
    height: root.size
    y: (root.active ? 1 : -1) * root.size / 4 * (1 - root.heat)
    size: root.size
    name: "coffee-steam"
    color: root.color
    opacity: root.heat
  }

  Icon {
    id: cup

    anchors.fill: parent
    transformOrigin: Item.Bottom
    size: root.size
    name: "coffee-cup"
    color: root.color
  }
}
