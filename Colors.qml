// keep the pragma on its own line, or it doesn't work
pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// matugen writes colors.json. it was a qml file before, but that reloaded the whole bar
Singleton {
  id: root

  property color surface: file.surface
  // not onSurface, qml thinks on... is a signal handler
  property color surfaceText: file.surfaceText
  property color primary: file.primary
  property color error: file.error
  readonly property bool dark: Qt.color(file.surface).hslLightness < 0.5

  component Fade: ColorAnimation {
    duration: 500
    easing.type: Easing.OutCubic
  }

  Behavior on surface {
    Fade {}
  }

  Behavior on surfaceText {
    Fade {}
  }

  Behavior on primary {
    Fade {}
  }

  Behavior on error {
    Fade {}
  }

  FileView {
    id: view

    path: Quickshell.shellPath("colors.json")
    blockLoading: true // so it doesn't start with the wrong colors
    watchChanges: true
    onFileChanged: reloadTimer.restart()

    // until matugen runs once
    JsonAdapter {
      id: file

      property string surface: "#101418"
      property string surfaceText: "#e0e2e8"
      property string primary: "#9ccafd"
      property string error: "#ffb4ab"
    }
  }

  // matugen might still be writing
  Timer {
    id: reloadTimer
    interval: 50
    onTriggered: view.reload()
  }
}
