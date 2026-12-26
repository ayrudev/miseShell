pragma Singleton

import Quickshell
import Quickshell.Services.Notifications
import QtQuick

Singleton {
  id: root

  readonly property int maxKept: 50

  property bool doNotDisturb: false
  property bool panelOpen: false // new ones show up in the panel instead of as a popup
  property bool unread: false // one went by without being opened or closed

  readonly property var all: server.trackedNotifications.values // oldest first
  readonly property var popups: all.filter(notification => popupIds.includes(notification.id))
  property var popupIds: []
  property var times: ({}) // when each one arrived, by id

  onAllChanged: {
    if (all.length === 0) {
      unread = false;
    }
  }

  onPanelOpenChanged: {
    if (panelOpen) {
      popupIds = [];
      unread = false;
    }
  }

  function appOf(notification) {
    return notification.desktopEntry || notification.appName;
  }

  // the title is who sent it in chat apps. a text and not an object, so the lists see it's the same one
  function groupOf(notification) {
    return JSON.stringify([appOf(notification), notification.summary]);
  }

  function groups(notifications) {
    return [...new Set(notifications.map(groupOf))];
  }

  property var order: [] // groups, by when they last got something. closing one shouldn't move the rest

  // newest first, but with everything from an app together
  function groupsByApp(notifications) {
    const present = groups([...notifications].reverse());
    const sorted = [...new Set([...order.filter(group => present.includes(group)), ...present])];
    const apps = [...new Set(sorted.map(group => JSON.parse(group)[0]))];
    return [].concat(...apps.map(app => sorted.filter(group => JSON.parse(group)[0] === app)));
  }

  function show(notification) {
    const id = notification.id;
    const critical = notification.urgency === NotificationUrgency.Critical;
    times = Object.assign({}, times, {
      [id]: new Date()
    });

    const present = groups([...all, notification]);
    order = [...new Set([groupOf(notification), ...order])].filter(group => present.includes(group));

    if (panelOpen) {
      return;
    }

    if (doNotDisturb && !critical) {
      unread = true;
    } else if (!popupIds.includes(id)) {
      popupIds = [...popupIds, id];
    }
  }

  function playSound(notification) {
    const hints = notification.hints;
    const critical = notification.urgency === NotificationUrgency.Critical;
    // the app wants silence, or plays its own
    const appSound = hints["suppress-sound"] || hints["sound-file"] || hints["sound-name"];

    if (!soundPause.running && !appSound && (!doNotDisturb || critical)) {
      Quickshell.execDetached(["pw-play", "--volume=0.4", Quickshell.shellPath("sounds/notification.oga")]);
      soundPause.start();
    }
  }

  // many at the same moment only play it once, or it gets loud
  Timer {
    id: soundPause
    interval: 300
  }

  // keep it in the panel, unless it's transient
  function hidePopup(notification) {
    if (notification.transient) {
      notification.expire();
      return;
    }

    popupIds = popupIds.filter(id => id !== notification.id);
    unread = true;
  }

  function forget(id) {
    popupIds = popupIds.filter(other => other !== id);
    const left = Object.assign({}, times);
    delete left[id];
    times = left;
  }

  // one swipe = one notification. the next one moves up under your fingers
  property alias swipeDone: swipeTimer.running

  function endSwipe() {
    swipeTimer.restart();
  }

  Timer {
    id: swipeTimer
    interval: 200
  }

  property bool dismissing: false // so a card doesn't shrink one message at a time

  function dismiss(notifications) {
    dismissing = true;
    // copy, the list changes while closing
    [...notifications].forEach(notification => notification.dismiss());
    dismissing = false;
  }

  NotificationServer {
    id: server

    actionsSupported: true
    imageSupported: true
    persistenceSupported: true

    onNotification: notification => {
      const id = notification.id;
      notification.tracked = true; // or it's dropped
      notification.closed.connect(() => root.forget(id));

      // apps can update old ones
      notification.summaryChanged.connect(() => root.show(notification));
      notification.bodyChanged.connect(() => root.show(notification));
      notification.urgencyChanged.connect(() => root.show(notification)); // it can get urgent

      // the old ones come again after a reload
      if (!notification.lastGeneration) {
        root.show(notification);
        root.playSound(notification);
      }

      if (root.all.length >= root.maxKept) {
        root.all[0].dismiss();
      }
    }
  }
}
