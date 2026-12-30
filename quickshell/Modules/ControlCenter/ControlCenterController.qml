pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import "../../Services/System"
import "ControlCenterState.js" as State

// Hardware access stays here. Missing providers never change host state in simulation.
Item {
    id: ctl
    visible: false
    required property var services
    required property var preferences
    property var notificationService: null
    property bool runningPanel: false
    property var backgroundApps: []
    property bool appListAvailable: false
    signal applicationFocused()
    signal powerRequested(string action)

    function readApplications() {
        if (hostWritesAllowed && runningPanel && !windowRead.running)
            windowRead.running=true
    }
    function focusApplication(id) {
        if (!hostWritesAllowed || windowFocus.running || !/^[0-9]+$/.test(String(id))) return
        windowFocus.command=["niri","msg","action","focus-window","--id",String(id)]
        windowFocus.running=true
    }
    Process {
        id: windowRead
        command: ["niri","msg","--json","windows"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const windows=JSON.parse(text)
                    if (!Array.isArray(windows)) throw Error("Invalid window list")
                    ctl.backgroundApps=windows.filter(function(w) {
                        return w && /^[0-9]+$/.test(String(w.id)) &&
                            !/aster.?shell/i.test((w.app_id || "")+" "+(w.title || ""))
                    }).map(function(w) {
                        const app=w.app_id || ""
                        return {id:String(w.id), title:w.title || app || "Ventana",
                            appId:app, icon:app ? (Quickshell.iconPath(app, "application-x-executable") || "") : ""}
                    })
                    ctl.appListAvailable=true
                } catch (error) {
                    ctl.backgroundApps=[]; ctl.appListAvailable=false
                }
            }
        }
        onExited: function(code) { if (code !== 0) { ctl.backgroundApps=[]; ctl.appListAvailable=false } }
    }
    Process {
        id: windowFocus
        onExited: function(code) {
            if (code === 0) ctl.applicationFocused()
            else ctl.message="No se pudo activar la ventana."
        }
    }
    Timer {
        interval: 15000; repeat: true
        running: ctl.runningPanel && ctl.hostWritesAllowed
        onTriggered: ctl.readApplications()
    }

    readonly property bool simulated: !!services.simulated
    readonly property bool hostWritesAllowed: !simulated && Quickshell.env("ASTER_ISOLATED_NIRI") !== "1"
    readonly property real volume: services.volume
    readonly property bool muted: services.muted
    readonly property bool audioAvailable: services.audioAvailable
    readonly property int batteryPercent: services.hasBattery ? Math.round(services.batteryLevel*100) : -1
    readonly property var batteryDevice: UPower.displayDevice
    readonly property int batteryHealth: !simulated && batteryDevice.ready && batteryDevice.healthSupported ?
        Math.round(batteryDevice.healthPercentage*100) : -1
    readonly property string batteryEstimate: {
        if (simulated || !batteryDevice.ready) return ""
        const seconds=batteryDevice.state === UPowerDeviceState.Charging ? batteryDevice.timeToFull :
            batteryDevice.state === UPowerDeviceState.Discharging ? batteryDevice.timeToEmpty : 0
        if (seconds <= 0) return ""
        const minutes=Math.max(1,Math.round(seconds/60))
        return Math.floor(minutes/60)+" h "+(minutes%60)+" min"
    }
    readonly property real brightness: brightnessPending ? desiredBrightness : liveBrightness
    property real liveBrightness: 0
    property bool brightnessPending: false
    property int brightnessRevision: 0
    property int writeRevision: 0
    property bool brightnessAvailable: false
    property string brightnessDevice: ""
    readonly property bool autoBrightness: false
    property bool profilesAvailable: false
    readonly property string thermalProfile: simulated && services.simulatedBattery ?
        ({"power-saver":"quiet",balanced:"balanced",performance:"performance"}[services.simulatedBattery.profile] || "balanced") :
        !profilesAvailable ? "unknown" : PowerProfiles.profile === PowerProfile.PowerSaver ? "quiet" :
        PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"
    readonly property string profileLabel: ({"quiet":"Ahorro",balanced:"Equilibrado",performance:"Rendimiento"}[thermalProfile] || "No disponible")
    property var tileOrder: State.normalizeOrder(readOrder())
    property string message: ""
    property string wifiName: ""
    property int wifiSignal: 0
    property var networks: []
    readonly property var simulatedNetwork: simulated && services.simulatedState ? services.simulatedState.network : null
    readonly property var networkRows: simulated ? (simulatedNetwork ? simulatedNetwork.networks || [] : []).map(function(n) {
        return {id:"ssid:"+n.ssid,name:n.ssid,label:n.ssid+" · "+n.signal+"%",active:!!n.active}
    }) : networks
    property string ethernetName: ""
    signal passwordRequested(string id)
    property var bluetoothDevices: []
    property bool bluetoothKnown: false
    property bool bluetoothOn: false
    property bool scanning: false
    property bool nightAvailable: false
    property bool nightOn: false
    property bool airplaneOn: false
    property var radiosToRestore: []
    property bool radioAvailable: false
    readonly property bool wifiKnown: network.wifiState !== "unknown"
    readonly property bool wifiOn: network.wifiState === "enabled"
    readonly property var outputs: simulated ? [] : Pipewire.nodes.values.filter(n => !n.isStream && n.isSink && (n.type & PwNodeType.Audio)!==0)
    readonly property string audioName: !audioAvailable ? "Sin salida disponible" :
        simulated ? "Salida simulada" : services.audioSink ? services.audioSink.description || services.audioSink.name : "Salida de audio"
    readonly property var tilesModel: tileOrder.map(function(id) { return ctl.tile(id) })
    readonly property var quickActionsModel: [
        {id:"steam", label:"Steam Big Picture", icon:"library.games", available:hostWritesAllowed && !!Quickshell.env("NIRI_SOCKET") && !!Quickshell.env("VSHELL_EXECUTABLE")},
        {id:"dnd", label:"No molestar", icon:"notification.quiet", available:!!notificationService && !simulated, active:preferences.doNotDisturb},
        {id:"night", label:"Luz nocturna", icon:"control.night", available:nightAvailable && hostWritesAllowed, active:nightOn},
        {id:"shot", label:"Captura", icon:"media.screenshot", available:true},
        {id:"fan", label:"Ventilador", icon:"control.fan", available:false},
        {id:"air", label:"Modo avión", icon:"control.airplane", available:radioAvailable && hostWritesAllowed, active:airplaneOn}
    ]
    function readOrder() {
        try { return JSON.parse(preferences.controlCenterOrderJson || "[]") } catch (e) { return [] }
    }
    function tile(id) {
        switch (id) {
        case "wifi": return {id:id,title:"Red",icon:"network.wifi",active:wifiOn,
            subtitle:!wifiKnown ? "No disponible" : !wifiOn ? "Wi-Fi apagado" :
                simulatedNetwork && simulatedNetwork.ssid ? simulatedNetwork.ssid+" · "+simulatedNetwork.signal+"%" :
                wifiName ? wifiName+" · "+wifiSignal+"%" : "Wi-Fi encendido"}
        case "bt": return {id:id,title:"Bluetooth",icon:"network.bluetooth",active:bluetoothOn,
            subtitle:!bluetoothKnown ? "No disponible" : !bluetoothOn ? "Apagado" :
                (bluetoothDevices.find(function(d) { return d.connected }) || {}).name || "Sin conexión"}
        case "tdp": return {id:id,title:"Energía",icon:"power.battery",active:profilesAvailable || simulated,subtitle:profileLabel}
        default: return {id:"audio",title:"Salida de audio",icon:"media.volume",active:audioAvailable && !muted,subtitle:audioName}
        }
    }
    function reorderTile(from,to) {
        tileOrder = State.moveOrder(tileOrder,from,to)
        preferences.controlCenterOrderJson = JSON.stringify(tileOrder)
    }
    function setBrightness(v) {
        if (!brightnessAvailable || !hostWritesAllowed) return
        desiredBrightness = State.clamp(v)
        brightnessPending=true
        ++brightnessRevision
        brightnessWriteDelay.restart()
    }
    property real desiredBrightness: 0
    function toggleAutoBrightness() { message = "Brillo automático no disponible en este dispositivo." }
    function setVolume(v) { if (audioAvailable && (simulated || hostWritesAllowed)) services.setVolume(State.clamp(v)) }
    function toggleMute() { if (audioAvailable && (simulated || hostWritesAllowed)) services.setMuted(!muted) }
    function quickAction(id) {
        if (id === "steam" && hostWritesAllowed && !steamLaunch.running && Quickshell.env("VSHELL_EXECUTABLE")) {
            steamLaunch.running = true
        } else if (id === "dnd" && notificationService && !simulated)
            preferences.doNotDisturb = !preferences.doNotDisturb
        else if (id === "night" && nightAvailable && hostWritesAllowed) {
            if (nightProcess.running) {
                stoppingNight=true
                nightProcess.running=false
            } else {
                stoppingNight=false
                nightProcess.running=true
            }
        } else if (id === "air" && radioAvailable && hostWritesAllowed && !radioWrite.running) {
            if (!airplaneOn) {
                radiosToRestore=radioUnblocked.slice()
                if (!radiosToRestore.length) { message="No hay radios activos para desactivar."; return }
            }
            radioTurningOn=!airplaneOn
            radioQueue=radiosToRestore.slice()
            radioSucceeded=[]
            nextRadio()
        }
    }
    Process {
        id: steamLaunch
        command: [Quickshell.env("VSHELL_EXECUTABLE") || "", "helper", "workspace", "steam"]
        stderr: StdioCollector { id: steamError }
        onExited: function(code) {
            if (code !== 0) ctl.message = steamError.text.trim() || "No se pudo iniciar Steam Big Picture."
        }
    }
    property var radioUnblocked: []
    Process {
        id: nightProbe
        command: ["which","gammastep"]
        onExited: function(code) { ctl.nightAvailable=code === 0 }
    }
    property bool stoppingNight: false
    Process {
        id: nightProcess
        command: ["gammastep","-m","wayland","-t","4200:4200"]
        onStarted: ctl.nightOn=true
        onExited: function(code) {
            ctl.nightOn=false
            if (!ctl.stoppingNight) ctl.message="No se pudo activar la luz nocturna en este compositor."
            ctl.stoppingNight=false
        }
    }
    property bool radioTurningOn: false
    property var radioQueue: []
    property var radioSucceeded: []
    function nextRadio() {
        if (!radioQueue.length) {
            if (radioTurningOn) {
                radiosToRestore=radiosToRestore.filter(function(id) { return !radioSucceeded.includes(id) })
                airplaneOn=radiosToRestore.length > 0
            } else {
                radiosToRestore=radioSucceeded.slice()
                airplaneOn=radiosToRestore.length > 0
            }
            radioRead.running=true
            return
        }
        const queue=radioQueue.slice(), id=queue.shift()
        radioQueue=queue
        radioCurrent=id
        radioWrite.command=["rfkill",radioTurningOn ? "block" : "unblock",id]
        radioWrite.running=true
    }
    property string radioCurrent: ""
    Process {
        id: radioRead
        command: ["rfkill","--raw","--noheadings","--output","ID,TYPE,SOFT,HARD"]
        stdout: StdioCollector {
            onStreamFinished: {
                const ids=[]
                let found=false
                for (const line of text.split("\n")) {
                    const f=line.trim().split(/\s+/)
                    if (f.length < 4 || !/^[0-9]+$/.test(f[0]) || !["wlan","bluetooth","wwan"].includes(f[1])) continue
                    found=true
                    if (f[2] === "unblocked" && f[3] === "unblocked") ids.push(f[0])
                }
                ctl.radioAvailable=found
                ctl.radioUnblocked=ids
            }
        }
    }
    Process {
        id: radioWrite
        onExited: function(code) {
            if (code === 0) ctl.radioSucceeded=ctl.radioSucceeded.concat([ctl.radioCurrent])
            else ctl.message="No se pudo cambiar uno de los radios."
            Qt.callLater(ctl.nextRadio)
        }
    }
    function powerAction(action) {
        const commands = {suspender:"suspend", reiniciar:"reboot", apagar:"poweroff"}
        if (simulated || Quickshell.env("ASTER_ISOLATED_NIRI") === "1" || !commands[action]) {
            message = "Acción de energía deshabilitada en la sesión de prueba."
            return
        }
        powerRequested(commands[action])
    }
    function toggleTile(id) {
        if (!simulated && !hostWritesAllowed) { message="Control del sistema deshabilitado en la sesión de prueba."; return }
        if (id === "wifi" && wifiKnown) network.setWifi(!wifiOn)
        else if (id === "bt" && bluetoothKnown && !simulated) {
            btWrite.command = ["bluetoothctl","power",bluetoothOn ? "off" : "on"]; btWrite.running = true
        } else if (id === "audio") toggleMute()
        else if (id === "tdp") selectDetailItem("tdp",thermalProfile === "quiet" ? "balanced" : "quiet")
        else message = "Servicio no disponible."
    }
    function selectDetailItem(id, value) {
        if (!simulated && !hostWritesAllowed) { message="Control del sistema deshabilitado en la sesión de prueba."; return }
        if (id === "tdp" && (profilesAvailable || simulated)) {
            if (simulated) services.simulator.post("/api/battery",{profile: value === "quiet" ? "power-saver" : value})
            else if (value === "quiet") PowerProfiles.profile = PowerProfile.PowerSaver
            else if (value === "balanced") PowerProfiles.profile = PowerProfile.Balanced
            else if (value === "performance" && PowerProfiles.hasPerformanceProfile) PowerProfiles.profile = PowerProfile.Performance
        } else if (id === "audio") {
            const node = outputs.find(function(n) { return String(n.id) === value })
            if (node) Pipewire.preferredDefaultAudioSink = node
        } else if (id === "bt" && !simulated) {
            if (value === "scan") { scan(); return }
            const device = bluetoothDevices.find(function(d) { return d.id === value })
            if (device && !btWrite.running) {
                btWrite.command = ["bluetoothctl",device.connected ? "disconnect" : device.paired ? "connect" : "pair",device.id]
                btWrite.running = true
            }
        } else if (id === "wifi" && value === "toggle") toggleTile("wifi")
        else if (id === "bt" && value === "toggle") toggleTile("bt")
        else if (id === "wifi" && value === "scan" && !simulated && wifiOn && !wifiScan.running) wifiScan.running = true
        else if (id === "wifi" && value.startsWith("ssid:")) {
            const entry = networkRows.find(function(n) { return n.id === value })
            if (simulated && entry) {
                services.simulator.post("/api/network",{connected:true,ssid:entry.name,
                    signal:Number(entry.label.match(/[0-9]+(?=%$)/) || 0),security:"--"})
                return
            }
            if (entry && entry.enterprise) message = "Esta red requiere configuración empresarial en Ajustes de red."
            else if (entry && entry.secure) passwordRequested(value)
            else if (entry) connectNetwork(value,"")
        }
    }
    property string pendingPassword: ""
    function connectNetwork(id,password) {
        const entry=networks.find(function(n) { return n.id === id })
        if (!entry || wifiWrite.running || !hostWritesAllowed) return
        pendingPassword=password || ""
        wifiWrite.stdinEnabled=!!pendingPassword
        wifiWrite.command=pendingPassword
            ? ["nmcli","--ask","--wait","20","device","wifi","connect",entry.name]
            : ["nmcli","--wait","20","device","wifi","connect",entry.name]
        wifiWrite.running=true
    }
    function getDetailModel(id) {
        if (id === "tdp") return [
            {id:"quiet",label:"Ahorro",active:thermalProfile === "quiet",available:profilesAvailable || simulated},
            {id:"balanced",label:"Equilibrado",active:thermalProfile === "balanced",available:profilesAvailable || simulated},
            {id:"performance",label:"Rendimiento",active:thermalProfile === "performance",
                available:simulated || (profilesAvailable && PowerProfiles.hasPerformanceProfile)}]
        if (id === "wifi") return [{id:"toggle",label:"Wi-Fi",active:wifiOn,kind:"switch",available:wifiKnown},
            {id:"scan",label:"Buscar redes",active:false,available:wifiOn && !simulated}].concat(networkRows)
        if (id === "bt") {
            const sorted=bluetoothDevices.slice().sort(function(a,b) { return Number(b.paired)-Number(a.paired) })
            return [{id:"toggle",label:"Bluetooth",active:bluetoothOn,kind:"switch",available:bluetoothKnown},
                {id:"scan",label:scanning ? "Escaneando…" : "Buscar dispositivos",available:bluetoothOn && !scanning}]
                .concat(sorted.map(function(d,i) {
                    const previous=i > 0 ? sorted[i-1] : null
                    return Object.assign({},d,{label:d.name+(d.connected ? " · Conectado" : ""),
                        group:!previous || previous.paired !== d.paired ? (d.paired ? "Emparejados" : "Disponibles") : ""})
                }))
        }
        if (id === "audio" && simulated) return audioAvailable ? [{id:"simulated",label:audioName,active:true,available:false}] : []
        if (id === "audio") return outputs.map(function(n) {
            return {id:String(n.id),label:n.description || n.name,active:n === services.audioSink}
        })
        return []
    }
    function refresh() {
        if (simulated || !hostWritesAllowed) return
        network.refresh()
        if (!brightnessRead.running) brightnessRead.running = true
        if (!profileProbe.running) profileProbe.running = true
        if (!btProbe.running) btProbe.running = true
        if (!ethernetRead.running) ethernetRead.running = true
        if (!nightProbe.running) nightProbe.running = true
        if (!radioRead.running) radioRead.running = true
        if (wifiOn && !wifiScan.running) wifiScan.running = true
    }
    function parseFields(line) {
        let fields = [], part = "", escaped = false
        for (const c of line) {
            if (escaped) { part += c; escaped = false }
            else if (c === "\\") escaped = true
            else if (c === ":") { fields.push(part); part = "" }
            else part += c
        }
        fields.push(part)
        return fields
    }
    onRunningPanelChanged: if (runningPanel) { refresh(); readApplications() }
    NetworkControl { id: network; simulator: ctl.services.simulator; active: ctl.runningPanel && (ctl.simulated || ctl.hostWritesAllowed) }
    Process {
        id: brightnessRead
        command: [Quickshell.env("VSHELL_EXECUTABLE") || "", "helper", "brightness-info"]
        stdout: StdioCollector {
            onStreamFinished: {
                let devices = []
                try { devices = JSON.parse(text) || [] } catch (_) {}
                const device = devices.find(function(d) {
                    return d && d.name && d.maximum > 0 && d.current >= 0 && d.current <= d.maximum
                })
                ctl.brightnessDevice = device ? device.name : ""
                ctl.brightnessAvailable = !!device && ctl.hostWritesAllowed
                if (device) ctl.liveBrightness = device.current / device.maximum
                if (!brightnessWrite.running && !brightnessWriteDelay.running && ctl.writeRevision === ctl.brightnessRevision)
                    ctl.brightnessPending=false
            }
        }
        onExited: function(code) {
            if (code !== 0) {
                ctl.brightnessAvailable = false
                ctl.brightnessPending = false
                ctl.message = "No se pudo consultar el brillo de pantalla."
            }
        }
    }
    Timer {
        id: brightnessWriteDelay
        interval: 90
        onTriggered: {
            if (!brightnessWrite.running) {
                ctl.writeRevision=ctl.brightnessRevision
                brightnessWrite.command = [Quickshell.env("VSHELL_EXECUTABLE") || "", "helper",
                    "brightness-set", ctl.brightnessDevice, String(Math.round(ctl.desiredBrightness*100))]
                brightnessWrite.running = true
            } else restart()
        }
    }
    Process {
        id: brightnessWrite
        onExited: function(code) {
            if (code !== 0) ctl.message = "No se pudo ajustar el brillo."
            if (ctl.writeRevision !== ctl.brightnessRevision) brightnessWriteDelay.restart()
            else if (!brightnessRead.running) brightnessRead.running = true
        }
    }
    Process {
        id: profileProbe
        command: ["busctl","--system","--no-pager","--no-legend","list"]
        stdout: StdioCollector {
            onStreamFinished: ctl.profilesAvailable = /(^|\n)(net\.hadess\.PowerProfiles|org\.freedesktop\.UPower\.PowerProfiles)\s/.test(text)
        }
    }
    Process {
        id: wifiScan
        command: ["nmcli","-t","-f","IN-USE,SIGNAL,SECURITY,SSID","device","wifi","list","--rescan","auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = []
                let name = "", strength = 0
                for (const line of text.split("\n")) {
                    const f = ctl.parseFields(line)
                    if (f.length < 4 || !f[3]) continue
                    if (f[0] === "*") { name = f[3]; strength = Number(f[1]) || 0 }
                    const row = {id:"ssid:"+f[3],label:f[3]+" · "+(Number(f[1]) || 0)+"%",active:f[0] === "*",secure:!!f[2] && f[2] !== "--",enterprise:f[2].includes("802.1X"),name:f[3]}
                    if (!rows.some(function(r) { return r.id === row.id })) rows.push(row)
                }
                ctl.networks = rows; ctl.wifiName = name; ctl.wifiSignal = strength
            }
        }
    }
    onWifiOnChanged: {
        if (!wifiOn) { networks = []; wifiName = "" }
        else if (runningPanel && hostWritesAllowed && !wifiScan.running) wifiScan.running = true
    }
    Process {
        id: wifiWrite
        onStarted: {
            if (ctl.pendingPassword) { write(ctl.pendingPassword+"\n"); ctl.pendingPassword="" }
        }
        onExited: function(code) {
            ctl.pendingPassword=""
            if (code !== 0) ctl.message = "No se pudo conectar a la red."
            wifiScan.running = true
        }
    }
    Process {
        id: ethernetRead
        command: ["nmcli","-t","-f","DEVICE,TYPE,STATE","device","status"]
        stdout: StdioCollector {
            onStreamFinished: {
                let name=""
                for (const line of text.split("\n")) {
                    const f=ctl.parseFields(line)
                    if (f.length >= 3 && f[1] === "ethernet" && f[2] === "connected") { name=f[0]; break }
                }
                ctl.ethernetName=name
            }
        }
    }
    Process {
        id: btProbe
        command: ["bluetoothctl","show"]
        stdout: StdioCollector {
            onStreamFinished: {
                ctl.bluetoothKnown = /Controller [0-9A-F:]{17}/i.test(text)
                ctl.bluetoothOn = /Powered:\s*yes/i.test(text)
            }
        }
        onExited: function(code) { if (code !== 0) { ctl.bluetoothKnown = false; ctl.bluetoothOn = false } }
        onRunningChanged: if (!running && ctl.bluetoothOn && !btList.running) btList.running = true
    }
    Process {
        id: btList
        command: ["bluetoothctl","devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = []
                for (const line of text.split("\n")) {
                    const m = /^Device ([0-9A-F:]{17}) (.+)$/i.exec(line)
                    if (m) rows.push({id:m[1],name:m[2],label:m[2],paired:false,connected:false,active:false})
                }
                ctl.bluetoothDevices = rows
            }
        }
        onRunningChanged: if (!running && !btPaired.running) btPaired.running = true
    }
    Process {
        id: btPaired
        command: ["bluetoothctl","devices","Paired"]
        stdout: StdioCollector {
            onStreamFinished: {
                const paired = text.toUpperCase()
                ctl.bluetoothDevices = ctl.bluetoothDevices.map(function(d) {
                    return Object.assign({},d,{paired:paired.includes(d.id.toUpperCase())})
                })
            }
        }
        onRunningChanged: if (!running && !btConnected.running) btConnected.running = true
    }
    Process {
        id: btConnected
        command: ["bluetoothctl","devices","Connected"]
        stdout: StdioCollector {
            onStreamFinished: {
                const connected = text.toUpperCase()
                ctl.bluetoothDevices = ctl.bluetoothDevices.map(function(d) {
                    return Object.assign({},d,{connected:connected.includes(d.id.toUpperCase()),
                        active:connected.includes(d.id.toUpperCase())})
                })
            }
        }
    }
    property bool scanBluetooth: false
    function scan() {
        if (bluetoothOn && hostWritesAllowed && !btScan.running) btScan.running = true
    }
    Process {
        id: btScan
        command: ["bluetoothctl","--timeout","8","scan","on"]
        onRunningChanged: {
            ctl.scanning = running
            if (!running && ctl.runningPanel && !btList.running) btList.running = true
        }
    }
    Process {
        id: btWrite
        onExited: function(code) {
            if (code !== 0) ctl.message = "No se pudo cambiar el estado de Bluetooth."
            if (!btProbe.running) btProbe.running = true
        }
    }
}
