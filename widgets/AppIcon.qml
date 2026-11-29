import Quickshell
import Quickshell.Widgets
import QtQuick
import qs.services

Item {
  id: root

  required property string name
  required property string icon
  readonly property string source: icon ? Quickshell.iconPath(icon, true) : "" // true: empty if not found

  width: 28
  height: 28

  IconImage {
    anchors.fill: parent
    visible: root.source !== ""
    source: root.source
  }

  Rectangle {
    anchors.fill: parent
    visible: root.source === ""
    radius: width / 2
    color: Qt.alpha(Colors.surfaceText, 0.2)

    StyledText {
      anchors.centerIn: parent
      text: root.name.charAt(0).toUpperCase()
    }
  }
}
