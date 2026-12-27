pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Io
import QtQuick

ShellRoot {
    id: root
    property var config: {
        try { return JSON.parse(Quickshell.env("V_SHELL_LOCK_CONFIG") || "{}") }
        catch (error) { return {} }
    }
    property string prompt: "Contraseña"
    property string feedback: ""
    property bool authenticated: false

    function submit(response) {
        if (authenticated || !response.length) return
        if (pam.active) {
            if (pam.responseRequired) pam.respond(response)
        } else {
            // Keep the response only until PAM requests its first prompt.
            pending = response
            if (!pam.start()) { pending=""; feedback="No se pudo iniciar PAM." }
        }
    }
    property string pending: ""
    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (responseRequired) {
                root.prompt=message || "Contraseña"
                if (root.pending.length) {
                    const response=root.pending
                    root.pending=""
                    respond(response)
                }
            } else if (messageIsError) root.feedback=message
        }
        onCompleted: function(result) {
            root.pending=""
            root.prompt="Contraseña"
            if (result === PamResult.Success) {
                root.authenticated=true
                finish.start()
            } else root.feedback="No se pudo autenticar. Inténtalo de nuevo."
        }
    }
    Timer {
        id: finish
        interval: 180
        onTriggered: {
            if (socket.connected) {
                socket.write('{"op":"authenticated"}\n')
                socket.flush()
            }
            lock.locked=false
            shutdown.start()
        }
    }
    Timer { id: shutdown; interval: 250; onTriggered: Qt.quit() }
    Socket {
        id: socket
        path: Quickshell.env("V_SHELL_LOCK_SOCKET") || ""
        onConnectedChanged: if (connected && lock.secure) write('{"op":"secure"}\n')
    }
    Timer {
        interval: 1000; repeat: true
        running: !socket.connected && !!socket.path
        onTriggered: socket.connected=true
    }
    WlSessionLock {
        id: lock
        locked: true
        onSecureChanged: if (secure && socket.connected) socket.write('{"op":"secure"}\n')
        WlSessionLockSurface {
            LockFace {
                anchors.fill: parent
                config: root.config
                prompt: root.prompt
                feedback: root.feedback
                busy: pam.active
                authenticated: root.authenticated
                onSubmitted: function(response) { root.feedback=""; root.submit(response) }
            }
        }
    }
}
