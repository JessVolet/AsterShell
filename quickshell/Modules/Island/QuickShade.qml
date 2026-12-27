pragma ComponentBehavior: Bound
import QtQuick
import "../SystemCenter"
import "../../Widgets"

Item {
    id: shade
    required property var theme
    required property real tabWidth
    required property real panelWidth
    required property real progress
    required property string timeText
    required property string batteryText
    required property bool hasBattery
    required property real batteryLevel
    required property real volume
    required property bool muted
    required property bool audioAvailable
    required property string page
    property var notifications: []
    property bool notificationsAvailable: false
    signal pageRequested(string page)
    signal closeRequested()
    signal editRequested()
    signal notesRequested()
    signal batteryRequested()
    signal themeRequested()
    signal volumeRequested(real value)
    signal muteRequested()
    signal audioRequested()
    signal dismissRequested(int index)
    Item {
        id: body
        x: parent.width-12-shade.panelWidth+(shade.panelWidth-width)/2; y: 104; width: 540; height: 520
        opacity: Math.max(0, (shade.progress-0.35)/0.65)
        transform: [
            Scale {
                origin.x: 480; origin.y: 0
                xScale: 0.96+0.04*shade.progress
                yScale: 0.96+0.04*shade.progress
            },
            Translate { y: 14*(1-shade.progress) }
        ]
        MouseArea { anchors.fill: parent }
        Item {
            anchors.fill: parent
            visible: shade.page === "overview"
        Rectangle {
            x: 238; y: 5; width: 64; height: 5; radius: 3
            color: shade.theme.colors.outline
        }
        MouseArea {
            x: 180; y: 0; width: 180; height: 32
            property real startY: 0
            onPressed: function(mouse) { startY = mouse.y }
            onReleased: function(mouse) { if (mouse.y-startY < -18) shade.closeRequested() }
        }
        Text {
            x: 24; y: 28; text: "Ajustes rápidos"
            color: shade.theme.colors.on_surface
            font.pixelSize: 28; font.weight: Font.DemiBold
        }
        Rectangle {
            x: 464; y: 20; width: 56; height: 56; radius: 28
            readonly property bool gamepadFocusable: true
            function gamepadActivate() { shade.closeRequested() }
            border.width: activeFocus ? 2 : 0; border.color: shade.theme.colors.primary
            color: shade.theme.colors.surface_container_high
            Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 28; color: shade.theme.colors.on_surface }
            MouseArea { anchors.fill: parent; onClicked: shade.closeRequested() }
        }
        Repeater {
            model: [
                {label:"Energía", detail:shade.batteryText, icon:"battery"},
                {label:"Apariencia", detail:"Tema y fondo", icon:"settings"},
                {label:"Editar inicio", detail:"Mover widgets", icon:"edit"},
                {label:"Notas", detail:"Notas rápidas", icon:"notes"}
            ]
            delegate: QuickTile {
                required property var modelData
                required property int index
                x: 24+(index%2)*250; y: 85+Math.floor(index/2)*86
                width: 242; height: 76
                ink: shade.theme.controlColors
                label: modelData.label; detail: modelData.detail; icon: modelData.icon
                onTriggered: {
                    switch (index) {
                    case 0: shade.batteryRequested(); break
                    case 1: shade.themeRequested(); break
                    case 2: shade.editRequested(); break
                    case 3: shade.notesRequested(); break
                    }
                }
            }
        }
        Text {
            x: 24; y: 267; text: "Sonido"
            color: shade.theme.colors.on_surface
            font.pixelSize: 20; font.weight: Font.DemiBold
        }
        Rectangle {
            x: 24; y: 302; width: 64; height: 56; radius: 22
            readonly property bool gamepadFocusable: shade.audioAvailable
            function gamepadActivate() { shade.muteRequested() }
            border.width: activeFocus ? 2 : 0; border.color: shade.theme.colors.primary
            color: shade.muted ? shade.theme.colors.primary_container : shade.theme.colors.surface_container_high
            opacity: shade.audioAvailable ? 1 : 0.5
            Glyph { anchors.centerIn: parent; name: "audio"; tint: shade.muted ? shade.theme.colors.on_primary_container : shade.theme.colors.on_surface; width: 26; height: 26 }
            MouseArea { anchors.fill: parent; enabled: shade.audioAvailable; onClicked: shade.muteRequested() }
        }
        TouchSlider {
            x: 94; y: 302; width: 370; height: 56
            theme: shade.theme
            value: shade.muted ? 0 : shade.volume
            available: shade.audioAvailable
            opacity: available ? 1 : 0.5
            onChanged: function(value) { shade.volumeRequested(value) }
        }
        Text {
            x: 470; y: 319; width: 48; horizontalAlignment: Text.AlignRight
            text: shade.audioAvailable ? Math.round((shade.muted ? 0 : shade.volume)*100)+"%" : "—"
            color: shade.theme.colors.on_surface_variant; font.pixelSize: 16
        }
        Rectangle { x: 24; y: 382; width: 492; height: 1; color: shade.theme.colors.outline_variant }
        Text {
            x: 24; y: 404; width: 492
            text: shade.audioAvailable ? "Toca el icono para silenciar." : "No hay salida de audio disponible."
            color: shade.theme.colors.on_surface_variant; font.pixelSize: 16
        }
        ActionChip {
            x: 24; y: 446
            theme: shade.theme; label: "Abrir ajustes de audio"
            onTriggered: shade.audioRequested()
        }
        }
        BatteryPage {
            anchors.fill: parent
            theme: shade.theme
            visible: shade.page === "battery"
            onBackRequested: shade.pageRequested("overview")
        }
        CalendarPage {
            anchors.fill: parent
            theme: shade.theme
            visible: shade.page === "calendar"
            onBackRequested: shade.pageRequested("overview")
        }
        Item {
            visible: shade.page === "notifications"
            anchors.fill: parent
            Text {
                x: 24; y: 28
                text: "Notificaciones"
                color: shade.theme.colors.on_surface
                font.pixelSize: 28; font.weight: Font.DemiBold
            }
            ActionChip {
                x: 370; y: 22; width: 148; height: 44
                theme: shade.theme; icon: "arrow"; label: "Volver"
                onTriggered: shade.pageRequested("overview")
            }
            Text {
                visible: !shade.notificationsAvailable || shade.notifications.length === 0
                x: 24; y: 92; width: 492; wrapMode: Text.WordWrap
                text: shade.notificationsAvailable ? "No hay notificaciones." : "El servicio de notificaciones no está activo."
                color: shade.theme.colors.on_surface_variant
                font.pixelSize: 17
            }
            Flickable {
                x: 24; y: 88; width: 492; height: 410
                clip: true; contentWidth: width; contentHeight: list.height
                Column {
                    id: list
                    width: parent.width; spacing: 8
                    Repeater {
                        model: shade.notifications
                        delegate: Rectangle {
                            id: entry
                            required property var modelData
                            required property int index
                            width: list.width; height: 76; radius: 18
                            color: shade.theme.colors.surface_container_high
                            Column {
                                x: 14; anchors.verticalCenter: parent.verticalCenter
                                width: parent.width-76; spacing: 3
                                Text {
                                    width: parent.width
                                    text: entry.modelData.summary || "Notificación"
                                    color: shade.theme.colors.on_surface
                                    font.pixelSize: 17; font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    text: entry.modelData.appName || ""
                                    color: shade.theme.colors.on_surface_variant
                                    font.pixelSize: 14; elide: Text.ElideRight
                                }
                            }
                            Rectangle {
                                anchors.right: parent.right; anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 44; height: 44; radius: 22
                                color: shade.theme.colors.surface_container_highest
                                Glyph { anchors.centerIn: parent; name: "close"; tint: shade.theme.colors.on_surface; width: 22; height: 22 }
                                MouseArea { anchors.fill: parent; onClicked: shade.dismissRequested(entry.index) }
                            }
                        }
                    }
                }
            }
        }
    }
}
