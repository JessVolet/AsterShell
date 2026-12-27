pragma ComponentBehavior: Bound
import QtQuick
import "../components"

Item {
    id: overlay
    required property var theme
    required property var backend
    required property var systemData
    property bool reduceMotion: false
    property int motionMs: 250
    signal closeRequested()
    signal captureRequested()
    property string page: "actions"
    property string message: ""
    property var achievements: null
    property real reveal: 0
    property real pageReveal: 1
    onPageChanged: pageMotion.restart()
    readonly property var session: backend.session
    property int selectedAction: 0
    onVisibleChanged: {
        if (visible) {
            page = "actions"; selectedAction = 0; message = ""; achievements = null
            reveal = 0; entrance.restart(); forceActiveFocus()
        } else entrance.stop()
    }
    NumberAnimation {
        id: entrance
        target: overlay; property: "reveal"; to: 1
        duration: overlay.reduceMotion ? 1 : overlay.motionMs
        easing.type: Easing.BezierSpline
        easing.bezierCurve: overlay.theme.tokens.motion.spatial
    }
    NumberAnimation {
        id: pageMotion
        target: overlay; property: "pageReveal"; from: overlay.reduceMotion ? 1 : 0.55; to: 1
        duration: overlay.reduceMotion ? 1 : Math.round(overlay.motionMs*0.65)
        easing.type: Easing.OutCubic
    }
    focus: true
    function activateAction(index) {
        message = ""
        if (index === 1) {
            if (backend.connected) captureRequested()
            else message = "Conecta Dconsole para capturar."
            return
        }
        page = index === 0 ? "options" : index === 2 ? "achievements" : "exit"
        if (page === "achievements") {
            if (backend.activeGame && backend.activeGame.ra_game_id)
                backend.request("ra.game_achievements", {game_id:backend.activeGame.ra_game_id})
            else message = session ? "Este juego no tiene una asociación de RetroAchievements." : "No hay una sesión activa."
        }
    }
    function navigate(code) {
        if (code === "BTN_EAST") {
            if (page !== "actions") page = "actions"
            else closeRequested()
        } else if (page === "actions") {
            if (code === "BTN_DPAD_LEFT") selectedAction = (selectedAction+3)%4
            else if (code === "BTN_DPAD_RIGHT") selectedAction = (selectedAction+1)%4
            else if (code === "BTN_SOUTH") activateAction(selectedAction)
        } else if (page === "options") {
            if (code === "BTN_DPAD_LEFT") systemData.setVolume(Math.max(0, systemData.volume-0.05))
            else if (code === "BTN_DPAD_RIGHT") systemData.setVolume(Math.min(1, systemData.volume+0.05))
            else if (code === "BTN_SOUTH") page = "actions"
        } else if (page === "exit" && code === "BTN_SOUTH") {
            if (session && backend.connected) backend.request("session.stop")
        } else if (page === "achievements" && code === "BTN_DPAD_DOWN") {
            achievementsList.contentY = Math.min(Math.max(0, achievementsList.contentHeight-achievementsList.height), achievementsList.contentY+68)
        } else if (page === "achievements" && code === "BTN_DPAD_UP") {
            achievementsList.contentY = Math.max(0, achievementsList.contentY-68)
        }
    }
    Keys.onEscapePressed: {
        if (page !== "actions") page = "actions"
        else closeRequested()
    }
    Connections {
        target: overlay.backend
        function onCompleted(action, data, error) {
            if (action === "ra.game_achievements") {
                overlay.achievements = data
                overlay.message = error
            }
            if (action === "session.stop") {
                overlay.message = error || "Salida solicitada"
                if (!error) overlay.closeRequested()
            }
        }
        function onEventReceived(topic, payload) {
            if (overlay.visible && topic === "controller.input" && payload &&
                    payload.type === "button" && payload.pressed)
                overlay.navigate(payload.code)
        }
    }
    // One frame surrounds the game. The center remains transparent.
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        radius: overlay.theme.tokens.shape.medium
        opacity: overlay.reveal
        border.width: 8
        border.color: Qt.alpha(overlay.theme.colors.primary_container, 0.92)
    }
    Rectangle {
        id: top
        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
        height: 72
        opacity: overlay.reveal
        transform: Translate { y: -72*(1-overlay.reveal) }
        color: Qt.alpha(overlay.theme.colors.surface_container, 0.97)
        Row {
            x: 24; anchors.verticalCenter: parent.verticalCenter; spacing: 12
            Rectangle {
                width: 44; height: 44; radius: 14
                clip: true
                color: overlay.theme.colors.primary_container
                Glyph { anchors.centerIn: parent; width: 26; height: 26; name: "library"; tint: overlay.theme.colors.on_primary_container }
                Image {
                    anchors.fill: parent
                    source: overlay.backend.activeGame && overlay.backend.activeGame.cover_path
                        ? (overlay.backend.activeGame.cover_path.startsWith("/") ? "file://" + overlay.backend.activeGame.cover_path : overlay.backend.activeGame.cover_path) : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Text { text: overlay.session ? overlay.session.title : "Vista de overlay"; color: overlay.theme.colors.on_surface; font.pixelSize: 20; font.weight: Font.Bold }
                Text {
                    text: {
                        if (!overlay.session) return "Sin sesión activa"
                        const seconds = Math.max(0, Math.floor(overlay.systemData.now.getTime()/1000)-overlay.session.started_at)
                        return "Tiempo jugado · " + Math.floor(seconds/3600) + " h " + Math.floor(seconds/60)%60 + " min"
                    }
                    color: overlay.theme.colors.on_surface_variant; font.pixelSize: 14
                }
            }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter; spacing: 12
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: overlay.systemData.batteryText + "   ·   " + overlay.systemData.timeText
                color: overlay.theme.colors.on_surface; font.pixelSize: 17
            }
            ActionChip { theme: overlay.theme; label: "Cerrar"; onTriggered: overlay.closeRequested() }
        }
    }
    Rectangle {
        id: tray
        anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right
        height: overlay.page === "actions" ? 120 : overlay.page === "achievements" ? 290 : 196
        opacity: overlay.reveal*overlay.pageReveal
        transform: Translate { y: tray.height*(1-overlay.reveal) }
        color: Qt.alpha(overlay.theme.colors.surface_container, 0.97)
        Behavior on height { NumberAnimation { duration: overlay.theme.tokens.motion.normal; easing.type: Easing.OutCubic } }
        Text {
            x: 24; y: 14
            text: overlay.page === "actions" ? "Menú rápido" : overlay.page === "options" ? "Opciones" : overlay.page === "achievements" ? "Logros" : "¿Salir del juego?"
            color: overlay.theme.colors.on_surface; font.pixelSize: 18; font.weight: Font.Bold
        }
        Row {
            anchors.left: parent.left; anchors.leftMargin: 24
            anchors.right: parent.right; anchors.rightMargin: 24
            anchors.bottom: parent.bottom; anchors.bottomMargin: 16
            spacing: 8
            visible: overlay.page === "actions"
            Repeater {
                model: [
                    {label:"Opciones", icon:"settings", page:"options"},
                    {label:"Captura", icon:"photos", page:"capture"},
                    {label:"Logros", icon:"check", page:"achievements"},
                    {label:"Salir del juego", icon:"arrow", page:"exit"}
                ]
                delegate: ActionChip {
                    id: chip
                    required property int index
                    required property var modelData
                    width: (tray.width-72)/4
                    theme: overlay.theme; label: modelData.label; icon: modelData.icon
                    checked: overlay.selectedAction === index
                    onTriggered: { overlay.selectedAction = index; overlay.activateAction(index) }
                }
            }
        }
        ListView {
            id: achievementsList
            x: 24; y: 48; width: parent.width-48; height: 180
            visible: overlay.page === "achievements" && !!overlay.achievements
            clip: true
            model: overlay.achievements && overlay.achievements.Achievements ? overlay.achievements.Achievements : []
            delegate: Text {
                required property var modelData
                width: ListView.view.width
                text: (modelData.DateEarned ? "✓  " : "○  ") + modelData.Title + " · " + modelData.Points + " pt"
                color: overlay.theme.colors.on_surface
                font.pixelSize: 16
                height: 34
            }
        }
        Column {
            x: 24; y: 48; width: parent.width-48; spacing: 8
            visible: overlay.page !== "actions" && !(overlay.page === "achievements" && !!overlay.achievements)
            Row {
                spacing: 8; visible: overlay.page === "options"
                Text { text: "Volumen"; color: overlay.theme.colors.on_surface; anchors.verticalCenter: parent.verticalCenter }
                TouchSlider {
                    width: Math.min(360, tray.width*0.42); height: 44
                    theme: overlay.theme; value: overlay.systemData.volume
                    available: overlay.systemData.audioAvailable
                    onChanged: function(value) { overlay.systemData.setVolume(value) }
                }
                Text { text: Math.round(overlay.systemData.volume*100) + "%"; color: overlay.theme.colors.on_surface; anchors.verticalCenter: parent.verticalCenter }
            }
            Text {
                visible: overlay.page === "exit"
                text: overlay.message || "Se solicitará cerrar la sesión de juego registrada."
                color: overlay.theme.colors.on_surface_variant
            }
            Text {
                visible: overlay.page === "achievements"
                text: overlay.message || (overlay.achievements ? "Datos de logros recibidos de Dconsole." : overlay.session ? "Consultando logros…" : "No hay una sesión activa.")
                color: overlay.theme.colors.on_surface_variant
            }
            Row {
                spacing: 8
                ActionChip {
                    theme: overlay.theme; label: "Volver"
                    onTriggered: overlay.page = "actions"
                }
                ActionChip {
                    theme: overlay.theme; label: "Confirmar salida"; checked: true
                    visible: overlay.page === "exit" && !!overlay.session && overlay.backend.connected
                    onTriggered: overlay.backend.request("session.stop")
                }
            }
        }
        ActionChip {
            anchors.right: parent.right; anchors.rightMargin: 24
            anchors.bottom: parent.bottom; anchors.bottomMargin: 12
            visible: overlay.page === "achievements" && !!overlay.achievements
            theme: overlay.theme; label: "Volver"
            onTriggered: overlay.page = "actions"
        }
        Text {
            visible: overlay.page === "actions" && !!overlay.message
            anchors.right: parent.right; anchors.rightMargin: 24
            y: 14; text: overlay.message
            color: overlay.theme.colors.primary; font.pixelSize: 13
        }
    }
}
