import QtQuick
import QtQuick.Effects
import qs.services

// Icon { name: "sun" } -> icons/sun.svg
Item {
  id: root

  required property string name
  property int size: 16
  property color color: Colors.surfaceText

  implicitWidth: size
  implicitHeight: size

  // svgs are black, MultiEffect colors them
  Image {
    id: image

    anchors.fill: parent
    source: root.name ? `../icons/${root.name}.svg` : ""
    sourceSize: Qt.size(root.size * Screen.devicePixelRatio, root.size * Screen.devicePixelRatio) // sharp on scaled screens
    visible: false
  }

  MultiEffect {
    anchors.fill: parent
    source: image
    brightness: 1 // black to white first, because black can't be tinted
    colorization: 1
    colorizationColor: root.color
  }
}
