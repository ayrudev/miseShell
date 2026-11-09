import QtQuick

BarPanel {
  id: root

  panelWidth: 280
  atRight: true

  component SliderRow: Item {
    id: sliderRow

    required property string icon
    required property real value
    required property string label

    property color iconColor: Colors.surfaceText
    property bool clickable: false

    signal moved(real newValue)
    signal iconClicked

    width: parent.width
    height: 28

    StyledText {
      id: iconText

      anchors {
        left: parent.left
        verticalCenter: parent.verticalCenter
      }
      width: 20
      horizontalAlignment: Text.AlignHCenter
      text: sliderRow.icon
      font.family: "FiraCode Nerd Font Propo"
      font.pixelSize: 18
      color: sliderRow.iconColor

      MouseArea {
        anchors.fill: parent
        anchors.margins: -4 // a bit bigger than the icon, so it's easy to hit
        enabled: sliderRow.clickable
        cursorShape: Qt.PointingHandCursor
        onClicked: sliderRow.iconClicked()
      }
    }

    LevelSlider {
      anchors {
        left: iconText.right
        leftMargin: 14
        right: labelText.left
        rightMargin: 8
        verticalCenter: parent.verticalCenter
      }
      value: sliderRow.value
      onMoved: newValue => sliderRow.moved(newValue)
    }

    StyledText {
      id: labelText

      anchors {
        right: parent.right
        verticalCenter: parent.verticalCenter
      }
      width: 44 // fixed, so the slider doesn't resize with the text
      horizontalAlignment: Text.AlignRight
      text: sliderRow.label
    }
  }

  SliderRow {
    visible: Brightness.available
    icon: "\u{f0599}" // sun
    value: Brightness.value
    label: `${Math.round(value * 100)}%`
    onMoved: newValue => Brightness.set(newValue)
  }
}
