import QtQuick
import Quickshell.Services.Mpris

Item {
    visible: false
    readonly property var player: {
        const players = Mpris.players.values
        return players.find(function(p) { return p.isPlaying }) || players[0] || null
    }
    readonly property string title: player ? player.trackTitle : ""
    readonly property string artist: player ? player.trackArtist : ""
    readonly property string album: player ? player.trackAlbum : ""
}
