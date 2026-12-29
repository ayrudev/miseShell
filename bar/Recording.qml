import QtQuick
import qs.services
import qs.widgets

Item {
  id: root

  property bool quiet: false

  visible: appear.value > 0
  scale: appear.value
  opacity: Math.min(1, appear.value)
  implicitWidth: content.width
  implicitHeight: 22

  Appear {
    id: appear
    shown: Recorder.active
  }

  HoverBackground {
    area: mouseArea
  }

  Row {
    id: content

    anchors.verticalCenter: parent.verticalCenter
    spacing: 8

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: 10
      height: 10
      radius: 5
      color: Colors.error
    }

    StyledText {
      anchors.verticalCenter: parent.verticalCenter
      topPadding: 2 // same as the clock
      text: Recorder.time
    }
  }

  Tooltip {
    text: "Stop recording"
    hovered: mouseArea.containsMouse && !root.quiet && appear.shown
  }

  MouseArea {
    id: mouseArea

    anchors {
      fill: parent
      leftMargin: -6
      rightMargin: -6
      topMargin: -2
      bottomMargin: -2
    }
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: Recorder.stop()
  }
}
