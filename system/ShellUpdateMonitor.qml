pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import "ShellInfo.js" as Info

Item {
    id: monitor
    visible: false
    required property var preferences
    property string stateName: "idle"
    property string message: ""
    property string detail: ""
    property string remoteCommit: ""
    property string requestMode: ""
    property string lastNotified: ""
    readonly property bool busy: worker.running
    signal updateFound(string description)

    function reset() {
        stateName="idle"; message=""; detail=""; remoteCommit=""
    }
    function check(mode) {
        if (worker.running || !preferences.ready) return
        requestMode=mode
        stateName="checking"; message="Consultando GitHub…"; detail=""; remoteCommit=""
        const script=decodeURIComponent(Qt.resolvedUrl("check_shell_release.py").toString().replace(/^file:\/\//,""))
        worker.command=["python3",script,Info.repository].concat(mode === "commits" ? ["--commits"] : [])
        worker.running=true
    }
    function receive(result) {
        if (requestMode !== preferences.updateChannel) { reset(); return }
        if (result.error) {
            stateName="error"; message=result.error; return
        }
        if (requestMode === "commits") {
            if (result.status === "ahead" && /^[0-9a-f]{40}$/.test(result.remote || "")) {
                stateName="new"; remoteCommit=result.remote
                detail=String(result.count)+" commits · "+remoteCommit.slice(0,7)
                message="Hay cambios nuevos en main."
            } else if (result.status === "identical") {
                stateName="current"; message="Tu commit coincide con main."
            } else if (result.status === "behind") {
                stateName="local"; message="Tu copia local tiene commits por delante de main."
            } else if (result.status === "diverged") {
                stateName="local"; message="El historial local y main han divergido."
            } else {
                stateName="error"; message="No se pudo comparar el historial."
            }
        } else {
            const comparison=Info.compareVersions(result.tag,Info.version)
            detail=String(result.tag || "")
            if (comparison === null) {
                stateName="error"; message="La versión publicada no tiene formato x.y.z."
            } else if (comparison > 0) {
                stateName="new"; message="Nueva versión disponible · "+detail
            } else {
                stateName="current"; message="Tu versión está al día."
            }
        }
        if (stateName === "new") {
            const key=requestMode+":"+(remoteCommit || detail)
            if (key !== lastNotified) {
                lastNotified=key
                updateFound(message)
            }
        }
    }
    function openUpdate() {
        if (stateName !== "new") return
        const base="https://github.com/"+Info.repository
        Qt.openUrlExternally(requestMode === "commits" && remoteCommit
            ? base+"/commit/"+remoteCommit : base+"/releases")
    }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                try { monitor.receive(JSON.parse(text)) }
                catch (error) {
                    monitor.stateName="error"; monitor.message="No se pudo completar la consulta."
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) console.warn("V-Shell: actualización:",text.trim())
        }
    }
    Timer {
        id: initial
        interval: 3000
        onTriggered: monitor.check("commits")
    }
    Timer {
        interval: 30*60*1000
        running: monitor.preferences.ready && monitor.preferences.updateChannel === "commits"
        repeat: true
        onTriggered: monitor.check("commits")
    }
    Connections {
        target: monitor.preferences
        function onUpdateChannelChanged() {
            monitor.reset()
            if (monitor.preferences.updateChannel === "commits" && monitor.preferences.ready) initial.restart()
            else initial.stop()
        }
        function onReadyChanged() {
            if (monitor.preferences.ready && monitor.preferences.updateChannel === "commits") initial.restart()
        }
    }
}
