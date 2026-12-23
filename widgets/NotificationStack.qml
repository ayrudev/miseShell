import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import qs.services

// everything from the same sender, on top of each other until the mouse is over it
Item {
  id: root

  required property string group // see groupOf() in Notifications
  required property var notifications // the ones to look in
  required property bool listHovered
  property bool inPopup: false // false: in the panel, where they stay
  property int maxCards: 50

  readonly property var current: notifications.filter(notification => Notifications.groupOf(notification) === group).reverse() // newest first
  property var shown: [] // the last ones, or it would be empty while it leaves
  readonly property Notification newest: shown[0] ?? null
  readonly property string appName: cards.count > 0 ? cards.itemAt(0)?.appName ?? "" : ""

  readonly property int gap: 6
  readonly property int peek: 6 // how much you see of the ones behind
  property bool expanded: false
  property real spread: expanded ? 1 : 0
  readonly property bool moving: spreadAnimation.running

  Behavior on spread {
    NumberAnimation {
      id: spreadAnimation
      duration: 200
      easing.type: Easing.OutCubic
    }
  }

  readonly property real frontHeight: heightBefore(1) - gap
  height: mix(frontHeight + Math.min(cards.count - 1, 2) * peek, heightBefore(cards.count) - gap)

  function mix(closed, open) {
    return closed + (open - closed) * spread;
  }

  // of the first cards, with the gaps
  function heightBefore(count) {
    let height = 0;

    for (let i = 0; i < Math.min(count, cards.count); i++) {
      height += (cards.itemAt(i)?.implicitHeight ?? 0) + gap;
    }

    return height;
  }

  onCurrentChanged: {
    if (current.length > 0 && !Notifications.dismissing) {
      shown = current;
    }
  }

  // closing it as soon as the mouse is over the next one would move that one away
  onListHoveredChanged: {
    if (!listHovered) {
      expanded = false;
    }
  }

  HoverHandler {
    onHoveredChanged: {
      if (hovered) {
        root.expanded = true;
      }
    }
  }

  // critical ones and timeout 0 stay
  Timer {
    id: timer

    readonly property real timeout: root.newest?.expireTimeout ?? -1 // -1: the app doesn't mind
    readonly property bool critical: root.shown.some(notification => notification?.urgency === NotificationUrgency.Critical)

    interval: timeout > 0 ? timeout : 5000
    running: root.inPopup && !root.listHovered && !critical && timeout !== 0
    onTriggered: root.current.forEach(notification => Notifications.hidePopup(notification))
  }

  function restartTimer() {
    if (timer.running) {
      timer.restart();
    }
  }

  onNewestChanged: restartTimer()

  // apps can update one that's already showing
  Connections {
    target: root.newest

    function onBodyChanged() {
      root.restartTimer();
    }
  }

  Repeater {
    id: cards

    model: ScriptModel {
      values: root.shown.slice(0, root.maxCards)
    }

    NotificationCard {
      id: card

      required property int index
      property real depth: Math.min(index, 3) // the third one behind is hidden
      property real place: root.heightBefore(index) // when it's open

      Behavior on depth {
        NumberAnimation {
          duration: 200
          easing.type: Easing.OutCubic
        }
      }

      Behavior on place {
        enabled: root.expanded

        NumberAnimation {
          duration: 200
          easing.type: Easing.OutCubic
        }
      }

      z: -index
      x: root.mix(depth * 8, 0)
      y: root.mix(Math.min(depth, 2) * root.peek, place)
      width: root.width - 2 * x
      height: root.mix(root.frontHeight, implicitHeight)
      opacity: root.mix(Math.min(1, 3 - depth), 1)
      behind: root.mix(Math.min(1, depth), 0)
      inPopup: root.inPopup
      alone: root.shown.length === 1
    }
  }
}
