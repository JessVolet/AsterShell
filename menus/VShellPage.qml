pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import "../components"
import "../system/ShellInfo.js" as Info

Item {
    id: page
    required property var theme
    property string stateName: "idle"
    property string message: ""
    property string releaseTag: ""
    readonly property bool gamepadFocusable: false

    function checkUpdates() {
        if (check.running) return
        stateName="checking"
        message="Consultando GitHub…"
        releaseTag=""
        const script=decodeURIComponent(Qt.resolvedUrl("../system/check_shell_release.py").toString().replace(/^file:\/\//,""))
        check.command=["python3",script,Info.repository]
        check.running=true
    }
    Process {
        id: check
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result=JSON.parse(text)
                    if (result.error) {
                        page.stateName="error"; page.message=result.error
                    } else {
                        const comparison=Info.compareVersions(result.tag,Info.version)
                        page.releaseTag=String(result.tag || "")
                        if (comparison === null) {
                            page.stateName="error"; page.message="La versión publicada no tiene formato x.y.z."
                        } else if (comparison > 0) {
                            page.stateName="new"; page.message="Nueva versión disponible · "+page.releaseTag
                        } else {
                            page.stateName="current"; page.message="Tu versión está al día."
                        }
                    }
                } catch (error) {
                    page.stateName="error"; page.message="No se pudo completar la consulta."
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) console.warn("V-Shell: actualización:",text.trim())
        }

    }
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
            SettingAction {
                theme: page.theme
                label: "Buscar actualizaciones"
                description: "Consultar la última versión publicada en GitHub"
                trailing: check.running ? "…" : "›"
                enabled: !check.running
                onTriggered: page.checkUpdates()
            }
            Text {
                width: parent.width; visible: !!text
                text: page.message
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16; wrapMode: Text.WordWrap
            }
            SettingAction {
                theme: page.theme
                visible: page.stateName === "new"
                label: "Ver actualización"
                description: page.releaseTag
                onTriggered: Qt.openUrlExternally("https://github.com/"+Info.repository+"/releases")
            }
        }
    }
}
