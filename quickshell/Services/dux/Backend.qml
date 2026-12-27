pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.DCommon.Common as DC

// Dux shellapp IPC. Game data continues to use the separate Dconsole client.
Item {
    id: backend
    visible: false
    readonly property string socketPath: Quickshell.env("VSHELL_SOCKET") || ""
    readonly property bool connected: socket.linkUp
    property string version: ""
    property int sequence: 0
    property var pending: ({})

    function call(method, params, callback) {
        if (!connected) {
            if (callback) callback({error:"Supervisor desconectado"})
            return
        }
        const id = ++sequence
        if (callback) pending[id] = callback
        const request = {id:id, method:method}
        if (params) request.params = params
        socket.send(request)
    }
    function receive(line) {
        let message
        try { message = JSON.parse(line) }
        catch (error) { console.warn("Aster: respuesta IPC inválida", error); return }
        const callback = pending[message.id]
        if (!callback) return
        delete pending[message.id]
        callback(message.error ? {error:message.error} : (message.result || {}))
    }
    DC.DSocket {
        id: socket
        path: backend.socketPath
        connected: backend.socketPath !== ""
        parser: SplitParser { onRead: line => backend.receive(line) }
        onConnectionStateChanged: {
            if (!linkUp) {
                const callbacks = backend.pending
                backend.pending = ({})
                backend.version = ""
                for (const id in callbacks) callbacks[id]({error:"Supervisor desconectado"})
                return
            }
            backend.call("version", null, info => { backend.version = info.version || "" })
        }
    }
}
