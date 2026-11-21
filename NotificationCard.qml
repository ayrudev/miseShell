import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick

Rectangle {
  id: root

  required property Notification modelData
  property bool inPopup: false // false: in the panel, where it stays
  readonly property bool critical: modelData?.urgency === NotificationUrgency.Critical
  readonly property var actions: modelData?.actions ?? []
  // the action for clicking the notification itself
  readonly property NotificationAction defaultAction: actions.find(action => action.identifier === "default") ?? null
  readonly property var app: DesktopEntries.heuristicLookup(modelData?.desktopEntry || modelData?.appName || "")

  implicitHeight: content.implicitHeight + 20
  radius: 8
  color: Qt.alpha(Colors.surfaceText, 0.06)

  // or the text is gone before it fades out
  RetainableLock {
    object: root.modelData
    locked: true
  }

  // critical ones and timeout 0 stay
  Timer {
    id: timer

    readonly property real timeout: root.modelData?.expireTimeout ?? -1 // -1: the app doesn't mind

    interval: timeout > 0 ? timeout : 5000
    running: root.inPopup && !hover.hovered && !root.critical && timeout !== 0
    onTriggered: Notifications.hidePopup(root.modelData)
  }

  // apps can update one that's already showing
  Connections {
    target: root.modelData

    function onBodyChanged() {
      if (timer.running) {
        timer.restart();
      }
    }
  }

  HoverHandler {
    id: hover
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: mouse => {
      if (mouse.button === Qt.LeftButton && root.defaultAction) {
        root.defaultAction.invoke();
      } else {
        root.modelData?.dismiss();
      }
    }
  }

  // picture with the app icon as a badge, or just the icon
  Item {
    id: picture

    x: 10
    y: 10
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

    StyledText {
      width: parent.width - 20 // room for the close button
      visible: text !== ""
      text: {
        const app = root.app?.name || root.modelData?.appName || "";
        const time = Notifications.times[root.modelData?.id];

        if (root.inPopup || !time) {
          return app;
        }

        const today = time.toDateString() === new Date().toDateString();
        return `${Qt.formatDateTime(time, today ? "hh:mm" : "ddd hh:mm")}  ${app}`;
      }
      textFormat: Text.PlainText
      color: Qt.alpha(Colors.surfaceText, 0.6)
      font.pixelSize: 12
      elide: Text.ElideRight
    }

    StyledText {
      width: parent.width
      text: root.modelData?.summary ?? ""
      textFormat: Text.PlainText
      color: root.critical ? Colors.error : Colors.surfaceText
      font.bold: true
      elide: Text.ElideRight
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
          onClicked: modelData?.invoke()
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
      onClicked: root.modelData?.dismiss()
    }
  }
}
