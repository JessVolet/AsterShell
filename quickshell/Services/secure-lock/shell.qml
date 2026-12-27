pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick

ShellRoot {
    id: root
    signal navigation(string code)
    property var config: {
        try { return JSON.parse(Quickshell.env("V_SHELL_LOCK_CONFIG") || "{}") }
        catch (error) { return {} }
    }
    readonly property bool authenticated: authenticator.authenticated
    function submit(response) { authenticator.submit(response) }

    LockInputClient {
        id: controllerBackend
    }
    GamepadInput {
        backend: controllerBackend
        active: lock.secure && !root.authenticated
        onPressed: function(code) { root.navigation(code) }
    }

    LockAuthenticator {
        id: authenticator
        onSucceeded: finish.start()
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
                prompt: authenticator.prompt
                feedback: authenticator.feedback
                busy: authenticator.busy
                authenticated: root.authenticated
                controller: root
                onSubmitted: function(response) { authenticator.feedback=""; root.submit(response) }
            }
        }
    }
}
