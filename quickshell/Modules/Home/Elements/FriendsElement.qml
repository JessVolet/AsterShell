import QtQuick
import "."
InfoCard {
    readonly property var friends: Array.isArray(options.friends) ? options.friends : []
    glyph: "connections"
    heading: "Amigos"
    valueText: friends.length ? String(friends[pageIndex%friends.length]) : "Sin amigos"
    detail: friends.length ? "Amigo · lista local" : "Añade nombres en el editor"
    function pageCount() { return Math.max(1,friends.length) }
}
