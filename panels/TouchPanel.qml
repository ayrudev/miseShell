import Quickshell.Wayland
import QtQuick
import qs.services
import qs.widgets

BarPanel {
  id: root

  readonly property bool waiting: YubiKey.waiting

  panelWidth: 380
  atTop: true
  modal: true
  asks: true
  WlrLayershell.layer: WlrLayer.Overlay // over fullscreen windows too

  onWaitingChanged: {
    if (waiting) {
      timer.start();
    } else {
      timer.stop();
      open = false;
    }
  }

  // signing takes a moment without a touch too
  Timer {
    id: timer
    interval: 400
    onTriggered: root.open = true
  }

  Row {
    width: parent.width
    spacing: 12

    Icon {
      id: icon

      name: "hand-tap"
      size: 24
      color: Colors.primary

      SequentialAnimation on opacity {
        running: root.open
        loops: Animation.Infinite
        alwaysRunToEnd: true

        NumberAnimation {
          to: 0.3
          duration: 600
          easing.type: Easing.InOutSine
        }

        NumberAnimation {
          to: 1
          duration: 600
          easing.type: Easing.InOutSine
        }
      }
    }

    Column {
      width: parent.width - icon.width - parent.spacing
      spacing: 6

      StyledText {
        text: "Touch your YubiKey"
        font.pixelSize: 16
        font.bold: true
      }

      StyledText {
        visible: text !== ""
        width: parent.width
        text: YubiKey.reason
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        opacity: 0.6
      }
    }
  }
}
