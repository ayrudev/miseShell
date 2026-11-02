import Quickshell
import QtQuick

PanelWindow {
  anchors {
    top: true
    left: true
    right: true
  }

  implicitHeight: 30
  color: Colors.surface

  Text {
    anchors.centerIn: parent

    text: "hello world"
    color: Colors.surfaceText
  }
}
