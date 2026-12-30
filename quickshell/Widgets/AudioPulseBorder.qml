pragma ComponentBehavior: Bound
import QtQuick

// The border alone reacts. Artwork, text and layout remain unchanged.
Item {
    id: border
    required property var session
    required property var ink
    property real radius: 26
    readonly property var service: session.services.audioPulse
    property var registeredService: null
    readonly property bool wantsPulse: visible && session.playing &&
        !!session.services.player && !session.services.simulated
    function register() {
        if (registeredService === service) return
        if (registeredService) registeredService.unregisterConsumer(border)
        registeredService=service
        if (registeredService) registeredService.registerConsumer(border)
    }
    onServiceChanged: register()
    Component.onCompleted: register()
    Component.onDestruction: if (registeredService) registeredService.unregisterConsumer(border)
    Rectangle {
        anchors.fill: parent
        radius: border.radius
        color: "transparent"
        border.width: 2
        border.color: border.ink.accent
        opacity: border.wantsPulse && border.service && border.service.state === "active"
            ? 0.15+0.7*border.service.rms : 0
        Behavior on opacity {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }
    }
}
