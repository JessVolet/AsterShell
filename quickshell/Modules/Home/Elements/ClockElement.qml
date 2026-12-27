import QtQuick
import "."
InfoCard {
    heading: "Reloj"
    glyph: "clock"
    valueText: pageIndex === 0 ? services.timeText : Qt.locale("es_ES").toString(services.now,"dddd")
    detail: pageIndex === 0 ? services.dateText : Qt.locale("es_ES").toString(services.now,"d MMMM yyyy")
    function pageCount() { return 2 }
}
