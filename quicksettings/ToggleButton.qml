import QtQuick
import qs.services
import qs.widgets

Rectangle {
  id: root

  property string icon: ""
  property Component customIcon: null // instead of icon, for one that moves
  required property string text
  property string detail: "" // smaller, below the text
  property bool checked: false
  property bool hasPage: false
  readonly property color contentColor: checked ? Colors.surface : Colors.surfaceText

  signal clicked
  signal arrowClicked

  height: 40
  radius: 5
  scale: press.value
  color: checked ? Colors.primary : Qt.alpha(Colors.surfaceText, mouseArea.containsMouse ? 0.2 : 0.1)

  PressScale {
    id: press
    area: mouseArea
  }

  Icon {
    id: iconImage

    anchors {
      left: parent.left
      leftMargin: 12
      verticalCenter: parent.verticalCenter
    }
    name: root.icon
    size: 18
    color: root.contentColor

    Loader {
      anchors.fill: parent
      sourceComponent: root.customIcon
    }
  }

  Column {
    anchors {
      left: iconImage.right
      leftMargin: 10
      right: root.hasPage ? arrow.left : parent.right
      rightMargin: 4
      verticalCenter: parent.verticalCenter
    }

    StyledText {
      width: parent.width
      text: root.text
      elide: Text.ElideRight
      color: root.contentColor
    }

    StyledText {
      width: parent.width
      visible: text !== ""
      text: root.detail
      textFormat: Text.PlainText // networks and devices choose their own names
      elide: Text.ElideRight
      font.pixelSize: 10
      color: root.contentColor
      opacity: 0.7
    }
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    anchors.margins: pressed ? -4 : 0
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  MouseArea {
    id: arrow

    visible: root.hasPage
    anchors.right: parent.right
    width: 30
    height: parent.height
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.arrowClicked()

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: 1
      height: 18
      color: Qt.alpha(root.contentColor, 0.3)
    }

    Icon {
      anchors.centerIn: parent
      name: "caret-right"
      size: 14
      color: root.contentColor
      opacity: arrow.containsMouse ? 1 : 0.7
    }
  }
}
