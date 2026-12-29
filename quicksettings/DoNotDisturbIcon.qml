import QtQuick
import qs.widgets

Icon {
  id: root

  property bool active: false

  size: 18
  name: "minus-circle"

  onActiveChanged: {
    shake.stop();
    nod.stop();
    rotation = 0;
    (active ? shake : nod).start();
  }

  component Turn: NumberAnimation {
    target: root
    property: "rotation"
    duration: 90
    easing.type: Easing.InOutQuad
  }

  component Grow: NumberAnimation {
    target: root
    property: "scale"
    easing.type: Easing.OutQuad
  }

  // shakes its head, "no"
  ParallelAnimation {
    id: shake

    SequentialAnimation {
      Turn {
        to: -28
      }
      Turn {
        to: 24
        duration: 130
      }
      Turn {
        to: -16
        duration: 120
      }
      Turn {
        to: 8
      }
      Turn {
        to: 0
      }
    }

    SequentialAnimation {
      Grow {
        to: 1.25
        duration: 150
      }
      Grow {
        to: 1
        duration: 370
        easing.type: Easing.OutBack
      }
    }
  }

  // breathes out
  SequentialAnimation {
    id: nod

    Grow {
      to: 0.75
      duration: 130
    }
    Grow {
      to: 1
      duration: 450
      easing.type: Easing.OutBack
      easing.overshoot: 3
    }
  }
}
