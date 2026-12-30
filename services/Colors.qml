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

  // only when they change later
  property bool ready: false

  component Fade: ColorAnimation {
    duration: 500
    easing.type: Easing.OutCubic
  }

  Behavior on surface {
    enabled: root.ready
    Fade {}
  }

  Behavior on surfaceText {
    enabled: root.ready
    Fade {}
  }

  Behavior on primary {
    enabled: root.ready
    Fade {}
  }

  Behavior on error {
    enabled: root.ready
    Fade {}
  }

  FileView {
    id: view

    path: Quickshell.shellPath("colors.json")
    blockLoading: true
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

  // blockLoading only waits when something reads the text. without this, everything starts
  // with the colors from above, and then fades
  Component.onCompleted: {
    view.waitForJob();
    ready = true;
  }
}
