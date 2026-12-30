import QtQuick

Item {
    id: osd
    required property var service
    required property var theme
    property bool reduceMotion: false
    anchors.fill: parent
    visible: opacity > 0
    opacity: service.showing ? 1 : 0
    Behavior on opacity {
        NumberAnimation { duration: osd.reduceMotion ? 0 : 160 }
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.max(24, parent.height * 0.07)
        width: Math.min(parent.width - 32, 320)
        height: 68
        radius: 22
        color: osd.theme.colors.surface_container_high
        border.color: osd.theme.colors.outline_variant
        Column {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8
            Row {
                width: parent.width
                Text {
                    width: parent.width * 0.7
                    text: osd.service.kind ? osd.service.label : osd.service.muted ? "Sonido silenciado" : "Volumen"
                    color: osd.theme.colors.on_surface
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }
                Text {
                    text: osd.service.kind === "profile" ? osd.service.profileText : osd.service.muted ? "Silencio" : Math.round(osd.service.level * 100) + " %"
                    color: osd.theme.colors.on_surface
                    font.pixelSize: 16
                }
            }
            Rectangle {
                visible: osd.service.kind !== "profile"
                width: parent.width
                height: 5
                radius: 3
                color: osd.theme.colors.surface_variant
                Rectangle {
                    width: parent.width * (osd.service.muted ? 0 : osd.service.level)
                    height: parent.height
                    radius: 3
                    color: osd.theme.colors.primary
                }
            }
        }
    }
}
