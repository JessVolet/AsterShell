import QtQuick

// A passive notification overlay. It never takes keyboard or gamepad focus.
Item {
    id: popup
    required property var service
    required property var theme
    property bool reduceMotion: false
    property int durationMs: 4500
    property var entry: null
    property bool showing: false
    anchors.fill: parent
    z: 80
    visible: card.opacity > 0

    function showEntry(value) {
        if (!value || !service || service.quiet) return
        entry = value
        showing = true
        expiry.restart()
    }

    onServiceChanged: {
        showing = false
        expiry.stop()
    }

    Connections {
        target: popup.service
        ignoreUnknownSignals: true
        function onPopupRequested(entry) { popup.showEntry(entry) }
        function onQuietChanged() {
            if (popup.service && popup.service.quiet) {
                popup.showing = false
                expiry.stop()
            }
        }
    }

    Timer {
        id: expiry
        interval: Math.max(1000, popup.durationMs)
        onTriggered: popup.showing = false
    }

    Rectangle {
        id: card
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 24
        anchors.topMargin: 90
        width: Math.min(380, Math.max(0, parent.width - 48))
        height: content.implicitHeight + 28
        radius: 20
        color: popup.theme.colors.surface_container_high
        border.color: popup.theme.colors.outline_variant
        opacity: popup.showing ? 1 : 0
        Behavior on opacity {
            NumberAnimation { duration: popup.reduceMotion ? 0 : 160 }
        }
        Column {
            id: content
            x: 16
            y: 14
            width: parent.width - 32
            spacing: 4
            Text {
                width: parent.width
                visible: text.length > 0
                text: popup.entry ? popup.entry.appName || "" : ""
                color: popup.theme.colors.primary
                font.pixelSize: 14
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: popup.entry ? popup.entry.summary || "Notificación" : ""
                color: popup.theme.colors.on_surface
                font.pixelSize: 18
                font.weight: Font.DemiBold
                maximumLineCount: 2
                wrapMode: Text.WordWrap
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            Text {
                width: parent.width
                visible: text.length > 0
                text: popup.entry ? popup.entry.body || "" : ""
                color: popup.theme.colors.on_surface_variant
                font.pixelSize: 15
                maximumLineCount: 3
                wrapMode: Text.WordWrap
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
        }
    }
}
