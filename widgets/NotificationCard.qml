import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick
import qs.services

Rectangle {
  id: root

  required property Notification modelData
  property bool inPopup: false // false: in the panel, which has the app's name above it
  property real behind: 0 // 1: behind another one, with only its edge showing
  property bool alone: true // nothing else from the same sender
  readonly property bool critical: modelData?.urgency === NotificationUrgency.Critical
  readonly property var actions: modelData?.actions ?? []
  // the action for clicking the notification itself
  readonly property NotificationAction defaultAction: actions.find(action => action.identifier === "default") ?? null
  readonly property string appName: app?.name || modelData?.appName || ""
  readonly property var app: DesktopEntries.heuristicLookup(modelData?.desktopEntry || modelData?.appName || "")

  property real swipe: 0 // how far it has been moved sideways
  readonly property int swipeDistance: 100 // how far it takes to close it
  property real leaving: 0

  // the list moves the last one out
  function close() {
    if (alone) {
      modelData?.dismiss();
    } else {
      leave.start();
    }
  }

  NumberAnimation {
    id: leave
    target: root
    property: "leaving"
    to: 1
    duration: 200
    easing.type: Easing.InCubic
    onFinished: root.modelData?.dismiss()
  }

  function swipeBy(distance) {
    if (Notifications.swipeDone) {
      Notifications.endSwipe(); // still the same movement
      return;
    }

    swipeBack.stop();
    swipe += distance;
    swipeEnd.restart();

    if (Math.abs(swipe) >= swipeDistance) {
      swipeEnd.stop();
      Notifications.endSwipe();
      close();
    }
  }

  // no event for lifting your fingers, so wait until it stops
  Timer {
    id: swipeEnd
    interval: 150
    onTriggered: swipeBack.start()
  }

  NumberAnimation {
    id: swipeBack
    target: root
    property: "swipe"
    to: 0
    duration: 200
    easing.type: Easing.OutCubic
  }

  transform: Translate {
    x: root.swipe + root.leaving * (root.swipe < 0 ? -root.width : root.width)
  }

  implicitHeight: Math.max(content.implicitHeight, picture.height) + 20
  radius: 8
  color: Qt.tint(Colors.surface, Qt.alpha(Colors.surfaceText, 0.06 + 0.06 * behind)) // not see-through, there may be more behind it
  clip: true

  // or the text is gone before it fades out
  RetainableLock {
    object: root.modelData
    locked: true
  }

  HoverHandler {
    id: hover
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: mouse => {
      if (mouse.button === Qt.LeftButton) {
        WindowFocus.follow([root.modelData?.desktopEntry, root.modelData?.appName, root.app?.id, root.app?.name]);
      }

      if (mouse.button === Qt.LeftButton && root.defaultAction) {
        root.defaultAction.invoke();
      } else {
        root.close();
      }
    }

    // sideways only, up and down scrolls the list
    onWheel: wheel => {
      const sideways = Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y);
      wheel.accepted = sideways;

      if (sideways) {
        root.swipeBy(wheel.pixelDelta.x || wheel.angleDelta.x / 2);
      }
    }
  }

  // picture with the app icon as a badge, or just the icon
  Item {
    id: picture

    x: 10
    // centered, but not too low on tall cards
    y: Math.min((root.implicitHeight - height) / 2, 18)
    opacity: 1 - root.behind
    width: 36
    height: 36

    ClippingRectangle {
      anchors.fill: parent
      visible: image.status === Image.Ready
      radius: width / 2
      color: "transparent"

      Image {
        id: image

        anchors.fill: parent
        source: root.modelData?.image ?? ""
        sourceSize.height: height * Screen.devicePixelRatio
        fillMode: Image.PreserveAspectCrop
      }
    }

    AppIcon {
      readonly property bool badge: image.status === Image.Ready

      anchors {
        right: parent.right
        bottom: parent.bottom
        margins: badge ? -4 : 0
      }
      width: badge ? 18 : parent.width
      height: width
      visible: !badge || source !== "" // no letter on top of a picture
      name: root.modelData?.appName || "?"
      icon: root.app?.icon || root.modelData?.appIcon || ""
    }
  }

  Column {
    id: content

    anchors {
      top: parent.top
      left: picture.right
      right: parent.right
      margins: 10
    }
    spacing: 4
    opacity: 1 - root.behind

    StyledText {
      width: parent.width - 20 // room for the close button
      visible: root.inPopup && text !== ""
      text: root.appName
      textFormat: Text.PlainText
      color: Qt.alpha(Colors.surfaceText, 0.6)
      font.pixelSize: 12
      elide: Text.ElideRight
    }

    StyledText {
      width: root.inPopup ? parent.width : timeText.x - 8
      text: root.modelData?.summary ?? ""
      textFormat: Text.PlainText
      color: root.critical ? Colors.error : Colors.surfaceText
      font.bold: true
      elide: Text.ElideRight

      StyledText {
        id: timeText

        x: content.width - width
        anchors.baseline: parent.baseline
        visible: !root.inPopup
        opacity: hover.hovered ? 0 : 0.6 // the close button goes there
        text: {
          const time = Notifications.times[root.modelData?.id];

          if (!time) {
            return "";
          }

          const today = time.toDateString() === new Date().toDateString();
          return Qt.formatDateTime(time, today ? "hh:mm" : "ddd hh:mm");
        }
        font.pixelSize: 12
      }
    }

    StyledText {
      width: parent.width
      visible: text !== ""
      text: root.modelData?.body ?? ""
      textFormat: Text.PlainText // it can contain anything
      font.pixelSize: 12
      wrapMode: Text.Wrap
      maximumLineCount: 3
      elide: Text.ElideRight
    }

    Flow {
      width: parent.width
      visible: buttons.count > 0
      topPadding: 4
      spacing: 6

      Repeater {
        id: buttons

        model: root.actions.filter(action => action.identifier !== "default")

        TextButton {
          required property NotificationAction modelData

          text: modelData?.text ?? ""
          onClicked: {
            WindowFocus.follow([]);
            modelData?.invoke();
          }
        }
      }
    }
  }

  Icon {
    anchors {
      top: parent.top
      right: parent.right
      margins: 8
    }
    visible: hover.hovered
    name: "x-circle"
    opacity: 0.6

    MouseArea {
      anchors.fill: parent
      anchors.margins: -4
      cursorShape: Qt.PointingHandCursor
      onClicked: root.close()
    }
  }
}
