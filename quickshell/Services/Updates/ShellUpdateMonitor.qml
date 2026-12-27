pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "../ShellInfo.js" as Info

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
    property string installAction: ""
    property string installMessage: ""
    property bool rollbackAvailable: false
    property bool sourceCheckout: false
    property bool previousWatchFiles: true
    property bool applying: false
    property bool restartAfterInstall: false
    readonly property bool busy: worker.running || applying || installer.running
    signal updateFound(string description)

    function reset() {
        stateName="idle"; message=""; detail=""; remoteCommit=""
    }
    function check(mode) {
        if (busy || !preferences.ready) return
        requestMode=mode
        stateName="checking"; message="Consultando GitHub…"; detail=""; remoteCommit=""
        const script=decodeURIComponent(Qt.resolvedUrl("../check_shell_release.py").toString().replace(/^file:\/\//,""))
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
    function runInstaller(action) {
        if (installer.running || worker.running) return
        const script=decodeURIComponent(Qt.resolvedUrl("../install_shell_update.py").toString().replace(/^file:\/\//,""))
        installAction=action
        if (action !== "status") {
            previousWatchFiles=Quickshell.watchFiles
            Quickshell.watchFiles=false
            applying=true
            installMessage=action === "rollback" ? "Restaurando versión anterior…" : "Descargando y aplicando…"
        }
        const target=requestMode === "commits" ? remoteCommit : detail
        installer.command=["python3",script,action].concat(action === "install" ? [requestMode,target] : [])
        installer.running=true
    }
    function installerResult(result) {
        if (installAction === "status") {
            rollbackAvailable=result.rollback === true
            sourceCheckout=result.sourceCheckout === true
            return
        }
        installMessage=result.error || result.message || "No se pudo completar la operación."
        if (result.reload) {
            restartAfterInstall=result.restart === true
            rollbackAvailable=installAction === "install"
            reloadTimer.restart()
        } else {
            applying=false
            Quickshell.watchFiles=previousWatchFiles
        }
    }
    Process {
        id: installer
        stdout: StdioCollector {
            onStreamFinished: {
                try { monitor.installerResult(JSON.parse(text)) }
                catch (error) {
                    if (monitor.installAction !== "status") {
                        monitor.applying=false
                        Quickshell.watchFiles=monitor.previousWatchFiles
                        monitor.installMessage="El instalador no pudo completar la operación."
                    }
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) console.warn("V-Shell: instalador:",text.trim())
        }
    }
    Timer {
        id: reloadTimer
        interval: 700
        onTriggered: {
            if (monitor.restartAfterInstall) restartProcess.running=true
            else Quickshell.reload(true)
        }
    }
    Process {
        id: restartProcess
        command: [Quickshell.env("VSHELL_UPDATE_BINARY") || "", "restart"]
        onExited: function(exitCode, exitStatus) {
            if (exitCode !== 0) {
                monitor.applying=false
                Quickshell.watchFiles=monitor.previousWatchFiles
                monitor.installMessage="La actualización se compiló. Reinicia V-Shell para aplicarla."
            }
        }
    }
    Connections {
        target: Quickshell
        function onReloadFailed(errorString) {
            if (monitor.installAction !== "status") {
                Quickshell.watchFiles=monitor.previousWatchFiles
                monitor.applying=false
                monitor.installMessage="No se pudo recargar. Puedes restaurar la versión anterior."
            }
        }
    }
    Component.onCompleted: {
        runInstaller("status")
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
