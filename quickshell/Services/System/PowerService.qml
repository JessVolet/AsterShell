import QtQuick
import Quickshell.Services.UPower

Item {
    visible: false
    readonly property bool available: UPower.displayDevice.ready && UPower.displayDevice.isPresent
    readonly property real level: available ? UPower.displayDevice.percentage : -1
    readonly property string label: available ? Math.round(level*100)+"% de carga" : "Sin batería detectada"
    readonly property string stateText: !available ? "Sin batería" :
        UPower.displayDevice.state === UPowerDeviceState.Charging ? "Cargando" :
        UPower.displayDevice.state === UPowerDeviceState.Discharging ? "En uso" :
        UPower.displayDevice.state === UPowerDeviceState.FullyCharged ? "Carga completa" : "Estado pendiente"
}
