import QtQuick
import "."
InfoCard {
    heading: "Calendario"
    glyph: "clock"
    valueText: Qt.locale("es_ES").toString(services.now,pageIndex === 0 ? "d MMMM" : "dddd")
    detail: Qt.locale("es_ES").toString(services.now,pageIndex === 0 ? "dddd yyyy" : "MMMM yyyy")
    function pageCount() { return 2 }
}
