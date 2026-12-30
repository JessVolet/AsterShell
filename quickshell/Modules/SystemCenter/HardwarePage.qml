pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: page
    required property var theme
    property var backend: null
    property bool reduceMotion: false
    property bool showBack: true
    property bool loading: false
    property var snapshot: null
    property string statusText: ""
    readonly property string executable: Quickshell.env("VSHELL_EXECUTABLE") || ""
    signal backRequested()

    function formatBytes(value) {
        if (!value || value <= 0) return "No disponible"
        const units = ["B", "KiB", "MiB", "GiB", "TiB"]
        let amount = value
        let unit = 0
        while (amount >= 1024 && unit < units.length - 1) {
            amount /= 1024
            unit++
        }
        return (unit === 0 ? Math.round(amount) : amount.toFixed(1)) + " " + units[unit]
    }

    function refresh() {
        if (loading) return
        if (!executable) {
            statusText = "No se encontró el ejecutable de V-Shell para consultar el hardware."
            return
        }
        loading = true
        statusText = "Consultando información del sistema…"
        probe.running = true
    }

    onVisibleChanged: if (visible && !snapshot && !loading) refresh()

    Process {
        id: probe
        command: page.executable ? [page.executable, "helper", "hardware"] : []
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const report = JSON.parse(text)
                    page.snapshot = report
                    page.statusText = report.warnings && report.warnings.length
                        ? report.warnings.join(" ")
                        : "Lectura local de solo lectura."
                } catch (error) {
                    page.statusText = "No se pudo interpretar la información del sistema."
                }
                page.loading = false
            }
        }
        // qmllint disable signal-handler-parameters
        onExited: function(code) {
            if (code !== 0) {
                page.loading = false
                if (!page.snapshot) page.statusText = "No se pudo consultar la información del sistema."
            }
        }
        // qmllint enable signal-handler-parameters
    }

    Component.onCompleted: if (visible) refresh()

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
                width: parent.width
                spacing: 12

                Rectangle {
                    visible: page.showBack
                    width: visible ? 44 : 0
                    height: 44
                    radius: 22
                    color: page.theme.colors.surface_container_high
                    border.width: activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    readonly property bool gamepadFocusable: visible
                    function gamepadActivate() { page.backRequested() }
                    activeFocusOnTab: visible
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
                    text: "Hardware"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 30
                    font.weight: Font.Bold
                }
            }

            Text {
                width: parent.width
                text: "Información del dispositivo y espacio de los volúmenes montados."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }

            SettingAction {
                theme: page.theme
                label: page.loading ? "Consultando hardware…" : "Actualizar información"
                description: "Lectura local; no modifica dispositivos ni volúmenes."
                trailing: page.loading ? "…" : "↻"
                enabled: !page.loading
                onTriggered: page.refresh()
            }

            Text {
                width: parent.width
                visible: text.length > 0
                text: page.statusText
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }

            Flow {
                id: hardwareCards
                width: parent.width
                spacing: 12

                Repeater {
                    model: [
                        {
                            title: "Procesador",
                            primary: page.snapshot && page.snapshot.cpu.model
                                ? page.snapshot.cpu.model : "Modelo no publicado",
                            detail: page.snapshot && page.snapshot.cpu
                                ? page.snapshot.cpu.architecture + " · " + page.snapshot.cpu.logicalCores + " núcleos lógicos"
                                : "—"
                        },
                        {
                            title: "Memoria",
                            primary: page.snapshot && page.snapshot.memory
                                ? page.formatBytes(page.snapshot.memory.totalBytes) : "No disponible",
                            detail: page.snapshot && page.snapshot.memory
                                ? page.formatBytes(page.snapshot.memory.availableBytes) + " disponibles"
                                : "—"
                        }
                    ]

                    delegate: Rectangle {
                        id: hardwareCard
                        required property var modelData
                        width: Math.min(hardwareCards.width, Math.max(190, (hardwareCards.width - hardwareCards.spacing) / 2))
                        height: 122
                        radius: 20
                        color: page.theme.colors.surface_container

                        Column {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 7
                            Text {
                                width: parent.width
                                text: hardwareCard.modelData.title
                                color: page.theme.colors.on_surface_variant
                                font.pixelSize: 15
                            }
                            Text {
                                width: parent.width
                                text: hardwareCard.modelData.primary
                                color: page.theme.colors.on_surface
                                font.pixelSize: 19
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                text: hardwareCard.modelData.detail
                                color: page.theme.colors.on_surface_variant
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: "Discos detectados"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                visible: !page.snapshot || !page.snapshot.disks || page.snapshot.disks.length === 0
                text: page.snapshot ? "No se detectaron discos o no están disponibles en sysfs."
                                    : "Esperando información del sistema."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: page.snapshot && page.snapshot.disks ? page.snapshot.disks : []
                delegate: Rectangle {
                    id: diskRow
                    required property var modelData
                    width: body.width
                    height: diskDetails.implicitHeight + 26
                    radius: 16
                    color: page.theme.colors.surface_container_high

                    Column {
                        id: diskDetails
                        anchors.fill: parent
                        anchors.margins: 13
                        spacing: 4
                        Text {
                            width: parent.width
                            text: diskRow.modelData.name + (diskRow.modelData.model ? " · " + diskRow.modelData.model : "")
                            color: page.theme.colors.on_surface
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: page.formatBytes(diskRow.modelData.sizeBytes)
                                + (diskRow.modelData.removable ? " · Extraíble" : "")
                                + (diskRow.modelData.rotationalKnown
                                    ? (diskRow.modelData.rotational ? " · Mecánico" : " · Sin partes móviles")
                                    : "")
                            color: page.theme.colors.on_surface_variant
                            font.pixelSize: 14
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: "Volúmenes montados"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                visible: !page.snapshot || !page.snapshot.filesystems || page.snapshot.filesystems.length === 0
                text: page.snapshot ? "No hay volúmenes de almacenamiento disponibles."
                                    : "Esperando información del sistema."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: page.snapshot && page.snapshot.filesystems ? page.snapshot.filesystems : []
                delegate: Rectangle {
                    id: volume
                    required property var modelData
                    readonly property real usedRatio: modelData.totalBytes > 0
                        ? Math.max(0, Math.min(1, (modelData.totalBytes - modelData.availableBytes) / modelData.totalBytes))
                        : 0
                    width: body.width
                    height: volumeDetails.implicitHeight + 26
                    radius: 16
                    color: page.theme.colors.surface_container_high

                    Column {
                        id: volumeDetails
                        anchors.fill: parent
                        anchors.margins: 13
                        spacing: 6
                        Text {
                            width: parent.width
                            text: volume.modelData.target
                            color: page.theme.colors.on_surface
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            elide: Text.ElideMiddle
                        }
                        Text {
                            width: parent.width
                            text: volume.modelData.source + " · " + volume.modelData.type
                            color: page.theme.colors.on_surface_variant
                            font.pixelSize: 13
                            elide: Text.ElideMiddle
                        }
                        Rectangle {
                            width: parent.width
                            height: 8
                            radius: 4
                            color: page.theme.colors.secondary_container
                            Rectangle {
                                width: parent.width * volume.usedRatio
                                height: parent.height
                                radius: parent.radius
                                color: page.theme.colors.primary
                            }
                        }
                        Text {
                            width: parent.width
                            text: page.formatBytes(volume.modelData.totalBytes - volume.modelData.availableBytes)
                                + " usados · " + page.formatBytes(volume.modelData.availableBytes)
                                + " libres de " + page.formatBytes(volume.modelData.totalBytes)
                            color: page.theme.colors.on_surface_variant
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            Text {
                width: parent.width
                visible: page.snapshot && !!page.snapshot.kernel
                text: "Kernel · " + (page.snapshot ? page.snapshot.kernel : "")
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            RemovableStorage {
                width: parent.width
                theme: page.theme
            }
            LibraryStorage {
                width: parent.width
                theme: page.theme
                backend: page.backend
            }

        }
    }
}
