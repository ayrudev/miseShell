pragma Singleton

import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Singleton {
  id: root

  // playerctld is just a copy of another player
  readonly property var players: Mpris.players.values.filter(player => player.dbusName !== "org.mpris.MediaPlayer2.playerctld")
  property MprisPlayer picked: null
  readonly property MprisPlayer player: players.includes(picked) ? picked : players.find(player => player.isPlaying) ?? players[0] ?? null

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
