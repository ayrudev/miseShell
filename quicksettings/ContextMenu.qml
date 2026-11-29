import QtQuick
import qs.services

// put MenuEntry inside and call openAt()
Item {
  id: root

  default property alias entries: column.data

  visible: false
  z: 1 // above the rest of the page

  function openAt(item, x, y) {
    const point = item.mapToItem(root, x, y);
    box.x = Math.max(0, Math.min(root.width - box.width, point.x));
    box.y = Math.max(0, Math.min(root.height - box.height, point.y));
    visible = true;
  }

  function close() {
    visible = false;
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.AllButtons
    onPressed: root.close()
    onWheel: root.close()
  }

  Rectangle {
    id: box

    width: 168
    height: column.height + 8
    radius: 8
    color: Qt.tint(Colors.surface, Qt.alpha(Colors.surfaceText, 0.1))
    border.width: 1
    border.color: Qt.alpha(Colors.surfaceText, 0.2)

    // don't close when clicking between entries
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
    }

    Column {
      id: column

      x: 4
      y: 4
      width: parent.width - 8
    }
  }
}
