pragma ComponentBehavior: Bound
import QtQuick

// Explicit development mode. A disconnected simulator never falls back to host controls.
Item {
    id: client
    visible: false
    required property string baseUrl
    readonly property bool simulationEnabled: baseUrl.length > 0
    readonly property bool valid: /^http:\/\/127\.0\.0\.1:[0-9]+\/?$/.test(baseUrl)
    property var snapshot: null
    property bool fetching: false
    readonly property var entries: snapshot && snapshot.notifications ? snapshot.notifications.entries : []
    function refresh() {
        if (!simulationEnabled || !valid || fetching) return
        fetching=true
        const request=new XMLHttpRequest()
        request.open("GET", baseUrl.replace(/\/$/,"")+"/api/state")
        request.onreadystatechange=function() {
            if (request.readyState !== XMLHttpRequest.DONE) return
            client.fetching=false
            if (request.status === 200) {
                try { client.snapshot=JSON.parse(request.responseText) } catch (ignored) { client.snapshot=null }
            } else client.snapshot=null
        }
        request.send()
    }
    function post(path, payload) {
        if (!simulationEnabled || !valid || !/^\/api\/[a-z/]+$/.test(path)) return
        const request=new XMLHttpRequest()
        request.open("POST",baseUrl.replace(/\/$/,"")+path)
        request.setRequestHeader("Content-Type","application/json")
        request.onreadystatechange=function() {
            if (request.readyState === XMLHttpRequest.DONE) client.refresh()
        }
        request.send(JSON.stringify(payload || ({})))
    }
    function dismiss(entry) { if (entry) post("/api/notifications/dismiss",{id:entry.id}) }
    Timer { interval: 700; repeat: true; running: client.simulationEnabled; onTriggered: client.refresh() }
    Component.onCompleted: refresh()
}
