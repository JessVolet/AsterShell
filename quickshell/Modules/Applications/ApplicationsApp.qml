pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../../Widgets"
import "../SystemCenter"
import "../../Services/GamepadFocus.js" as Pad

Item {
    id: app
    required property var theme
    required property var backend
    required property var software
    property var frameSettings: ({})
    property Item navigationScope
    property var frameDockRegistry
    property Item xrayBackdrop
    property Item surfaceBackdrop
    property bool reduceMotion: false
    signal closeRequested()
    signal launchRequested(string id)
    signal destinationRequested(string destination)
    signal storeRequested(var entry)
    signal pinRequested(var entry)

    property int section: 0
    property string query: ""
    property var installed: []
    property var packages: []
    property var selected: null
    property bool confirming: false
    property string errorText: ""
    property bool loading: false
    property int generation: 0
    property Item cursorTarget: null
    Component.onDestruction: {
        if (cursorTarget && cursorTarget.navigationHighlighted !== undefined)
            cursorTarget.navigationHighlighted=false
    }
    readonly property var cursorTile: cursorTarget && cursorTarget.launcherEntry ? cursorTarget : null
    property string returnId: ""
    property real returnY: 0
    readonly property var builtin: [
        {id:"settings",destination:"settings",name:"Configuración",icon:"system-settings"},
        {id:"library",destination:"library",name:"Biblioteca",icon:"applications-games"},
        {id:"software",destination:"software",name:"Tienda",icon:"system-software-install"},
        {id:"clock",destination:"clock",name:"Reloj",icon:"clock"},
        {id:"recent",destination:"recent",name:"Recientes",icon:"document-open-recent"},
        {id:"notes",destination:"notes",name:"Notas",icon:"accessories-text-editor"}
    ]
    readonly property var tabs: [{label:"Todas",icon:"apps"},{label:"Shell",icon:"system.settings"},
        {label:"Linux",icon:"system.hardware"},{label:"Flatpak",icon:"download"}]
    readonly property var frameTabs: selected ? [] : tabs
    readonly property int frameTab: section
    readonly property string frameTitle: selected ? selected.name : "Aplicaciones"
    readonly property string frameSubtitle: selected ? "Opciones" : "Launcher"
    readonly property bool frameCompactFooter: true
    readonly property var frameFooterHints: selected
        ? [{key:"✥",label:"Navegar"},{key:"A",label:confirming ? "Confirmar" : "Seleccionar"},{key:"B",label:"Volver"}]
        : [{key:"✥",label:"Navegar"},{key:"LB / RB",label:"Filtro"},{key:"Y",label:"Opciones"},{key:"A",label:"Abrir"},{key:"B",label:"Volver"}]
    readonly property var entries: {
        let native=installed.map(function(p) {
            const pkg=packages.find(function(k) { return k.id === p.flatpakId && (!p.scope || k.installation === p.scope) })
            return Object.assign({},p,{package:pkg || null})
        })
        let all=section === 1 ? builtin : section === 2 ? native.filter(p => !p.flatpakId)
            : section === 3 ? native.filter(p => !!p.flatpakId) : builtin.concat(native)
        const term=query.trim().toLocaleLowerCase()
        return all.filter(p => !term || [p.name,p.id,p.comment || ""].join(" ").toLocaleLowerCase().includes(term))
    }
    function iconUrl(entry) {
        if (!entry) return ""
        const icon=entry.icon || entry.id || "application-x-executable"
        if (icon.startsWith("/")) return "file://"+icon
        return Quickshell.iconPath(icon,"application-x-executable") || ""
    }
    function refresh() {
        const ticket=++generation
        if (!software.connected) { errorText="Supervisor desconectado."; return }
        loading=true; errorText=""
        software.backend.call("apps.list",null,function(result) {
            if (ticket !== app.generation) return
            app.loading=false
            if (result.error) app.errorText=String(result.error)
            else app.installed=result.items || []
        })
        software.backend.call("software.catalog",{mode:"installed",query:""},function(result) {
            if (ticket === app.generation) app.packages=result.items || []
        })
    }
    function focusTarget(item) {
        if (!item) return
        if (cursorTarget && cursorTarget.navigationHighlighted !== undefined)
            cursorTarget.navigationHighlighted=false
        cursorTarget=item
        if (item.navigationHighlighted !== undefined) item.navigationHighlighted=true
        Pad.focus(item)
    }
    function focusContent() {
        Qt.callLater(function() {
            if (!app.visible) return
            const targets=Pad.targets(app.selected ? optionsPane : viewport)
            const firstTile=!app.selected ? targets.find(function(t) { return !!t.launcherEntry }) : null
            app.focusTarget(firstTile || targets[0])
        })
    }
    function frameSelectTab(index) {
        section=(index+tabs.length)%tabs.length; selected=null; confirming=false
        viewport.contentY=0; focusContent()
    }
    function activateEntry(entry) {
        if (!entry) return
        if (entry.destination) destinationRequested(entry.destination)
        else launchRequested(entry.id)
    }
    function options(entry) {
        if (!entry) return
        returnId=entry.id; returnY=viewport.contentY
        selected=entry; confirming=false; focusContent()
    }
    function back() {
        if (confirming) { confirming=false; focusContent() }
        else if (selected) {
            selected=null
            Qt.callLater(function() {
                viewport.contentY=Math.min(Math.max(0,viewport.contentHeight-viewport.height),returnY)
                const tile=Pad.targets(viewport).find(function(t) { return t.launcherEntry && t.launcherEntry.id === app.returnId })
                if (tile) app.focusTarget(tile)
                else app.focusContent()
            })
        }
        else closeRequested()
    }
    function applyVirtualText(value) {
        query=value.trim(); viewport.contentY=0; focusContent()
    }
    function gamepadPress(code) {
        if (keyboard.visible) { keyboard.gamepadPress(code); return }
        if (code === "BTN_EAST") { back(); return }
        if (!selected && (code === "BTN_TL" || code === "BTN_TR")) {
            frameSelectTab(section+(code === "BTN_TL" ? -1 : 1)); return
        }
        const scope=selected ? optionsPane : (navigationScope || viewport)
        const targets=Pad.targets(scope)
        // Qt's activeFocus can remain on the previous item in a layer shell.
        // Keep one explicit cursor for movement and activation.
        if (!cursorTarget || !targets.includes(cursorTarget))
            focusTarget(targets.find(function(t) { return !!t.launcherEntry }) || targets[0])
        const current=cursorTarget
        if (!selected && code === "BTN_NORTH") {
            if (current && current.launcherEntry) options(current.launcherEntry)
            return
        }
        const dirs={BTN_DPAD_LEFT:[-1,0],BTN_DPAD_RIGHT:[1,0],BTN_DPAD_UP:[0,-1],BTN_DPAD_DOWN:[0,1]}
        if (dirs[code] && current) {
            const d=dirs[code]
            const candidates=targets.filter(function(t) { return t !== current })
                .map(function(t) { return {item:t,rect:Pad.bounds(t,scope)} })
            const next=Pad.choose(Pad.bounds(current,scope),candidates,d[0],d[1])
            if (next) focusTarget(next.item)
        } else if (code === "BTN_SOUTH" && current && typeof current.gamepadActivate === "function")
            current.gamepadActivate()
    }
    Keys.onPressed: function(event) {
        if (keyboard.visible) return
        const codes={ [Qt.Key_Left]:"BTN_DPAD_LEFT",[Qt.Key_Right]:"BTN_DPAD_RIGHT",
            [Qt.Key_Up]:"BTN_DPAD_UP",[Qt.Key_Down]:"BTN_DPAD_DOWN",
            [Qt.Key_Return]:"BTN_SOUTH",[Qt.Key_Enter]:"BTN_SOUTH",[Qt.Key_Escape]:"BTN_EAST",[Qt.Key_Y]:"BTN_NORTH" }
        if (codes[event.key]) { gamepadPress(codes[event.key]); event.accepted=true }
    }
    onVisibleChanged: if (visible) { refresh(); focusContent() }
    Component.onCompleted: if (visible) { refresh(); focusContent() }
    Connections {
        target: app.software
        function onBusyChanged() { if (app.visible && !app.software.busy) app.refresh() }
    }

    SettingsFlickable {
        id: viewport
        anchors.fill: parent; visible: !app.selected
        reduceMotion: app.reduceMotion
        contentWidth: width; contentHeight: body.implicitHeight+16
        clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            width: viewport.width; spacing: 14
            Row {
                spacing: 10
                ActionChip { theme: app.theme; icon:"search"; label: app.query || "Buscar aplicación"; onTriggered: keyboard.open(app,app.query,false) }
                ActionChip { theme: app.theme; icon:"refresh"; label:"Actualizar lista"; onTriggered: app.refresh() }
            }
            Text {
                visible: app.loading || !!app.errorText || !app.entries.length
                text: app.loading ? "Consultando aplicaciones…" : app.errorText || "No hay aplicaciones para este filtro."
                color: app.theme.colors.on_surface_variant; font.pixelSize: 17
            }
            Grid {
                id: grid
                width: parent.width
                property int columnsCount: Math.max(2,Math.floor(width/190))
                columns: columnsCount; spacing: 12
                Repeater {
                    model: app.entries
                    delegate: FocusScope {
                        id: tile
                        required property var modelData
                        required property int index
                        Component.onCompleted: if (index === 0 && !app.cursorTarget) app.cursorTarget=tile
                        Component.onDestruction: if (app.cursorTarget === tile) app.cursorTarget=null
                        readonly property var launcherEntry: modelData
                        readonly property bool gamepadFocusable: true
                        width: Math.max(1,(grid.width-(grid.columnsCount-1)*grid.spacing)/grid.columnsCount)
                        height: 146
                        function gamepadActivate() { app.activateEntry(modelData) }
                        SurfaceCard {
                            anchors.fill: parent
                            theme: app.theme; settings: app.frameSettings
                            xrayBackdrop: app.xrayBackdrop; surfaceBackdrop: app.surfaceBackdrop
                            element: ({type:"launcher-tile",parentType:"launcher",defaultTone:"surface_container_low"})
                            outlined: false
                        }
                        FocusCorners {
                            anchors.fill: parent
                            color: app.theme.colors.primary
                            active: app.cursorTile === tile && !app.selected
                            reduceMotion: app.reduceMotion
                            cornerRadius: 20
                            armLength: 28
                            strokeWidth: 3
                            z: 3
                        }
                        Column {
                            anchors.centerIn: parent; width: parent.width-20; spacing: 8
                            Item {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 54; height: 54
                                Image { id: icon; anchors.fill: parent; source: app.iconUrl(tile.modelData); fillMode: Image.PreserveAspectFit; asynchronous: true }
                                Glyph { anchors.fill: parent; visible: icon.status !== Image.Ready; name:"system.apps"; tint: app.theme.colors.primary }
                            }
                            Text {
                                width: parent.width; text: tile.modelData.name; horizontalAlignment: Text.AlignHCenter
                                color: app.theme.colors.on_surface; font.pixelSize: 18; font.weight: Font.DemiBold; elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width; horizontalAlignment: Text.AlignHCenter
                                text: tile.modelData.destination ? "Aster Shell" : tile.modelData.flatpakId ? "Flatpak" : "Linux"
                                color: app.theme.colors.on_surface_variant; font.pixelSize: 14
                            }
                        }
                        MouseArea {
                            anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: function(mouse) {
                                app.focusTarget(tile)
                                tile.forceActiveFocus()
                                if (mouse.button === Qt.RightButton) app.options(tile.modelData)
                                else tile.gamepadActivate()
                            }
                        }
                    }
                }
            }
        }
    }
    FocusScope {
        id: optionsPane
        anchors.fill: parent; visible: !!app.selected
        Column {
            width: parent.width; spacing: 16
            Text {
                width: parent.width; text: app.selected ? app.selected.name : ""
                color: app.theme.colors.on_surface; font.pixelSize: 28; font.weight: Font.Bold
            }
            Text {
                width: parent.width; text: app.selected ? app.selected.comment || "" : ""
                color: app.theme.colors.on_surface_variant; font.pixelSize: 17; wrapMode: Text.WordWrap
            }
            ActionChip {
                visible: !app.confirming; theme: app.theme; icon:"play"; label:"Abrir"; checked:true
                onTriggered: app.activateEntry(app.selected)
            }
            ActionChip {
                visible: !app.confirming; theme: app.theme; icon:"grid"; label:"Añadir a Inicio"
                onTriggered: {
                    if (!app.selected) return
                    app.pinRequested(Object.assign({},app.selected,{iconUrl:app.iconUrl(app.selected)}))
                }
            }
            ActionChip {
                visible: !app.confirming && !!app.selected && !app.selected.destination
                theme: app.theme; icon:"search"; label:"Ver en la tienda"
                onTriggered: app.storeRequested(app.selected.package || {search:app.selected.name})
            }
            ActionChip {
                visible: !app.confirming && !!app.selected && !!app.selected.package
                enabled: app.software.mutationsAllowed
                theme: app.theme; icon:"delete"; label:"Desinstalar"
                onTriggered: { app.confirming=true; app.focusContent() }
            }
            Text {
                visible: app.confirming
                text: "¿Desinstalar "+(app.selected ? app.selected.name : "")+"?"
                color: app.theme.colors.on_surface; font.pixelSize: 20
            }
            ActionChip {
                visible: app.confirming; theme: app.theme; label:"Confirmar desinstalación"
                onTriggered: {
                    if (app.selected && app.selected.package) app.software.start("uninstall",app.selected.package)
                    app.confirming=false; app.selected=null; app.refresh(); app.focusContent()
                }
            }
            ActionChip {
                theme: app.theme; label: app.confirming ? "Cancelar" : "Volver"
                onTriggered: app.back()
            }
        }
    }
    ControllerKeyboard {
        id: keyboard
        anchors.fill: parent; z: 8; theme: app.theme
        onClosed: app.focusContent()
    }
}
