import QtQuick

Item {
  id: root

  required property string name
  property int size: 16
  property color color: Colors.surfaceText
  property bool connecting: false
  property bool disconnecting: false
  property bool connected: false

  property real phase: 0 // goes from 0 to 1 again and again while busy
  property bool ready: false

  implicitWidth: size
  implicitHeight: size

  Component.onCompleted: ready = true
  onConnectedChanged: {
    // not when the list just opened
    if (connected && ready) {
      bounce.restart();
    }
  }

  NumberAnimation on phase {
    running: root.visible && (root.connecting || root.disconnecting)
    from: 0
    to: 1
    duration: 1400
    loops: Animation.Infinite
  }

  Repeater {
    model: 2

    Rectangle {
      required property int index
      // half a turn behind
      readonly property real step: (root.phase + index / 2) % 1
      readonly property real spread: root.disconnecting ? 1 - step : step

      anchors.centerIn: parent
      anchors.alignWhenCentered: false // rounding to whole pixels makes it vibrate
      visible: root.connecting || root.disconnecting
      width: root.size * (1 + 0.7 * spread)
      height: width
      radius: width / 2
      color: "transparent"
      border.width: 1.5
      border.color: Colors.primary
      opacity: Math.sin(step * Math.PI) * 0.8 // fades in and out, so it never jumps
    }
  }

  Icon {
    id: icon

    anchors.centerIn: parent
    name: root.name
    size: root.size
    color: root.color
  }

  SequentialAnimation {
    id: bounce

    NumberAnimation {
      target: icon
      property: "scale"
      to: 1.35
      duration: 120
      easing.type: Easing.OutQuad
    }

    NumberAnimation {
      target: icon
      property: "scale"
      to: 1
      duration: 350
      easing.type: Easing.OutBack
    }
  }
}
