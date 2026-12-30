pragma ComponentBehavior: Bound
import QtQuick
import "../SystemCenter" as System
import "ControlCenterState.js" as State
import "../../Services/NavigationMotion.js" as Motion
import "../../Services/GamepadFocus.js" as Spatial

Item {
    id: center
    required property var theme
    required property var controller
    property bool open: false
    property point originPoint: Qt.point(width-60,40)
    property string inputMode: "gamepad"
    property real progress: 1
    property string viewMode: "overview"
    property string activeDetailId: "overview"
    property string focusKey: "tile-wifi"
    property string grabbedId: ""
    property string returnTile: "wifi"
    property rect morphOrigin: Qt.rect(0,0,0,0)
    property string powerConfirm: ""
    property string networkSection: "wifi"
    property string passwordNetwork: ""
    signal closed()
    signal settingsRequested()
    signal captureRequested()
    signal notice(string message)
    readonly property bool showFocus: open && (inputMode === "gamepad" || inputMode === "keyboard")
    readonly property int headerExtra: width-48 < 650 ? 46 : 0
    readonly property int spatialMs: Motion.spatialDuration(230,theme.reduceMotion)
    readonly property var tiles: controller ? controller.tilesModel : []
    readonly property string detailTitle: ({tdp:"Energía",wifi:"Red",bt:"Bluetooth",audio:"Salida de audio",apps:"Aplicaciones en segundo plano",power:"Energía del sistema"})[activeDetailId] || ""
    function syncOpen() {
        if (!controller) return
        controller.runningPanel = open
        if (open) {
            viewMode="overview"; activeDetailId="overview"; grabbedId=""; powerConfirm=""
            focusKey="tile-"+(tiles.length ? tiles[0].id : "wifi")
        }
    }
    onOpenChanged: syncOpen()
    onControllerChanged: syncOpen()
    function tileIndex(id) { return controller.tileOrder.indexOf(id) }
    function openTab(id) {
        if (id === "overview") { backToOverview(); return }
        if (viewMode !== "detail") returnTile = focusKey.indexOf("tile-") === 0 ? focusKey.slice(5) :
            focusKey.indexOf("details-") === 0 ? focusKey.slice(8) : controller.tileOrder[0]
        morphOrigin = grid.tileRect(id,central)
        networkSection="wifi"
        activeDetailId=id; viewMode="detail"; powerConfirm=""
        focusKey="detail-back"
        morph.restart()
        if (id === "bt") controller.scan()
        if (id === "wifi") controller.selectDetailItem("wifi","scan")
    }
    function backToOverview() {
        if (viewMode === "detail" && tileIndex(activeDetailId) >= 0) {
            morph.stop()
            morphOrigin=grid.tileRect(activeDetailId,central)
            reverseMorph.restart()
        }
        viewMode="overview"; activeDetailId="overview"; grabbedId=""; powerConfirm=""
        focusKey="tile-"+returnTile
    }
    function back() {
        if (passwordKeyboard.visible) { passwordKeyboard.close(false); return }
        if (grabbedId) { grabbedId=""; return }
        if (viewMode === "edit") { viewMode="overview"; return }
        if (powerConfirm) { powerConfirm=""; return }
        if (viewMode === "detail") { backToOverview(); return }
        closed()
    }
    function action(id) {
        if (id === "edit") {
            if (viewMode === "edit") { grabbedId=""; viewMode="overview" }
            else { viewMode="edit"; activeDetailId="overview"; focusKey="tile-"+controller.tileOrder[0] }
        } else if (id === "settings") settingsRequested()
        else if (id === "dismiss") closed()
        else if (id === "battery") openTab("tdp")
        else if (id === "apps") openTab("apps")
        else if (id === "power") {
            activeDetailId="power"; viewMode="detail"; focusKey="detail-back"; powerConfirm=""
        }
    }
    function detailSelect(id) {
        if (activeDetailId === "apps") { controller.focusApplication(id); return }
        if (activeDetailId === "power") {
            if (id === "cancel") powerConfirm=""
            else if (id.startsWith("confirm-")) {
                controller.powerAction(id.slice(8)); powerConfirm=""; closed()
            } else powerConfirm=id
        } else controller.selectDetailItem(activeDetailId,id)
    }
    function detailModel() {
        if (activeDetailId === "apps") return (controller.backgroundApps || []).map(function(app) {
            return {id:app.id,label:app.title,subtitle:app.appId}
        })
        if (activeDetailId === "power") return powerConfirm ?
            [{id:"confirm-"+powerConfirm,label:"Confirmar "+powerConfirm},{id:"cancel",label:"Cancelar"}] :
            [{id:"suspender",label:"Suspender"},{id:"reiniciar",label:"Reiniciar"},{id:"apagar",label:"Apagar"}]
        if (activeDetailId === "wifi" && networkSection === "ethernet")
            return controller.ethernetName ? [{id:"ethernet-status",label:controller.ethernetName+" · Conectado",active:true}] : []
        return controller.getDetailModel(activeDetailId)
    }
    function activate(key, expand) {
        if (key.indexOf("section-") === 0) { networkSection=key.slice(8); return }
        if (key.indexOf("details-") === 0) {
            const id=key.slice(8)
            returnTile=id; openTab(id); return
        }
        if (key.indexOf("tile-") === 0) {
            const id=key.slice(5)
            if (viewMode === "edit") grabbedId=grabbedId === id ? "" : id
            else if (expand) { returnTile=id; openTab(id) }
            else controller.toggleTile(id)
            return
        }
        if (key.indexOf("tab-") === 0) { openTab(key.slice(4)); return }
        if (key.indexOf("action-") === 0) { action(key.slice(7)); return }
        if (key === "detail-back") { back(); return }
        if (key.indexOf("item-") === 0) { detailSelect(key.slice(5)); return }
        if (key === "quick-shot") { closed(); captureRequested(); return }
        if (key.indexOf("quick-") === 0) { controller.quickAction(key.slice(6)); return }
        if (key === "brightness-icon") { controller.toggleAutoBrightness(); return }
        if (key === "volume-icon") { controller.toggleMute(); return }
    }
    function findItems(item, result) {
        if (item === focusIndicator) return
        if (!item || !item.visible || !item.enabled || item.opacity <= 0) return
        if (item.ccKey !== undefined && item.ccKey !== "" && item.width > 0 && item.height > 0) result.push(item)
        const children=item.children || []
        for (let i=0;i<children.length;++i) findItems(children[i],result)
    }
    function items() { const result=[]; findItems(body,result); return result }
    function findKey(key) { return items().find(function(i) { return i.ccKey === key }) || null }
    function debugTargetRect(target) {
        const item=findKey(focusKey)
        if (!item) return null
        const r=Spatial.bounds(item,target)
        return Qt.rect(r.x,r.y,r.width,r.height)
    }
    function moveFocus(dx,dy,repeat) {
        if (grabbedId && viewMode === "edit") {
            const from=tileIndex(grabbedId)
            const to=from+(dx ? dx : dy*grid.columns)
            if (to>=0 && to<controller.tileOrder.length && !(dx && Math.floor(from/grid.columns)!==Math.floor(to/grid.columns))) {
                controller.reorderTile(from,to); focusKey="tile-"+grabbedId
            }
            return
        }
        if ((focusKey === "brightness" || focusKey === "volume") && dy) {
            const item=findKey(focusKey)
            if (item) item.ccAdjust(dy < 0 ? 1 : -1,repeat)
            return
        }
        if ((focusKey === "brightness" || focusKey === "volume") && dx) {
            focusKey="tile-"+controller.tileOrder[focusKey === "brightness" ? 0 : 1]
            return
        }
        const all=items(), current=all.find(function(i) { return i.ccKey === focusKey })
        if (!current) { focusKey="tile-"+controller.tileOrder[0]; return }
        const candidates=all.filter(function(item) {
            return item !== current && (viewMode !== "edit" || item.ccKey.indexOf("tile-") === 0)
        }).map(function(item) { return {item:item, rect:Spatial.bounds(item,body)} })
        const choice=Spatial.choose(Spatial.bounds(current,body),candidates,dx,dy)
        const best=choice ? choice.item : null
        if (best) {
            focusKey=best.ccKey
            if (viewMode === "detail" && activeDetailId !== "tdp" && focusKey.indexOf("item-") === 0) detail.reveal(best)
        }
    }
    function gamepadPress(code, repeat) {
        if (passwordKeyboard.visible) { passwordKeyboard.gamepadPress(code); return }
        switch (code) {
        case "BTN_EAST": back(); return
        case "BTN_TL": case "BTN_TR":
            if (viewMode !== "edit") openTab(State.nextTab(activeDetailId,code === "BTN_TL" ? -1 : 1))
            return
        case "BTN_NORTH": action("edit"); return
        case "BTN_WEST": activate(focusKey,true); return
        case "BTN_SOUTH": activate(focusKey,false); return
        case "BTN_DPAD_LEFT": moveFocus(-1,0,repeat); return
        case "BTN_DPAD_RIGHT": moveFocus(1,0,repeat); return
        case "BTN_DPAD_UP": moveFocus(0,-1,repeat); return
        case "BTN_DPAD_DOWN": moveFocus(0,1,repeat); return
        }
    }
    function handleKey(key, repeat) {
        if (passwordKeyboard.visible) return false
        const codes=({[Qt.Key_Left]:"BTN_DPAD_LEFT",[Qt.Key_Right]:"BTN_DPAD_RIGHT",
            [Qt.Key_Up]:"BTN_DPAD_UP",[Qt.Key_Down]:"BTN_DPAD_DOWN",
            [Qt.Key_Return]:"BTN_SOUTH",[Qt.Key_Enter]:"BTN_SOUTH",[Qt.Key_Space]:"BTN_SOUTH",
            [Qt.Key_Escape]:"BTN_EAST",[Qt.Key_X]:"BTN_WEST",[Qt.Key_Y]:"BTN_NORTH",
            [Qt.Key_Q]:"BTN_TL",[Qt.Key_E]:"BTN_TR"})[key]
        if (!codes) return false
        gamepadPress(codes,!!repeat); return true
    }
    anchors.fill: parent
    visible: open || progress > 0
    enabled: open
    // The dock supplies the background and joins it to the status island.
    Item {
        id: body
        x: 12; y: 12
        width: Math.max(0,center.width-24)
        height: Math.max(0,center.height-24)
        opacity: Math.max(0,Math.min(1,center.progress))
        transform: Scale {
            origin.x: center.originPoint.x-body.x; origin.y: center.originPoint.y-body.y
            xScale: 0.15+0.85*center.progress; yScale: 0.15+0.85*center.progress
        }
        MouseArea { anchors.fill: parent; enabled: center.open }
        ControlCenterHeader {
            x: 12; y: 0; width: parent.width-24; height: 52+center.headerExtra
            theme: center.theme; controller: center.controller; tab: center.activeDetailId
            onTabRequested: function(id) { center.openTab(id) }
            onActionRequested: function(id) { center.action(id) }
            onFocused: function(key) { center.focusKey=key }
        }
        Rectangle { x: 12; y: 60+center.headerExtra; width: parent.width-24; height: 1; color: center.theme.colors.outline_variant }
        VerticalQuickSlider {
            id: brightness
            x: 12; y: 74+center.headerExtra; width: 76; height: Math.max(0,parent.height-140-center.headerExtra)
            theme: center.theme; focusKey: "brightness"; label: "Brillo"; icon: "display"
            value: center.controller.brightness; available: center.controller.brightnessAvailable
            onValueEdited: function(value) { center.controller.setBrightness(value) }
            onIconClicked: center.controller.toggleAutoBrightness()
            onFocused: function(key) { center.focusKey=key }
        }
        Item {
            id: central
            x: 104; y: 74+center.headerExtra; width: Math.max(0,parent.width-208); height: Math.max(0,parent.height-140-center.headerExtra)
            QuickTileGrid {
                id: grid
                anchors.fill: parent; theme: center.theme; model: center.tiles
                visible: center.viewMode !== "detail"
                editMode: center.viewMode === "edit"; grabbedId: center.grabbedId
                onToggled: function(id) { center.controller.toggleTile(id) }
                onExpanded: function(id) { center.returnTile=id; center.openTab(id) }
                onFocused: function(key) { center.focusKey=key }
                onMoved: function(from,to) { center.controller.reorderTile(from,to) }
            }
            Rectangle {
                id: morphGhost
                visible: morph.running || reverseMorph.running
                color: center.theme.colors.surface_container
                radius: 26
            }
            InlineDetailView {
                id: detail
                anchors.fill: parent
                visible: center.viewMode === "detail" && !morph.running
                theme: center.theme; controller: center.controller
                detailId: center.activeDetailId; title: center.detailTitle
                networkSection: center.networkSection
                itemsModel: center.detailModel()
                onNetworkSectionRequested: function(section) { center.networkSection=section }
                onItemSelected: function(id) { center.detailSelect(id) }
                onBackRequested: center.back()
                onFocused: function(key) { center.focusKey=key }
            }
            ParallelAnimation {
                id: morph
                onStarted: {
                    morphGhost.x=center.morphOrigin.width > 0 ? center.morphOrigin.x : 0
                    morphGhost.y=center.morphOrigin.height > 0 ? center.morphOrigin.y : 0
                    morphGhost.width=center.morphOrigin.width > 0 ? center.morphOrigin.width : central.width
                    morphGhost.height=center.morphOrigin.height > 0 ? center.morphOrigin.height : central.height
                }
                NumberAnimation { target: morphGhost; property: "x"; to: 0; duration: center.spatialMs; easing.type: Easing.OutCubic }
                NumberAnimation { target: morphGhost; property: "y"; to: 0; duration: center.spatialMs; easing.type: Easing.OutCubic }
                NumberAnimation { target: morphGhost; property: "width"; to: central.width; duration: center.spatialMs; easing.type: Easing.OutCubic }
                NumberAnimation { target: morphGhost; property: "height"; to: central.height; duration: center.spatialMs; easing.type: Easing.OutCubic }
            }
            ParallelAnimation {
                id: reverseMorph
                onStarted: {
                    morphGhost.x=0; morphGhost.y=0
                    morphGhost.width=central.width; morphGhost.height=central.height
                }
                NumberAnimation { target: morphGhost; property: "x"; to: center.morphOrigin.x; duration: center.theme.reduceMotion ? 1 : 200; easing.type: Easing.OutCubic }
                NumberAnimation { target: morphGhost; property: "y"; to: center.morphOrigin.y; duration: center.theme.reduceMotion ? 1 : 200; easing.type: Easing.OutCubic }
                NumberAnimation { target: morphGhost; property: "width"; to: center.morphOrigin.width; duration: center.theme.reduceMotion ? 1 : 200; easing.type: Easing.OutCubic }
                NumberAnimation { target: morphGhost; property: "height"; to: center.morphOrigin.height; duration: center.theme.reduceMotion ? 1 : 200; easing.type: Easing.OutCubic }
            }
            System.ControllerKeyboard {
                id: passwordKeyboard
                anchors.fill: parent; z: 50
                theme: center.theme
            }
            QtObject {
                id: passwordTarget
                function applyVirtualText(value) {
                    center.controller.connectNetwork(center.passwordNetwork,value)
                    center.passwordNetwork=""
                }
            }
        }
        VerticalQuickSlider {
            id: volume
            anchors.right: parent.right; anchors.rightMargin: 12; y: 74+center.headerExtra; width: 76; height: Math.max(0,parent.height-140-center.headerExtra)
            theme: center.theme; focusKey: "volume"; label: "Volumen"; icon: center.controller.muted ? "muted" : "audio"
            value: center.controller.muted ? 0 : center.controller.volume
            muted: center.controller.muted; available: center.controller.audioAvailable
            onValueEdited: function(value) { center.controller.setVolume(value) }
            onIconClicked: center.controller.toggleMute()
            onFocused: function(key) { center.focusKey=key }
        }
        QuickActionRow {
            x: 12; y: parent.height-54; width: 360; height: 48
            theme: center.theme; model: center.controller.quickActionsModel
            onFocused: function(key) { center.focusKey=key }
            onTriggered: function(id) { center.activate("quick-"+id,false) }
        }
        BackgroundAppsRow {
            anchors.right: parent.right; anchors.rightMargin: 12
            y: parent.height-54; width: Math.min(330,Math.max(0,parent.width-390)); height: 48
            theme: center.theme
            apps: center.controller.backgroundApps || []
            available: !!center.controller.appListAvailable
            onFocused: function(key) { center.focusKey=key }
            onOpenAll: center.action("apps")
            onAppRequested: function(id) { center.controller.focusApplication(id) }
        }
        Text {
            visible: center.width > 1450
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 20
            text: center.viewMode === "edit" ? "A · Agarrar / soltar    B · Volver" : "L1/R1 · Pestañas    A · Activar    X · Detalles    Y · Editar    B · Volver"
            color: center.theme.colors.on_surface_variant
            opacity: center.inputMode === "gamepad" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }
            font.pixelSize: 14
        }
        ControlCenterFocus {
            id: focusIndicator
            z: 100
            // The focus indicator is positioned in body coordinates.
            targetRect: {
                const item=center.findKey(center.focusKey)
                if (!item) return Qt.rect(0,0,0,0)
                const p=item.mapToItem(body,0,0)
                return Qt.rect(p.x,p.y,item.width,item.height)
            }
            tint: center.theme.colors.primary
            active: center.showFocus
            reduceMotion: center.theme.reduceMotion
        }
    }
    Connections {
        target: center.controller
        ignoreUnknownSignals: true
        function onApplicationFocused() { center.closed() }
        function onPasswordRequested(id) {
            center.passwordNetwork=id
            passwordKeyboard.open(passwordTarget,"",true)
        }
        function onMessageChanged() {
            if (center.controller.message) { center.notice(center.controller.message); center.controller.message="" }
        }
    }
}
