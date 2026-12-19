import QtQuick
import qs.services

Rectangle {
  id: root

  required property string icon
  property bool selected: false

  signal clicked

  height: 32
  radius: 5
  color: selected ? Colors.primary : Qt.alpha(Colors.surfaceText, 0.1)

  Icon {
    anchors.centerIn: parent
    name: root.icon
    size: 18
    color: root.selected ? Colors.surface : Colors.surfaceText
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor // it keeps the hand while disabled
    onClicked: root.clicked()
  }
}
