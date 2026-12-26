import Quickshell
import QtQuick
import qs.services

// one stack per sender. not a ListView, it leaves old ones behind when a lot changes at once
Item {
  id: root

  required property var groups // in order, see groupOf() in Notifications
  required property var notifications
  required property bool hovered
  property bool inPopup: false // false: in the panel, with the apps' names above their stacks
  property int maxCards: 50

  readonly property int spacing: 8
  property var entries: [] // the groups in any order, and the ones that are leaving

  readonly property bool moving: {
    for (let i = 0; i < repeater.count; i++) {
      if (repeater.itemAt(i)?.moving) {
        return true;
      }
    }

    return false;
  }

  height: Math.max(0, heightBefore(groups.length) - spacing)

  // of the first groups, with the gaps
  function heightBefore(count) {
    let height = 0;

    for (const group of groups.slice(0, count)) {
      const entry = repeater.count > 0 ? repeater.itemAt(entries.indexOf(group)) : null;
      height += (entry?.height ?? 0) + spacing;
    }

    return height;
  }

  function appOf(group) {
    return group ? JSON.parse(group)[0] : null;
  }

  onGroupsChanged: entries = [...new Set([...entries, ...groups])]

  Repeater {
    id: repeater

    model: ScriptModel {
      values: root.entries
    }

    Item {
      id: entry

      required property string modelData

      readonly property int position: root.groups.indexOf(modelData) // -1: it's leaving
      readonly property string app: root.appOf(modelData)
      readonly property alias moving: stack.moving
      property bool first: false // of its app
      property real place: 0
      property real offset: 0 // from its place, so it can slide there
      property real lastPlace: 0
      property bool placed: false
      property real away: 1

      Binding on first {
        when: entry.position >= 0
        value: !root.inPopup && root.appOf(root.groups[entry.position - 1]) !== entry.app
        restoreMode: Binding.RestoreNone
      }

      Binding on place {
        when: entry.position >= 0
        value: root.heightBefore(entry.position)
        restoreMode: Binding.RestoreNone
      }

      onPlaceChanged: {
        // when a stack is opening it already moves smoothly
        if (placed && !root.moving) {
          offset += lastPlace - place;
          slide.restart();
        }

        lastPlace = place;
      }

      onPositionChanged: {
        if (placed) {
          move.go();
        }
      }

      Component.onCompleted: {
        move.go();
        Qt.callLater(() => placed = true);
      }

      y: place + offset
      width: root.width
      height: stack.y + stack.height
      opacity: 1 - away
      transform: Translate {
        x: entry.away * entry.width
      }

      NumberAnimation {
        id: slide
        target: entry
        property: "offset"
        to: 0
        duration: 250
        easing.type: Easing.OutCubic
      }

      // in or out
      NumberAnimation {
        id: move

        // not a binding, that one can be late. browsers replace a notification by closing it
        // and sending a new one right after, and then the new one went away too
        function go() {
          to = entry.position >= 0 ? 0 : 1;
          restart();
        }

        target: entry
        property: "away"
        duration: 250
        easing.type: Easing.OutCubic
        onFinished: {
          if (entry.position < 0) {
            root.entries = root.entries.filter(group => group !== entry.modelData);
          }
        }
      }

      Item {
        visible: entry.first
        width: parent.width
        height: 20

        StyledText {
          anchors {
            left: parent.left
            leftMargin: 2
            right: clearButton.left
            verticalCenter: parent.verticalCenter
          }
          text: stack.appName
          textFormat: Text.PlainText
          color: Qt.alpha(Colors.surfaceText, 0.6)
          elide: Text.ElideRight
        }

        Icon {
          id: clearButton

          anchors {
            right: parent.right
            rightMargin: 8
            verticalCenter: parent.verticalCenter
          }
          name: "x-circle"
          opacity: headerHover.hovered ? 0.6 : 0

          MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: Notifications.dismiss(root.notifications.filter(notification => Notifications.appOf(notification) === entry.app))
          }
        }

        HoverHandler {
          id: headerHover
        }
      }

      NotificationStack {
        id: stack

        y: entry.first ? 26 : 0
        width: parent.width
        group: entry.modelData
        notifications: root.notifications
        listHovered: root.hovered
        inPopup: root.inPopup
        maxCards: root.maxCards
      }
    }
  }
}
