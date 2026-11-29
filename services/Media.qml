pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
  id: root

  // playerctld is just a copy of another player
  readonly property var players: Mpris.players.values.filter(player => player.dbusName !== "org.mpris.MediaPlayer2.playerctld")
  property MprisPlayer picked: null
  readonly property MprisPlayer player: players.includes(picked) ? picked : players.find(player => player.isPlaying) ?? players[0] ?? null

  // firefox only shows one video as a player, but every tab has its own sound
  readonly property var tabs: Pipewire.nodes.values.filter(node => node.type === PwNodeType.AudioOutStream && node.properties["application.name"] === "Firefox")
  readonly property var otherTabs: tabs.filter(tab => !players.some(player => isFrom(tab, player)))

  // "Title - YouTube"
  function isFrom(tab, player) {
    return player?.dbusName.includes(".firefox.") && player.trackTitle !== "" && tabName(tab).includes(player.trackTitle);
  }

  function tabName(tab) {
    return tab?.properties["media.name"] ?? "";
  }

  function describe(player) {
    const tab = tabs.find(tab => isFrom(tab, player));
    return tab ? tabName(tab) : [player?.identity, player?.trackTitle].filter(part => part).join(": ");
  }

  property var mutedTabs: [] // the names of the ones you muted

  function toggleMute(tab) {
    const name = tabName(tab);
    const muted = !tab.audio.muted;
    mutedTabs = muted ? [...mutedTabs, name] : mutedTabs.filter(other => other !== name);
    tab.audio.muted = muted;
  }

  // mute is remembered for the whole browser, so the next tab would start muted
  Instantiator {
    model: ScriptModel {
      values: root.tabs
    }

    Scope {
      required property PwNode modelData
      readonly property bool muted: modelData?.ready && modelData.audio.muted

      onMutedChanged: {
        if (muted && newTimer.running && !startupTimer.running && !root.mutedTabs.includes(root.tabName(modelData))) {
          Qt.callLater(() => modelData.audio.muted = false); // not while it's still changing
        }
      }

      // it's muted a bit after it shows up
      Timer {
        id: newTimer
        interval: 1000
        running: true
      }
    }
  }

  // could be muted on purpose
  Timer {
    id: startupTimer
    interval: 1000
    running: true
  }

  // not updated without a tracker
  PwObjectTracker {
    objects: root.tabs
  }

  // keep the old cover until the new one is there
  property string cover: ""
  readonly property string coverUrl: player?.trackArtUrl ?? ""

  onCoverUrlChanged: loadCover()

  function loadCover() {
    if (!coverUrl.startsWith("http")) {
      cover = coverUrl; // browsers already save it to a file
    } else if (!downloader.running) {
      downloader.url = coverUrl;
      downloader.running = true;
    }
  }

  // Image can download it but sometimes hangs forever. also deletes covers older than a
  // day
  Process {
    id: downloader

    property string url: ""
    readonly property string file: Quickshell.cachePath(`covers/${Qt.md5(url)}`)

    command: ["sh", "-c", `
      mkdir -p "$(dirname "$2")"
      find "$(dirname "$2")" -type f -mtime +0 -delete
      [ -f "$2" ] || { curl -sfL --max-time 10 -o "$2.part" "$1" && mv "$2.part" "$2"; }
    `, "sh", url, file]
    onExited: exitCode => {
      if (url === root.coverUrl) {
        root.cover = exitCode === 0 ? `file://${file}` : "";
      } else {
        root.loadCover(); // the song changed in the meantime
      }
    }
  }

  Instantiator {
    model: ScriptModel {
      values: root.players
    }

    Connections {
      required property MprisPlayer modelData

      target: modelData

      function pickIfPlaying() {
        if (modelData.isPlaying) {
          root.picked = modelData;
        }
      }

      function onIsPlayingChanged() {
        pickIfPlaying();
      }

      Component.onCompleted: pickIfPlaying() // it can appear while already playing
    }
  }
}
