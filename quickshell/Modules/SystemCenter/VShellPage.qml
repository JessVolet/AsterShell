pragma ComponentBehavior: Bound
import QtQuick
import qs.DCommon.Widgets as Dux
import "../../Widgets"
import "../../Services/ShellInfo.js" as Info

Item {
    id: page
    required property var theme
    required property var preferences
    required property var updates
    property var shellBackend: null

    Flickable {
        anchors.fill: parent
        contentWidth: width; contentHeight: body.implicitHeight+24
        clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            width: parent.width; spacing: 14
            Text {
                text: Info.name
                color: page.theme.colors.on_surface
                font.pixelSize: 32; font.weight: Font.Bold
            }
            Rectangle {
                width: parent.width; height: 170; radius: 24
                color: page.theme.colors.surface_container
                Row {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 18
                    VShellMark {
                        id: markPlaceholder
                        width: Math.min(140, parent.width*0.35, parent.height)
                        height: width
                        anchors.verticalCenter: parent.verticalCenter
                        theme: page.theme
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(1,parent.width-parent.spacing-markPlaceholder.width)
                        Text {
                            width: parent.width
                            text: Info.name
                            color: page.theme.colors.on_surface
                            font.pixelSize: 26; font.weight: Font.Bold
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: "Versión "+Info.version
                            color: page.theme.colors.on_surface_variant
                            font.pixelSize: 16; elide: Text.ElideRight
                        }
                    }
                }
            }
            Text {
                width: parent.width
                text: "Creado por "+Info.creator+" · Versión "+Info.version
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16; wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                text: page.shellBackend && page.shellBackend.connected
                    ? "Supervisor Dux · "+(page.shellBackend.version || "Conectado")
                    : "Supervisor Dux desconectado"
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
            }
            Text {
                text: "Canal de actualizaciones"
                color: page.theme.colors.on_surface
                font.pixelSize: 18; font.weight: Font.DemiBold
            }
            Flow {
                width: parent.width; spacing: 8
                Repeater {
                    model: [{id:"releases",label:"Versiones estables"},{id:"commits",label:"Git commits"}]
                    delegate: ActionChip {
                        required property var modelData
                        theme: page.theme; label: modelData.label
                        checked: page.preferences.updateChannel === modelData.id
                        onTriggered: page.preferences.updateChannel=modelData.id
                    }
                }
            }
            Text {
                width: parent.width
                text: page.preferences.updateChannel === "commits"
                    ? "Sigue main cada 30 minutos. Requiere una copia Git local."
                    : "Consulta las versiones publicadas cuando lo solicites."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15; wrapMode: Text.WordWrap
            }
            SettingAction {
                theme: page.theme
                label: "Buscar actualizaciones"
                description: page.preferences.updateChannel === "commits"
                    ? "Comparar el commit local con main en GitHub"
                    : "Consultar la última versión publicada en GitHub"
                trailing: page.updates.busy ? "…" : "›"
                enabled: !page.updates.busy
                onTriggered: page.updates.check(page.preferences.updateChannel)
            }
            Text {
                width: parent.width; visible: !!text
                text: page.updates.message
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16; wrapMode: Text.WordWrap
            }
            Dux.DButton {
                visible: page.updates.stateName === "new" && page.updates.sourceCheckout
                text: "Actualizar ahora"
                enabled: !page.updates.busy
                onClicked: page.updates.runInstaller("install")
            }
            Text {
                width: parent.width
                visible: page.updates.stateName === "new" && !page.updates.sourceCheckout
                text: "La actualización automática requiere una copia Git del proyecto."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }
            SettingAction {
                theme: page.theme
                visible: page.updates.stateName === "new"
                label: "Ver cambios en GitHub"
                onTriggered: page.updates.openUpdate()
            }
            SettingAction {
                theme: page.theme
                visible: page.updates.rollbackAvailable
                label: "Restaurar versión anterior"
                description: "Recuperar el commit anterior a la última actualización"
                enabled: !page.updates.busy
                onTriggered: page.updates.runInstaller("rollback")
            }
            Text {
                width: parent.width; visible: !!text
                text: page.updates.installMessage
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16; wrapMode: Text.WordWrap
            }
        }
    }
}
