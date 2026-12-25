import QtQuick

// the rows move to their new place while you type
ListView {
  id: root

  property bool animated: true

  clip: true
  boundsBehavior: Flickable.StopAtBounds
  highlightMoveDuration: 0

  add: Transition {
    enabled: root.animated

    NumberAnimation {
      property: "opacity"
      from: 0
      to: 1
      duration: 180
    }
  }

  remove: Transition {
    enabled: root.animated

    NumberAnimation {
      property: "opacity"
      to: 0
      duration: 120
    }
  }

  displaced: Transition {
    enabled: root.animated

    NumberAnimation {
      property: "y"
      duration: 200
      easing.type: Easing.OutCubic
    }

    // it could still be fading in
    NumberAnimation {
      property: "opacity"
      to: 1
      duration: 120
    }
  }

  move: displaced

  Selection {
    view: root
    animated: root.animated
  }
}
