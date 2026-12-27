pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Services.UPower
import Quickshell.Io

Item {
    id: page
    required property var theme
    signal backRequested()
    readonly property var device: UPower.displayDevice
    readonly property bool present: device.ready && device.isPresent
    readonly property real level: present ? Math.max(0, Math.min(1, device.percentage)) : 0
    readonly property bool charging: present && device.state === UPowerDeviceState.Charging
    readonly property bool discharging: present && device.state === UPowerDeviceState.Discharging
    readonly property real seconds: charging ? device.timeToFull : discharging ? device.timeToEmpty : 0
    readonly property string stateText: !present ? "Sin batería detectada" :
        charging ? "Cargando" : discharging ? "En uso" :
        device.state === UPowerDeviceState.FullyCharged ? "Carga completa" :
        device.state === UPowerDeviceState.PendingCharge ? "Carga pendiente" :
        device.state === UPowerDeviceState.PendingDischarge ? "Descarga pendiente" : "Estado desconocido"
    function duration(seconds) {
        if (seconds <= 0) return "Estimación no disponible"
        const minutes = Math.max(1, Math.round(seconds/60))
        return Math.floor(minutes/60) + " h " + (minutes%60) + " min"
    }
    property bool profilesAvailable: false
    Process {
        id: probe
        command: ["busctl", "--system", "--no-pager", "--no-legend", "list"]
        stdout: StdioCollector {
            onStreamFinished: page.profilesAvailable = /(^|\n)(net\.hadess\.PowerProfiles|org\.freedesktop\.UPower\.PowerProfiles)\s/.test(text)
        }
    }
    onVisibleChanged: if (visible) probe.running = true

    Rectangle {
        x: 24; y: 20; width: 52; height: 52; radius: 26
        readonly property bool gamepadFocusable: true
        function gamepadActivate() { page.backRequested() }
        border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.primary
        color: page.theme.colors.surface_container_high
        Text { anchors.centerIn: parent; text: "‹"; font.pixelSize: 34; color: page.theme.colors.on_surface }
        MouseArea { anchors.fill: parent; onClicked: page.backRequested() }
    }
    Text {
        x: 90; y: 26; text: "Energía"
        font.pixelSize: 28; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
    }
    Rectangle {
        id: chargeCard
        x: 24; y: 92; width: parent.width-48; height: 155; radius: 24
        color: page.theme.colors.secondary_container
        clip: true
        Rectangle {
            width: parent.width*page.level; height: parent.height; radius: 24
            color: page.theme.colors.primary_container
            Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
        }
        Text {
            x: 20; y: 15; text: page.stateText
            color: page.level > 0 ? page.theme.colors.on_primary_container : page.theme.colors.on_secondary_container
            font.pixelSize: 18
        }
        Text {
            x: 18; y: 53; text: page.present ? Math.round(page.level*100)+"%" : "—"
            color: page.theme.colors.on_primary_container
            font.pixelSize: 62; font.weight: Font.Medium
        }
    }
    Text {
        x: 24; y: 263
        text: page.charging ? "Tiempo hasta carga completa" : "Autonomía restante"
        color: page.theme.colors.on_surface_variant; font.pixelSize: 16
    }
    Text {
        x: 24; y: 286; text: page.duration(page.seconds)
        color: page.theme.colors.on_surface; font.pixelSize: 22; font.weight: Font.DemiBold
    }
    Text {
        x: 24; y: 330; text: "Perfil de rendimiento"
        color: page.theme.colors.on_surface; font.pixelSize: 19; font.weight: Font.DemiBold
    }
    Row {
        x: 24; y: 360; spacing: 8
        Repeater {
            model: [
                {label:"Ahorro", value:PowerProfile.PowerSaver},
                {label:"Equilibrado", value:PowerProfile.Balanced},
                {label:"Rendimiento", value:PowerProfile.Performance}
            ]
            delegate: Rectangle {
                id: option
                readonly property bool gamepadFocusable: usable
                function gamepadActivate() { if (usable) PowerProfiles.profile = modelData.value }
                border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.on_surface
                required property var modelData
                readonly property bool active: page.profilesAvailable && PowerProfiles.profile === modelData.value
                readonly property bool usable: page.profilesAvailable && (modelData.value !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
                width: 158; height: 48; radius: 24
                color: active ? page.theme.colors.primary : page.theme.colors.secondary_container
                opacity: usable ? 1 : 0.55
                Text {
                    anchors.centerIn: parent; text: option.modelData.label
                    color: option.active ? page.theme.colors.on_primary : page.theme.colors.on_secondary_container
                    font.pixelSize: 16; font.weight: Font.DemiBold
                }
                MouseArea {
                    anchors.fill: parent; enabled: option.usable
                    onClicked: PowerProfiles.profile = option.modelData.value
                }
            }
        }
    }
    Rectangle {
        x: 24; y: 426; width: parent.width-48; height: 64; radius: 20
        color: page.theme.colors.surface_container_high
        Text {
            anchors.centerIn: parent
            text: page.present && page.device.healthSupported && page.device.healthPercentage > 0
                  ? "Salud de batería  ·  " + Math.round(page.device.healthPercentage) + "%"
                  : "Salud de batería no disponible"
            color: page.theme.colors.on_surface; font.pixelSize: 17
        }
    }
    Text {
        x: 24; y: 410; visible: !page.profilesAvailable
        text: "Servicio de perfiles no disponible"
        color: page.theme.colors.on_surface_variant; font.pixelSize: 12
    }
}
