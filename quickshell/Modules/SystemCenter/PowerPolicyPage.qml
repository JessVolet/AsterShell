pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io

Item {
    id: page
    required property var theme
    required property var preferences
    required property var sleepLock
    property var simulator: null
    property bool showBack: true
    signal backRequested()

    readonly property bool lockConnected: !!sleepLock && sleepLock.connected === true
    readonly property bool sleepAvailable: !!sleepLock && sleepLock.sleepAvailable === true
    readonly property bool sleepInhibited: !!sleepLock && sleepLock.inhibited === true
    readonly property bool lockOnSleep: !!preferences && preferences.lockOnSleep === true
    readonly property bool reduceMotion: !!preferences && preferences.reduceMotion === true
    readonly property bool simulated: !!simulator && simulator.simulationEnabled === true
    readonly property string lockError: sleepLock && sleepLock.error ? String(sleepLock.error) : ""
    property string idleAction: ""
    property string idleTimeout: ""
    property string idlePolicyStatus: "Aún no consultada"
    property string idlePolicyError: ""

    function describeIdleAction(action) {
        switch (action) {
        case "ignore": return "Sin acción automática"
        case "suspend": return "Suspender"
        case "hibernate": return "Hibernar"
        case "hybrid-sleep": return "Suspensión híbrida"
        case "suspend-then-hibernate": return "Suspender y después hibernar"
        default: return action || "No informado"
        }
    }

    function describeIdleTimeout(value) {
        const microseconds = Number(value)
        if (!isFinite(microseconds) || microseconds <= 0)
            return "Sin límite informado"
        const minutes = Math.round(microseconds / 60000000)
        if (minutes < 60)
            return minutes + " min"
        const hours = Math.floor(minutes / 60)
        const remainingMinutes = minutes % 60
        return hours + " h" + (remainingMinutes ? " " + remainingMinutes + " min" : "")
    }

    function refreshIdlePolicy() {
        if (idleActionReader.running || idleTimeoutReader.running)
            return
        idleAction = ""
        idleTimeout = ""
        idlePolicyError = ""
        if (simulated) {
            idlePolicyStatus = "No consultada durante la simulación"
            return
        }
        idlePolicyStatus = "Consultando logind…"
        idleActionReader.running = true
    }

    onVisibleChanged: if (visible) refreshIdlePolicy()
    Component.onCompleted: if (visible) refreshIdlePolicy()

    Process {
        id: idleActionReader
        command: ["busctl", "--system", "get-property", "org.freedesktop.login1",
            "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "IdleAction"]
        stdout: StdioCollector {
            onStreamFinished: {
                const match = /^\s*s\s+"([^"]+)"/.exec(text.trim())
                if (match)
                    page.idleAction = match[1]
                else {
                    page.idlePolicyStatus = "No disponible"
                    page.idlePolicyError = "logind devolvió un valor de inactividad no reconocido."
                }
            }
        }
        // qmllint disable signal-handler-parameters
        onExited: function(code) {
            if (code !== 0) {
                page.idlePolicyStatus = "No disponible"
                page.idlePolicyError = "No se pudo leer IdleAction de logind."
            } else if (!page.idlePolicyError) {
                idleTimeoutReader.running = true
            }
        }
        // qmllint enable signal-handler-parameters
    }

    Process {
        id: idleTimeoutReader
        command: ["busctl", "--system", "get-property", "org.freedesktop.login1",
            "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "IdleActionUSec"]
        stdout: StdioCollector {
            onStreamFinished: {
                const match = /^\s*t\s+(\d+)/.exec(text.trim())
                if (match) {
                    page.idleTimeout = match[1]
                    page.idlePolicyStatus = "Lectura disponible · solo lectura"
                } else {
                    page.idlePolicyStatus = "No disponible"
                    page.idlePolicyError = "logind devolvió un tiempo de inactividad no reconocido."
                }
            }
        }
        // qmllint disable signal-handler-parameters
        onExited: function(code) {
            if (code !== 0) {
                page.idlePolicyStatus = "No disponible"
                page.idlePolicyError = "No se pudo leer IdleActionUSec de logind."
            }
        }
        // qmllint enable signal-handler-parameters
    }

    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        reduceMotion: page.reduceMotion
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: body
            width: scroll.width
            spacing: 14

            Row {
                visible: page.showBack
                x: 24
                width: Math.max(0, parent.width - 48)
                topPadding: 20
                spacing: 12

                Rectangle {
                    width: 48
                    height: 48
                    radius: 24
                    color: page.theme.colors.surface_container_high
                    border.width: activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    readonly property bool gamepadFocusable: page.showBack
                    function gamepadActivate() { page.backRequested() }
                    activeFocusOnTab: page.showBack
                    Accessible.role: Accessible.Button
                    Accessible.name: "Volver"
                    Accessible.onPressAction: gamepadActivate()

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: page.theme.colors.on_surface
                        font.pixelSize: 32
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: page.showBack
                        onClicked: page.backRequested()
                    }
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            page.backRequested()
                            event.accepted = true
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Energía y suspensión"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 28
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                    width: Math.max(1, parent.width - 60)
                }
            }

            BatteryPage {
                id: battery
                width: body.width
                height: 506
                theme: page.theme
                simulator: page.simulator
                showBack: false
                onBackRequested: page.backRequested()
            }

            Column {
                x: 24
                width: Math.max(0, parent.width - 48)
                spacing: 10

                Rectangle {
                    width: parent.width
                    height: 1
                    color: page.theme.colors.outline_variant
                }

                Rectangle {
                    width: parent.width
                    visible: page.lockError.length > 0
                    implicitHeight: errorText.implicitHeight + 24
                    radius: 16
                    color: page.theme.colors.secondary_container

                    Text {
                        id: errorText
                        x: 16
                        y: 12
                        width: Math.max(1, parent.width - 32)
                        text: "Error del servicio de bloqueo: " + page.lockError
                        color: page.theme.colors.on_secondary_container
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                }

                Text {
                    width: parent.width
                    topPadding: 8
                    text: "Suspensión e inactividad"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Repeater {
                    model: [
                        {
                            title: "Bloqueo previo a suspensión",
                            value: !page.lockConnected ? "Servicio desconectado"
                                : !page.sleepAvailable ? "Protección no disponible"
                                : page.lockOnSleep && page.sleepInhibited ? "Activo en logind"
                                : page.lockOnSleep ? "Solicitado; sin inhibidor activo"
                                : "Desactivado",
                            detail: "SleepLockService consulta logind. La preferencia se cambia en Seguridad y cuenta; no suspenderá ni bloqueará el equipo durante esta lectura."
                        },
                        {
                            title: "Política de inactividad del sistema",
                            value: page.simulated ? page.idlePolicyStatus
                                : page.idlePolicyError ? page.idlePolicyStatus
                                : page.idlePolicyStatus === "Lectura disponible · solo lectura"
                                    ? page.describeIdleAction(page.idleAction)
                                    : page.idlePolicyStatus,
                            detail: page.idlePolicyError.length ? page.idlePolicyError
                                : page.idlePolicyStatus === "Lectura disponible · solo lectura"
                                    ? "logind · acción: " + page.describeIdleAction(page.idleAction)
                                        + " · plazo: " + page.describeIdleTimeout(page.idleTimeout)
                                        + ". Solo lectura desde la sesión; esta página no modifica la política del sistema."
                                    : "Proveedor: logind (Manager.IdleAction y IdleActionUSec). La política del sistema no se cambia desde esta página."
                        },
                        {
                            title: "Límite de carga",
                            value: "No disponible",
                            detail: "UPower no expone aquí una capacidad de escritura para el límite de carga. No se ofrece un control ficticio."
                        }
                    ]
                    delegate: Rectangle {
                        id: infoCard
                        required property var modelData
                        width: Math.max(0, body.width - 48)
                        implicitHeight: infoColumn.implicitHeight + 24
                        radius: 16
                        color: page.theme.colors.surface_container_high

                        Column {
                            id: infoColumn
                            x: 16
                            y: 12
                            width: Math.max(1, parent.width - 32)
                            spacing: 4

                            Row {
                                width: parent.width
                                spacing: 12

                                Text {
                                    width: Math.max(1, parent.width - statusLabel.implicitWidth - 12)
                                    text: infoCard.modelData.title
                                    color: page.theme.colors.on_surface
                                    font.pixelSize: 16
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    id: statusLabel
                                    text: infoCard.modelData.value
                                    color: page.theme.colors.on_surface_variant
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                }
                            }

                            Text {
                                width: parent.width
                                text: infoCard.modelData.detail
                                color: page.theme.colors.on_surface_variant
                                font.pixelSize: 13
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }
        }
    }
}
