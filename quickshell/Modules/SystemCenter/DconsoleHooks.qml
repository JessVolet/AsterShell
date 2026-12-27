pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets" as Controls

Item {
    id: page
    anchors.fill: parent
    required property var theme
    required property var backend
    signal backRequested()
    property var hooks: []
    property string listRequest: ""
    property var operations: ({})
    property string message: ""

    function refresh() {
        if (!backend.connected || listRequest) return
        listRequest=backend.request("hooks.list")
    }
    function pending(name) {
        for (const id in operations) {
            const op=operations[id]
            if (op.name===name && op.action==="hooks.run") return true
        }
        return false
    }
    function command(name, cancel) {
        if (!backend.connected) return
        const action=cancel ? "hooks.cancel" : "hooks.run"
        const id=backend.request(action,{name:name})
        if (!id) return
        const next=Object.assign({},operations)
        next[id]={name:name,action:action}
        operations=next
        message=cancel ? "Cancelación solicitada." : "Tarea iniciada."
        refresh()
    }
    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: refresh()
    Timer {
        interval: 2000; repeat: true
        running: page.visible && page.backend.connected
        onTriggered: page.refresh()
    }
    Connections {
        target: page.backend
        function onConnectedChanged() {
            if (page.backend.connected) page.refresh()
            else {
                page.listRequest=""
                page.operations=({})
                page.hooks=[]
                page.message="Dconsole no está conectado."
            }
        }
        function onResponseReceived(id,action,data,error) {
            if (id===page.listRequest) {
                page.listRequest=""
                if (error) page.message=error
                else page.hooks=Array.isArray(data) ? data : []
                return
            }
            const op=page.operations[id]
            if (!op) return
            const next=Object.assign({},page.operations)
            delete next[id]
            page.operations=next
            page.message=error || (op.action==="hooks.cancel" ? "Cancelación solicitada." : "Tarea finalizada.")
            page.refresh()
        }
    }
    Controls.ActionChip {
        id: back
        x: 24; y: 20
        theme: page.theme; label: "Volver"
        onTriggered: page.backRequested()
    }
    Text {
        x: back.x+back.width+16; anchors.verticalCenter: back.verticalCenter
        text: "Tareas de Dconsole"
        font.pixelSize: 26; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
    }
    Flickable {
        id: scroll
        x: 24; y: 84; width: Math.max(0,parent.width-48); height: Math.max(0,parent.height-100)
        contentWidth: width; contentHeight: body.implicitHeight+16
        clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            width: scroll.width; spacing: 12
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: page.message || (!page.backend.connected ? "Dconsole no está conectado." :
                    page.hooks.length ? "Ejecuta o cancela tareas configuradas en Dconsole." : "No hay tareas configuradas.")
                color: page.theme.colors.on_surface_variant
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "Los comandos se configuran en Dconsole. Reinícialo para aplicar cambios."
                color: page.theme.colors.on_surface_variant
            }
            Repeater {
                model: page.hooks
                delegate: Column {
                    id: row
                    required property var modelData
                    width: body.width; spacing: 6
                    Text {
                        width: parent.width
                        text: row.modelData.name
                        font.pixelSize: 20; font.weight: Font.DemiBold
                        color: page.theme.colors.on_surface
                    }
                    Text {
                        width: parent.width; wrapMode: Text.WordWrap
                        text: (row.modelData.running ? "En ejecución" : "Inactiva")+
                            " · Cada "+row.modelData.interval_sec+" s"+
                            (row.modelData.heavy ? " · Pesada" : "")+
                            (row.modelData.last_exit ? " · "+row.modelData.last_exit : "")
                        color: page.theme.colors.on_surface_variant
                    }
                    Controls.ActionChip {
                        theme: page.theme
                        readonly property bool running: !!row.modelData.running || page.pending(row.modelData.name)
                        label: running ? "Cancelar tarea" : "Ejecutar tarea"
                        enabled: page.backend.connected
                        onTriggered: page.command(row.modelData.name,running)
                    }
                }
            }
            Controls.ActionChip {
                theme: page.theme; label: "Actualizar"
                enabled: page.backend.connected
                onTriggered: page.refresh()
            }
        }
    }
}
