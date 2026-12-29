import QtQuick
import qs.services

Rectangle {
  id: root

  property string icon: ""
  property Component customIcon: null // instead of icon, for one that moves
  property bool selected: false
  property color selectedColor: Colors.primary
  property string tooltip: ""
  property alias tooltipBelow: tip.below // for the panels at the top

  signal clicked

  height: 32
  radius: 5
  scale: press.value
  opacity: enabled ? 1 : 0.4
  color: selected ? selectedColor : Qt.alpha(Colors.surfaceText, mouseArea.containsMouse && enabled ? 0.2 : 0.1)

  PressScale {
    id: press
    area: mouseArea
  }

  Icon {
    anchors.centerIn: parent
    name: root.icon
    size: 18
    color: root.selected ? Colors.surface : Colors.surfaceText

    Loader {
      anchors.fill: parent
      sourceComponent: root.customIcon
    }
  }

  Tooltip {
    id: tip
    text: root.tooltip
    hovered: root.tooltip !== "" && mouseArea.containsMouse
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    anchors.margins: pressed ? -4 : 0
    hoverEnabled: true
    cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor // it keeps the hand while disabled
    onClicked: root.clicked()
  }
}
