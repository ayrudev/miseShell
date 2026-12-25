import QtQuick

// each letter rolls up when it changes, for the clocks
Row {
  id: root

  required property string text
  property int fontSize: 12
  property bool bold: false

  Repeater {
    model: root.text.length

    Item {
      id: letter

      required property int index
      readonly property string current: root.text[index] ?? ""
      property string shown: ""
      property string old: ""
      property real progress: 1

      implicitWidth: label.implicitWidth
      implicitHeight: label.implicitHeight
      clip: roll.running

      Component.onCompleted: shown = current
      onCurrentChanged: {
        // not the first time
        if (shown) {
          old = shown;
          shown = current;
          roll.restart();
        }
      }

      NumberAnimation {
        id: roll
        target: letter
        property: "progress"
        from: 0
        to: 1
        duration: 350
        easing.type: Easing.OutCubic
      }

      StyledText {
        visible: roll.running
        y: -letter.height * letter.progress
        opacity: 1 - letter.progress
        text: letter.old
        font.pixelSize: root.fontSize
        font.bold: root.bold
      }

      StyledText {
        id: label
        y: letter.height * (1 - letter.progress)
        opacity: letter.progress
        text: letter.shown
        font.pixelSize: root.fontSize
        font.bold: root.bold
      }
    }
  }
}
