import QtQuick

SequentialAnimation {
  id: root

  required property Item target

  NumberAnimation {
    target: root.target
    property: "scale"
    to: 1.35
    duration: 120
    easing.type: Easing.OutQuad
  }

  NumberAnimation {
    target: root.target
    property: "scale"
    to: 1
    duration: 350
    easing.type: Easing.OutBack
  }
}
