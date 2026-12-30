pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io

Column {
    id: page
    required property var theme
    required property var preferences
    required property var sleepLock
    signal commandRequested(string command, var value)

    property string accountName: ""
    property string accountStatus: "Consultando cuenta de sesión…"
    spacing: 12

    Process {
        id: accountReader
        command: ["id", "-un"]
        running: true
        stdout: SplitParser {
            onRead: function(line) {
                const account = line.trim()
                if (account.length) {
                    page.accountName = account
                    page.accountStatus = "Leída con id · solo lectura"
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() && !page.accountName)
                    page.accountStatus = "No se pudo consultar la cuenta actual."
            }
        }
        // qmllint disable signal-handler-parameters
        onExited: function(code) {
            if (code !== 0 || !page.accountName) {
                page.accountName = ""
                page.accountStatus = "Cuenta de sesión no disponible."
            }
        }
        // qmllint enable signal-handler-parameters
    }

    Text {
        width: parent.width
        text: "Cuenta de la sesión"
        color: page.theme.colors.on_surface
        font.pixelSize: 20
        font.weight: Font.DemiBold
    }
    Rectangle {
        width: parent.width
        implicitHeight: accountColumn.implicitHeight + 24
        radius: 16
        color: page.theme.colors.surface_container_high

        Column {
            id: accountColumn
            x: 16
            y: 12
            width: Math.max(1, parent.width - 32)
            spacing: 4
            Text {
                width: parent.width
                text: page.accountName.length ? page.accountName : page.accountStatus
                color: page.theme.colors.on_surface
                font.pixelSize: 18
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: page.accountName.length
                    ? page.accountStatus + ". Administración de cuentas no está disponible aquí."
                    : "Proveedor: cuenta Unix de la sesión. No se leen credenciales ni se ofrecen cambios de cuenta."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }
        }
    }

    Text {
        width: parent.width
        topPadding: 8
        text: "Bloqueo de sesión"
        color: page.theme.colors.on_surface
        font.pixelSize: 20
        font.weight: Font.DemiBold
    }
    SettingAction {
        width: page.width
        theme: page.theme
        label: "Bloquear sesión"
        description: page.sleepLock && page.sleepLock.connected
            ? "Solicitar el bloqueo mediante SleepLockService"
            : "SleepLockService no está conectado; la acción no está disponible"
        enabled: !!page.sleepLock && page.sleepLock.connected
        onTriggered: page.commandRequested("lockSession", null)
    }
    SettingAction {
        width: page.width
        theme: page.theme
        label: "Bloquear al suspender"
        description: !page.sleepLock || !page.sleepLock.connected
            ? "Proveedor SleepLockService desconectado; no se puede comprobar la protección"
            : page.sleepLock.sleepAvailable
                ? "SleepLockService usa un inhibidor de retardo de logind. El cambio es inmediato y se puede revertir aquí."
                : "logind no reporta protección de suspensión disponible"
        checked: page.preferences.lockOnSleep
        trailing: checked ? "Sí" : "No"
        enabled: !!page.sleepLock && page.sleepLock.connected
            && (page.sleepLock.sleepAvailable || page.preferences.lockOnSleep)
        onTriggered: page.preferences.lockOnSleep = !page.preferences.lockOnSleep
    }
    Rectangle {
        width: page.width
        visible: !!page.sleepLock && !!page.sleepLock.error
        implicitHeight: errorText.implicitHeight + 24
        radius: 16
        color: page.theme.colors.secondary_container
        Text {
            id: errorText
            x: 16
            y: 12
            width: Math.max(1, parent.width - 32)
            text: "Error de SleepLockService: " + (page.sleepLock ? page.sleepLock.error : "")
            color: page.theme.colors.on_secondary_container
            font.pixelSize: 14
            wrapMode: Text.WordWrap
        }
    }

    Text {
        width: parent.width
        topPadding: 8
        text: "Apariencia del bloqueo"
        color: page.theme.colors.on_surface
        font.pixelSize: 20
        font.weight: Font.DemiBold
    }
    Rectangle {
        width: page.width
        height: 84
        radius: 18
        color: page.theme.lockColors.surface
        border.width: 1
        border.color: page.theme.colors.outline_variant

        Text {
            x: 16
            y: 12
            width: Math.max(1, parent.width - 32)
            text: "Vista previa"
            color: page.theme.lockColors.text
            font.pixelSize: 18
            font.weight: Font.DemiBold
        }
        Text {
            x: 16
            y: 42
            width: Math.max(1, parent.width - 32)
            text: page.preferences.backgroundUrl
                ? "Usa el fondo actual de la shell y los colores del tema."
                : "Usa el fondo integrado y los colores del tema."
            color: page.theme.lockColors.text
            font.pixelSize: 14
            elide: Text.ElideRight
        }
    }
    SettingAction {
        width: page.width
        theme: page.theme
        label: "Previsualizar bloqueo"
        description: "Abrir la vista de bloqueo sin cambiar la autenticación del sistema"
        onTriggered: page.commandRequested("lock", null)
    }
    Text {
        width: parent.width
        text: "La autenticación y la administración de usuarios pertenecen al sistema. Esta página no modifica PAM, cuentas ni credenciales."
        color: page.theme.colors.on_surface_variant
        font.pixelSize: 14
        wrapMode: Text.WordWrap
    }
}
