import Quickshell
import QtQuick
import qs.bar
import qs.services
import qs.widgets

FocusScope {
  id: root

  required property var lock
  required property real progress // 1: all the way in
  required property bool hasSides // false: no room for the drawers on the sides

  readonly property int drawerWidth: 288
  readonly property int margin: 26 // centers them in the space next to the wallpaper

  // no contents, anyone can see this screen
  readonly property var apps: {
    const found = new Map();

    for (const notification of Notifications.all) {
      const entry = DesktopEntries.heuristicLookup(notification.desktopEntry || notification.appName || "");
      const name = entry?.name || notification.appName || "?";
      const app = found.get(name) ?? { name: name, icon: entry?.icon || notification.appIcon || "", count: 0 };
      app.count++;
      found.set(name, app);
    }

    return [...found.values()];
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
    onDateChanged: Weather.refresh() // it only asks again after half an hour
  }

  Component.onCompleted: Weather.refresh()

  Column {
    anchors.centerIn: parent
    anchors.verticalCenterOffset: -35 // the middle of the wallpaper
    opacity: root.progress

    StyledText {
      anchors.horizontalCenter: parent.horizontalCenter
      text: Qt.formatDateTime(clock.date, "hh:mm")
      font.pixelSize: Math.min(180, root.height / 5)
      font.bold: true
    }

    StyledText {
      anchors.horizontalCenter: parent.horizontalCenter
      text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
      font.pixelSize: 28
    }

    // no city, anyone can see this screen
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: Weather.now !== null && clock.date.getTime() - Weather.updatedAt < 2 * 60 * 60 * 1000 // not an old one
      topPadding: 16
      spacing: 12

      Icon {
        anchors.verticalCenter: weatherText.verticalCenter
        name: Weather.now?.icon ?? ""
        size: 26
      }

      StyledText {
        id: weatherText
        text: `${Weather.now?.temperature}°, ${Weather.now?.text.toLowerCase()}`
        font.pixelSize: 20
      }
    }
  }

  Column {
    visible: root.hasSides
    anchors.verticalCenter: parent.verticalCenter
    x: root.margin - (1 - root.progress) * (width + root.margin)
    width: root.drawerWidth
    spacing: 32

    Calendar {
      anchors.horizontalCenter: parent.horizontalCenter
      today: clock.date
    }

    MediaPlayer {
      visible: player !== null
      width: parent.width
      compact: true
    }
  }

  Column {
    visible: root.hasSides
    anchors.verticalCenter: parent.verticalCenter
    x: root.width - root.progress * (width + root.margin)
    width: root.drawerWidth
    spacing: 40

    Column {
      visible: root.lock.battery.visible
      width: parent.width
      spacing: 8

      StyledText {
        text: `${Math.round(root.lock.battery.level * 100)}%`
        font.pixelSize: 40
        font.bold: true
        color: root.lock.battery.low ? Colors.error : Colors.surfaceText
      }

      StyledText {
        text: root.lock.battery.time ? `${root.lock.battery.status}, ${root.lock.battery.time} ${root.lock.battery.charging ? "until full" : "left"}` : root.lock.battery.status
        color: Qt.alpha(Colors.surfaceText, 0.6)
      }

      LevelLine {
        width: parent.width
        level: root.lock.battery.level
        levelColor: root.lock.battery.low ? Colors.error : Colors.primary
      }
    }

    Column {
      width: parent.width
      spacing: 12

      StyledText {
        text: {
          const count = Notifications.all.length;
          return count === 0 ? "No notifications" : count === 1 ? "1 notification" : `${count} notifications`;
        }
        color: Qt.alpha(Colors.surfaceText, 0.6)
      }

      Repeater {
        model: root.apps.slice(0, 6)

        Item {
          id: app

          required property var modelData

          width: parent.width
          height: 32

          AppIcon {
            id: appIcon
            anchors.verticalCenter: parent.verticalCenter
            name: app.modelData.name
            icon: app.modelData.icon
          }

          StyledText {
            anchors {
              left: appIcon.right
              leftMargin: 12
              right: count.left
              rightMargin: 8
              verticalCenter: parent.verticalCenter
            }
            text: app.modelData.name
            textFormat: Text.PlainText
            elide: Text.ElideRight
          }

          StyledText {
            id: count

            anchors {
              right: parent.right
              verticalCenter: parent.verticalCenter
            }
            text: app.modelData.count
            font.bold: true
          }
        }
      }
    }
  }

  PasswordField {
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.height - root.progress * 82
    lock: root.lock
    focus: true
  }
}
