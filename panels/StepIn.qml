import QtQuick

// moves one row of a panel into place, a bit later than the row before it
QtObject {
  id: root

  required property Item modelData
  required property int index
  property int step: 0
  property real progress: 1

  readonly property Translate shift: Translate {
    y: 18 * (1 - root.progress)
  }

  readonly property SequentialAnimation animation: SequentialAnimation {
    PauseAnimation {
      duration: 60 + 35 * root.step
    }

    NumberAnimation {
      target: root
      property: "progress"
      to: 1
      duration: 220
      easing.type: Easing.OutCubic
    }
  }

  function start(step) {
    root.step = step;
    progress = 0;
    animation.restart();
  }

  onProgressChanged: modelData.opacity = progress
  Component.onCompleted: modelData.transform = [shift]
  Component.onDestruction: {
    if (modelData) {
      modelData.opacity = 1;
    }
  }
}
