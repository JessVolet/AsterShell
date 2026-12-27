pragma ComponentBehavior: Bound
import QtQuick
import "../components"

Rectangle {
    id: history
    required property var theme
    required property var backend
    signal closeRequested()
    property string message: ""
    color: theme.colors.surface
    radius: theme.tokens.shape.large
    onVisibleChanged: if (visible) backend.request("session.recent", {limit:50})
    Connections {
        target: history.backend
        function onConnectedChanged() {
            if (history.visible && history.backend.connected) history.backend.request("session.recent", {limit:50})
        }
        function onCompleted(action, data, error) {
            if (action === "library.launch") history.message = error || "Lanzamiento solicitado"
        }
    }
    Column {
        anchors.fill: parent; anchors.margins: 28; spacing: 16
        Row {
            width: parent.width; height: 50
            Text {
                width: parent.width-100; text: "Actividad reciente"
                color: history.theme.colors.on_surface; font.pixelSize: 32; font.weight: Font.Bold
            }
            ActionChip { theme: history.theme; label: "Cerrar"; onTriggered: history.closeRequested() }
        }
        Text {
            visible: !history.backend.connected || history.backend.recentSessions.length === 0
            text: !history.backend.connected ? "Conecta Dconsole para ver tus sesiones." :
                (history.backend.recentError || "Todavía no hay sesiones registradas.")
            color: history.theme.colors.on_surface_variant; font.pixelSize: 18
        }
        ListView {
            width: parent.width; height: Math.max(80, history.height-160)
            clip: true; spacing: 8
            model: history.backend.recentSessions
            delegate: Rectangle {
                id: entry
                required property var modelData
                width: ListView.view.width; height: 66; radius: 18
                color: history.theme.colors.surface_container_high
                Column {
                    x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                    Text { text: entry.modelData.game_title; color: history.theme.colors.on_surface; font.pixelSize: 18; font.weight: Font.DemiBold }
                    Text {
                        text: Qt.formatDateTime(new Date(entry.modelData.started_at*1000), "dd/MM/yyyy HH:mm") +
                              " · " + Math.floor(entry.modelData.duration_sec/60) + " min"
                        color: history.theme.colors.on_surface_variant; font.pixelSize: 14
                    }
                }
                ActionChip {
                    visible: !history.backend.isolated
                    anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                    theme: history.theme; label: "Jugar"
                    onTriggered: history.backend.request("library.launch", {game_id:entry.modelData.game_id})
                }
            }
        }
        Text { text: history.message; visible: !!text; color: history.theme.colors.primary }
    }
}
