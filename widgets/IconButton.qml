import QtQuick
import qs.services

Rectangle {
  id: root

  required property string icon
  property bool selected: false
  property color selectedColor: Colors.primary
  property string tooltip: ""

  signal clicked

  height: 32
  radius: 5
  opacity: enabled ? 1 : 0.4
  color: selected ? selectedColor : Qt.alpha(Colors.surfaceText, mouseArea.containsMouse && enabled ? 0.2 : 0.1)

  Icon {
    anchors.centerIn: parent
    name: root.icon
    size: 18
    color: root.selected ? Colors.surface : Colors.surfaceText
  }

  Tooltip {
    text: root.tooltip
    hovered: root.tooltip !== "" && mouseArea.containsMouse
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor // it keeps the hand while disabled
    onClicked: root.clicked()
  }
}
