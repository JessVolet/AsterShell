import QtQuick
import "."
InfoCard {
    heading: "Energía"
    glyph: "battery"
    valueText: services.hasBattery ? Math.round(services.batteryLevel*100)+"%" : "—"
    detail: pageIndex === 0 ? services.batteryText : services.batteryState
    showMeter: services.hasBattery
    meter: services.batteryLevel
    function pageCount() { return services.hasBattery ? 2 : 1 }
}
