pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "." as Local
import qs.DCommon.Common
import qs.DCommon.Widgets as Dux
import "../../Widgets"
import "../SystemCenter"
import "../../Services/GamepadFocus.js" as Pad

Item {
    id: app
    signal destinationRequested(string destination)
    required property var theme
    required property var backend
    required property var software
    property var preferences
    property Item navigationScope
    property var frameDockRegistry
    property var frameSettings: ({})
    property Item xrayBackdrop
    property Item surfaceBackdrop
    property bool reduceMotion: false
    signal closeRequested()
    signal launchRequested(string id)
    property int section: 0
    property var selected: null
    property var details: null
    property string detailError: ""
    property bool detailsLoading: false
    property int detailGeneration: 0
    property int screenshotIndex: 0
    property bool expanded: false
    property string confirmKind: ""
    property var confirmEntry: null
    property string query: ""
    property string category: ""
    property int featureIndex: 0
    property var curated: []
    property var installed: []
    property int curatedGeneration: 0
    property int savedScroll: 0
    property var savedFocus: null
    property string savedEntryId: ""
    property var permissions: []
    property string permissionState: ""
    property bool reviewEditing: false
    property bool detailReading: false
    property int reviewRating: 0
    property string reviewDraft: ""
    property real historyNow: Date.now()
    readonly property var activeOperations: software.operations.filter(function(op) {
        return op.state === "running" || op.state === "cancelling"
    })
    readonly property var queuedOperations: software.operations.filter(function(op) { return op.state === "queued" })
    readonly property var recentOperations: software.operations.filter(function(op) {
        if (["running","cancelling","queued"].includes(op.state)) return false
        const date=Date.parse(op.finished || op.started || "")
        return Number.isFinite(date) && date >= historyNow-30*24*60*60*1000
    }).slice().reverse()
    Timer {
        interval: 60000; repeat: true; running: app.visible && app.section === 3
        onTriggered: app.historyNow=Date.now()
    }
    function operationEntry(op) {
        return installed.concat(curated).find(function(p) { return p.id === op.appId }) || null
    }
    function operationName(op) {
        const entry=operationEntry(op)
        return entry ? entry.name || entry.id : op.appId || "Sistema"
    }
    function operationState(state) {
        return ({running:"En curso",cancelling:"Cancelando",queued:"En cola",succeeded:"Completado",
            failed:"Error",cancelled:"Cancelado",unknown:"Desconocido"})[state] || state
    }
    function operationDate(op) {
        const date=new Date(op.finished || op.started)
        return isNaN(date.getTime()) ? "" : date.toLocaleString()
    }
    readonly property var localReview: {
        if (!selected || !preferences || !preferences.softwareReviewsJson) return null
        try { return JSON.parse(preferences.softwareReviewsJson)[selected.id] || null }
        catch (error) { return null }
    }
    readonly property bool readOnly: backend.isolated || !software.mutationsAllowed
    readonly property var tabs: [
        {label:"Explorar",icon:"search"}, {label:"Instaladas",icon:"apps"},
        {label:"Actualizaciones",icon:"system_update"}, {label:"Descargas",icon:"download"}
    ]
    readonly property var frameTabs: selected ? [] : tabs
    readonly property int frameTab: section
    readonly property string frameTitle: selected ? (selected.name || selected.id) : "Tienda"
    readonly property string frameSubtitle: selected ? "Ficha de aplicación" : "Get Software"
    readonly property bool frameCompactFooter: true
    component OperationCard: Panel {
        id: operationCard
        required property var operation
        property bool expanded: false
        readonly property bool gamepadFocusable: true
        readonly property var appEntry: app.operationEntry(operation)
        readonly property bool isRunning: operation.state === "running" || operation.state === "cancelling"
        readonly property color badgeBg: operation.state === "running" ? app.theme.colors.primary_container :
            operation.state === "failed" ? app.theme.colors.error_container :
            operation.state === "succeeded" ? app.theme.colors.secondary_container :
            app.theme.colors.surface_container_highest
        readonly property color badgeFg: operation.state === "running" ? app.theme.colors.on_primary_container :
            operation.state === "failed" ? app.theme.colors.on_error_container :
            operation.state === "succeeded" ? app.theme.colors.on_secondary_container :
            app.theme.colors.on_surface_variant
        function gamepadActivate() { expanded=!expanded }
        Keys.onReturnPressed: gamepadActivate()
        height: operationColumn.implicitHeight+32
        element: ({type:"software-activity",parentType:"software"})
        Behavior on height {
            enabled: !app.reduceMotion
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }
        FocusCorners {
            anchors.fill: parent; active: operationCard.activeFocus
            color: app.theme.colors.primary; reduceMotion: app.reduceMotion
            cornerRadius: 18; strokeWidth: 3; z: 3
        }
        Dux.StateLayer {
            anchors.fill: parent
            hovered: containsMouse
            focused: operationCard.activeFocus
            stateColor: app.theme.colors.primary
            cornerRadius: 20
            enableRipple: !app.reduceMotion && Style.enableRippleEffects
            enabledCursorShape: Qt.PointingHandCursor
            onClicked: { operationCard.forceActiveFocus(); operationCard.gamepadActivate() }
        }
        Column {
            id: operationColumn
            x: 18; y: 16; width: parent.width-36; spacing: 12; z: 2
            Item {
                width: parent.width
                height: Math.max(44, cancelAction.visible ? cancelAction.implicitHeight : 0, statusPill.implicitHeight)
                Item {
                    id: opIconWrap
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44; height: 44
                    Dux.DMaterialShape {
                        anchors.fill: parent
                        shape: operationCard.isRunning ? "cookie9" : "cookie4"
                        color: operationCard.badgeBg
                        respectThemeShape: false
                    }
                    Image {
                        id: opAppIcon
                        anchors.centerIn: parent
                        width: 26; height: 26
                        source: operationCard.appEntry && operationCard.appEntry.icon
                            ? operationCard.appEntry.icon
                            : (operationCard.operation.appId ? (Quickshell.iconPath(operationCard.operation.appId, "") || "") : "")
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        visible: status === Image.Ready
                    }
                    Glyph {
                        anchors.centerIn: parent
                        width: 22; height: 22
                        visible: opAppIcon.status !== Image.Ready
                        name: operationCard.operation.state === "succeeded" ? "check" :
                            operationCard.operation.state === "failed" ? "error" : "download"
                        tint: operationCard.badgeFg
                    }
                }
                Column {
                    anchors.left: opIconWrap.right; anchors.leftMargin: 14
                    anchors.right: opRightRow.left; anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text {
                        width: parent.width
                        text: app.operationName(operationCard.operation)
                        color: app.theme.colors.on_surface
                        font.pixelSize: 18; font.weight: Font.DemiBold; elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        visible: !!operationCard.operation.message && !operationCard.expanded
                        text: operationCard.operation.message || ""
                        color: app.theme.colors.on_surface_variant
                        font.pixelSize: 13; elide: Text.ElideRight
                    }
                }
                Row {
                    id: opRightRow
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Rectangle {
                        id: statusPill
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: statusRow.implicitWidth + 20
                        implicitHeight: Math.max(28, statusRow.implicitHeight + 10)
                        radius: height * 0.5
                        color: operationCard.badgeBg
                        Row {
                            id: statusRow
                            anchors.centerIn: parent; spacing: 6
                            Dux.DLoadingIndicator {
                                size: 14
                                anchors.verticalCenter: parent.verticalCenter
                                visible: operationCard.isRunning
                                running: visible && !app.reduceMotion
                                color: operationCard.badgeFg
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: app.operationState(operationCard.operation.state)
                                color: operationCard.badgeFg
                                font.pixelSize: 13; font.weight: Font.DemiBold
                            }
                        }
                    }
                    ActionChip {
                        id: cancelAction
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !!operationCard.operation.cancellable && !app.readOnly
                        theme: app.theme; label: "Cancelar"; onTriggered: app.ask("cancel",operationCard.operation)
                    }
                }
            }
            Local.OperationWave {
                width: parent.width; visible: operationCard.operation.state === "running"
                running: visible; reduceMotion: app.reduceMotion
                ink: app.theme.colors.primary; track: Qt.alpha(app.theme.colors.outline_variant, 0.7)
            }
            Text {
                width: parent.width; visible: operationCard.expanded
                text: [operationCard.operation.appId,
                    app.operationDate(operationCard.operation),
                    operationCard.operation.message].filter(Boolean).join(" · ")
                color: app.theme.colors.on_surface_variant; font.pixelSize: 13; wrapMode: Text.Wrap
            }
        }
    }
    function hint(key,label,priority) { return {key:key,label:label,priority:priority} }
    readonly property var frameFooterHints: {
        const move=hint("✥","Navegar",2), backHint=hint("B","Volver",4)
        const select=hint("A","Seleccionar",3), tabsHint=hint("LB / RB","Pestaña",2)
        if (keyboard.visible) return [move,hint("A","Escribir",3),hint("B","Cancelar",4)]
        if (confirmKind === "information" || confirmKind === "permissions") return [move,backHint]
        if (confirmKind) return [move,hint("A","Confirmar",3),hint("B","Cancelar",4)]
        if (reviewEditing) return [move,hint("A","Seleccionar",3),hint("B","Cancelar",4)]
        if (selected) {
            const result=[move]
            if (details && details.screenshots && details.screenshots.length > 1)
                result.push(hint("LB / RB","Capturas",2))
            result.push(hint("Y","Información",1),select,backHint)
            return result
        }
        if (category || (section === 0 && query))
            return [move,hint("A","Abrir ficha",3),backHint]
        if (section === 1)
            return [move,tabsHint,hint("Y","Opciones",2),hint("X","Buscar",2),hint("A","Abrir ficha",3),backHint]
        if (section === 2)
            return [move,tabsHint,hint("A","Seleccionar acción",3),backHint]
        if (section === 3)
            return [move,tabsHint,hint("A","Seleccionar acción",3),backHint]
        return [move,tabsHint,hint("A","Abrir ficha",3),backHint]
    }
    readonly property var editorial: [
        {id:"org.libretro.RetroArch",query:"RetroArch",summary:"Emulador multiconsola con soporte para múltiples núcleos."},
        {id:"com.spotify.Client",query:"Spotify",summary:"Música y podcasts."},
        {id:"dev.vencord.Vesktop",query:"Vesktop",summary:"Chat y llamadas."},
        {id:"net.lutris.Lutris",query:"Lutris",summary:"Lanzador de juegos para Linux."}
    ]
    readonly property var categories: [
        {label:"Emuladores",query:"emulator",icon:"sports_esports"},
        {label:"Navegadores",query:"browser",icon:"public"},
        {label:"Juegos",query:"games",icon:"sports_esports"},
        {label:"Multimedia",query:"multimedia",icon:"music_note"},
        {label:"Herramientas",query:"tools",icon:"construction"},
        {label:"Desarrollo",query:"development",icon:"code"}
    ]
    property var categoryItems: ({})
    property var categoryLoading: ({})
    property int categoryGeneration: 0
    property string sortMode: "Nombre"
    property string originFilter: "Todos"
    readonly property var feature: curated.length ? curated[featureIndex % curated.length] : null
    readonly property var installedItems: {
        let list=installed.filter(function(p) {
            return (!query || [p.name,p.id].join(" ").toLowerCase().includes(query.toLowerCase())) &&
                (originFilter === "Todos" || p.remote === originFilter)
        })
        return list.slice().sort(function(a,b) {
            if (sortMode === "Origen") return (a.remote || "").localeCompare(b.remote || "") || a.name.localeCompare(b.name)
            return (a.name || a.id).localeCompare(b.name || b.id)
        })
    }
    function frameSelectTab(index) { chooseSection(index) }
    function openActivity() { chooseSection(3) }
    function focusContent() {
        Qt.callLater(function() {
            if (!app.visible) return
            const targets=Pad.targets(app.confirmKind ? confirmation : page)
            if (targets.length) Pad.focus(targets[0])
        })
    }
    function animatePage(direction) {
        transition.stop()
        if (reduceMotion) { page.opacity=1; offset.x=0; return }
        page.opacity=0.35; offset.x=direction*24
        transition.start()
    }
    property bool installedLoading: false
    property real installedAt: 0
    property bool shelfBusy: false
    property int resultPage: 0
    readonly property int resultPageSize: 36
    readonly property bool showingResults: section === 1 || (section === 0 && (!!query || !!category))
    readonly property var resultItems: showingResults ? (section === 1 ? installedItems : software.items || []) : []
    readonly property int resultPages: Math.max(1, Math.ceil(resultItems.length / resultPageSize))
    readonly property var resultWindow: resultItems.slice(resultPage * resultPageSize, (resultPage + 1) * resultPageSize)
    onResultPagesChanged: if (resultPage >= resultPages) resultPage = resultPages - 1
    onQueryChanged: resultPage = 0
    onSortModeChanged: resultPage = 0
    onOriginFilterChanged: resultPage = 0
    function changeResultPage(index) {
        resultPage = Math.max(0, Math.min(resultPages - 1, index))
        Qt.callLater(function() {
            if (!app.showingResults) return
            const pos = resultGrid.mapToItem(page.contentItem, 0, 0)
            page.contentY = Math.max(0, Math.min(page.contentHeight - page.height, pos.y - 12))
            const first = resultTiles.itemAt(0)
            if (first) Pad.focus(first)
        })
    }
    function refreshInstalled() {
        if (!software.connected || installedLoading || Date.now() - installedAt < 15000) return
        installedLoading = true
        software.backend.call("software.catalog",{mode:"installed",query:""},function(result) {
            app.installedLoading = false
            if (!result.error) {
                app.installed = result.items || []
                app.installedAt = Date.now()
            }
        })
    }
    function loadEditorial() {
        curated = editorial.map(function(item) {
            return {id:item.id,name:item.query,summary:item.summary,editorialOnly:true}
        })
        featureIndex = 0
    }
    function loadCategoryShelves() {
        if (visible && section === 0 && !selected && !query && !category)
            shelfScan.restart()
    }
    function scanVisibleShelf() {
        if (!visible || !software.connected || section !== 0 || selected || query || category || shelfBusy) return
        for (let i = 0; i < shelfRepeater.count; ++i) {
            const shelf = shelfRepeater.itemAt(i)
            if (!shelf) continue
            const key = shelf.modelData.query
            if (categoryItems[key] !== undefined) continue
            const y = shelf.mapToItem(page.contentItem, 0, 0).y
            if (y > page.contentY + page.height * 1.25 || y + shelf.height < page.contentY) continue
            shelfBusy = true
            const loading = Object.assign({}, categoryLoading)
            loading[key] = true
            categoryLoading = loading
            software.backend.call("software.catalog",{mode:"shelf",query:key},function(result) {
                const items = Object.assign({}, app.categoryItems)
                const pending = Object.assign({}, app.categoryLoading)
                items[key] = (result.items || []).slice(0, 8)
                pending[key] = false
                app.categoryItems = items
                app.categoryLoading = pending
                app.shelfBusy = false
                app.loadCategoryShelves()
            })
            return
        }
    }
    Timer { id: shelfScan; interval: 100; onTriggered: app.scanVisibleShelf() }
    function chooseSection(index) {
        const old=section
        ++editorialRequest
        section=(index+tabs.length)%tabs.length
        resultPage=0
        selected=null; confirmKind=""; category=""; query=""
        page.contentY=0
        if (section === 0) { if (!curated.length) loadEditorial(); loadCategoryShelves(); refreshInstalled() }
        else if (section === 1) refreshInstalled()
        else if (section === 2) software.refreshCatalog("updates-cached","")
        else software.refreshStatus()
        animatePage(section >= old ? 1 : -1)
        focusContent()
    }
    function searchCategory(label, term) {
        category=label; query=term
        software.refreshCatalog("search",term)
        page.contentY=0; animatePage(1); focusContent()
    }
    function applyVirtualText(value) {
        query=value.trim(); category=""
        if (section === 1) { page.contentY=0; return }
        section=0
        if (query.length >= 2) software.refreshCatalog("search",query)
        page.contentY=0; animatePage(1); focusContent()
    }
    property int editorialRequest: 0
    function openEntry(entry) {
        if (entry.editorialOnly) {
            if (!software.connected) { searchCategory(entry.name,entry.name); return }
            const ticket = ++editorialRequest
            software.backend.call("software.catalog",{mode:"search",query:entry.name},function(result) {
                if (ticket !== app.editorialRequest || !app.visible || app.selected || app.section !== 0 || app.query || app.category) return
                const match=(result.items || []).find(function(p) { return p.id === entry.id && !!p.remote })
                if (match) app.openEntry(match)
                else app.searchCategory(entry.name,entry.name)
            })
            return
        }
        savedScroll=page.contentY
        savedFocus=Pad.targets(page).find(function(t) { return t.activeFocus }) || null
        savedEntryId=entry.id || ""
        selected=entry; details=null; detailError=""; screenshotIndex=0; expanded=false
        permissions=[]; permissionState="loading"; reviewEditing=false; detailReading=false
        const ticket=++detailGeneration
        detailsLoading=!!entry.remote
        if (entry.remote) software.backend.call("software.details",{appId:entry.id,remote:entry.remote},function(result) {
            if (ticket !== app.detailGeneration) return
            app.detailsLoading=false
            if (result.error) app.detailError=String(result.error)
            else app.details=result
        })
        if (entry.remote) software.backend.call("software.permissions",{appId:entry.id,remote:entry.remote,
            scope:(installedEntry(entry) || entry).installation || ""},function(result) {
            if (ticket !== app.detailGeneration) return
            app.permissions=result.permissions || []
            app.permissionState=result.error ? "unavailable" : "ready"
        })
        else permissionState="unavailable"
        page.contentY=0; animatePage(1); focusContent()
    }
    function beginReview() {
        reviewRating=localReview ? localReview.rating : 0
        reviewDraft=localReview ? localReview.text || "" : ""
        reviewEditing=true
        Qt.callLater(function() { Pad.focus(ratingButtons.itemAt(0)) })
    }
    function saveReview() {
        if (!selected || !preferences || reviewRating < 1) return
        let reviews={}
        try { reviews=JSON.parse(preferences.softwareReviewsJson || "{}") || {} } catch (error) {}
        reviews[selected.id]={rating:reviewRating,text:reviewDraft.trim().slice(0,1000)}
        preferences.softwareReviewsJson=JSON.stringify(reviews)
        reviewEditing=false
        Qt.callLater(function() { Pad.focus(reviewButton) })
    }
    function installedEntry(entry) {
        if (!entry) return null
        return installed.find(function(p) {
            return p.id === entry.id && (!entry.remote || !p.remote || p.remote === entry.remote)
        }) || null
    }
    function ask(kind,entry) { confirmEntry=entry; confirmKind=kind; focusContent() }
    function cancel() { confirmKind=""; confirmEntry=null; focusContent() }
    function back() {
        if (confirmKind) { cancel(); return }
        if (reviewEditing) { reviewEditing=false; Qt.callLater(function() { Pad.focus(reviewButton) }); return }
        if (selected) {
            ++detailGeneration; selected=null; page.contentY=savedScroll
            animatePage(-1)
            loadCategoryShelves()
            Qt.callLater(function() {
                const targets=Pad.targets(page)
                const restored=targets.find(function(t) { return t.softwareEntry && t.softwareEntry.id === app.savedEntryId })
                if (restored) Pad.focus(restored)
                else app.focusContent()
            })
        } else if (category || (query && section === 0)) {
            category=""; query=""; page.contentY=0; animatePage(-1); focusContent()
        } else if (query) { query=""; focusContent() }
        else closeRequested()
    }
    function gamepadPress(code) {
        if (keyboard.visible) { keyboard.gamepadPress(code); return }
        if (code === "BTN_EAST") { back(); return }
        if (confirmKind) {
            if (confirmKind === "permissions" && (code === "BTN_DPAD_UP" || code === "BTN_DPAD_DOWN")) {
                permissionsViewport.contentY=Math.max(0,Math.min(permissionsViewport.contentHeight-permissionsViewport.height,
                    permissionsViewport.contentY+(code === "BTN_DPAD_UP" ? -48 : 48)))
                return
            }
            const d={BTN_DPAD_LEFT:[-1,0],BTN_DPAD_RIGHT:[1,0],BTN_DPAD_UP:[0,-1],BTN_DPAD_DOWN:[0,1]}[code]
            if (d) Pad.move(confirmation,d[0],d[1])
            else if (code === "BTN_SOUTH") Pad.activate(confirmation)
            return
        }
        if (code === "BTN_TL" || code === "BTN_TR") {
            const step=code === "BTN_TL" ? -1 : 1
            if (selected) {
                const count=details && details.screenshots ? details.screenshots.length : 0
                if (count) screenshotIndex=(screenshotIndex+step+count)%count
            } else chooseSection(section+step)
            return
        }
        if (code === "BTN_NORTH") {
            if (selected) ask("information",selected)
            else if (section === 1) {
                const item=Pad.targets(page).find(function(t) { return t.activeFocus })
                if (item && item.softwareEntry) ask("options",item.softwareEntry)
            }
            return
        }
        if (code === "BTN_WEST" && section === 1 && !selected) { keyboard.open(app,query,false); return }
        const d={BTN_DPAD_LEFT:[-1,0],BTN_DPAD_RIGHT:[1,0],BTN_DPAD_UP:[0,-1],BTN_DPAD_DOWN:[0,1]}[code]
        if (d) Pad.move(page,d[0],d[1])
        else if (code === "BTN_SOUTH") Pad.activate(page)
    }
    Keys.onPressed: function(event) {
        if (keyboard.visible) return
        const codes={ [Qt.Key_Left]:"BTN_DPAD_LEFT", [Qt.Key_Right]:"BTN_DPAD_RIGHT",
            [Qt.Key_Up]:"BTN_DPAD_UP", [Qt.Key_Down]:"BTN_DPAD_DOWN", [Qt.Key_Return]:"BTN_SOUTH",
            [Qt.Key_Enter]:"BTN_SOUTH", [Qt.Key_Escape]:"BTN_EAST", [Qt.Key_Y]:"BTN_NORTH", [Qt.Key_X]:"BTN_WEST" }
        if (codes[event.key]) { gamepadPress(codes[event.key]); event.accepted=true }
    }
    function consumeRequestedEntry() {
        if (!visible || !software.requestedEntry) return false
        const entry=software.requestedEntry
        software.requestedEntry=null
        if (entry.search) {
            chooseSection(0)
            applyVirtualText(entry.search)
        } else {
            chooseSection(1)
            openEntry(entry)
        }
        return true
    }
    onVisibleChanged: if (visible) {
        if (!consumeRequestedEntry()) {
            if (software.showActivityRequested) { software.showActivityRequested=false; chooseSection(3) }
            else chooseSection(section)
        }
    }
    Component.onCompleted: consumeRequestedEntry()
    Connections {
        target: app.software
        function onRequestedEntryChanged() { app.consumeRequestedEntry() }
        function onConnectedChanged() {
            if (app.visible && app.software.connected) { app.categoryItems=({}); app.refreshInstalled(); app.loadCategoryShelves() }
        }
        function onShowActivityRequestedChanged() {
            if (app.visible && app.software.showActivityRequested) {
                app.software.showActivityRequested=false; app.chooseSection(3)
            }
        }
    }
    component Panel: SurfaceCard {
        theme: app.theme; settings: app.frameSettings
        xrayBackdrop: app.xrayBackdrop; surfaceBackdrop: app.surfaceBackdrop
        cornerRadius: 20
    }
    Panel {
        anchors.fill: parent
        element: ({type:"software-panel",parentType:"software",defaultTone:"surface_container"})
    }
    Flickable {
        id: page
        anchors.fill: parent; anchors.margins: 14
        contentWidth: width
        contentHeight: selected ? detailLayout.height : rootLayout.height
        boundsBehavior: Flickable.StopAtBounds; clip: true
        function revealFocusItem(item) {
            let ancestor=item
            while (ancestor && ancestor !== identity && ancestor !== page) ancestor=ancestor.parent
            if (app.selected && ancestor === identity) {
                app.detailReading=false
                if (contentY > 1 && !headerScroll.running) {
                    headerScroll.from=contentY
                    if (app.reduceMotion) contentY=0
                    else headerScroll.start()
                }
                return
            }
            headerScroll.stop()
            const point=item.mapToItem(contentItem,0,0)
            if (point.y < contentY) contentY=Math.max(0,point.y-8)
            else if (point.y+item.height > contentY+height)
                contentY=Math.max(0,Math.min(contentHeight-height,point.y+item.height-height+8))
        }
        onContentYChanged: {
            if (app.selected && !headerScroll.running && contentY > 48) app.detailReading=true
            app.loadCategoryShelves()
        }
        onHeightChanged: app.loadCategoryShelves()
        onMovementStarted: headerScroll.stop()
        onMovementEnded: if (app.selected && contentY < 8) app.detailReading=false
        NumberAnimation {
            id: headerScroll
            target: page; property: "contentY"; to: 0
            duration: 240; easing.type: Easing.OutCubic
        }
        transform: Translate { id: offset }
        Column {
            id: rootLayout
            width: page.width; spacing: 14
            visible: !app.selected
            Row {
                spacing: 10
                visible: app.section === 0 || app.section === 1
                ActionChip {
                    theme: app.theme; icon: "search"
                    label: app.query && !app.category ? app.query : "Buscar aplicación"
                    onTriggered: keyboard.open(app,app.query,false)
                }
                ActionChip {
                    visible: app.section === 1
                    theme: app.theme; icon: "apps"; label: "Abrir launcher"
                    onTriggered: app.destinationRequested("applications")
                }
                ActionChip {
                    visible: app.section === 0 && (!!app.query || !!app.category)
                    theme: app.theme; label: "Volver a explorar"; onTriggered: app.back()
                }
                ActionChip {
                    visible: app.section === 1
                    theme: app.theme; label: "Ordenar · "+app.sortMode
                    onTriggered: app.sortMode=app.sortMode === "Nombre" ? "Origen" : "Nombre"
                }
                ActionChip {
                    visible: app.section === 1
                    theme: app.theme; label: "Origen · "+app.originFilter
                    onTriggered: {
                        const origins=["Todos"].concat([...new Set(app.installed.map(function(p) { return p.remote }).filter(Boolean))])
                        app.originFilter=origins[(origins.indexOf(app.originFilter)+1)%origins.length]
                    }
                }
            }
            Column {
                width: parent.width; spacing: 14
                visible: app.section === 0 && !app.query && !app.category
                Row {
                    width: parent.width; spacing: 12
                    Local.FeaturedSoftware {
                        width: (parent.width-12)*0.66
                        height: Math.max(150,Math.min(240,page.height*0.42))
                        visible: !!app.feature
                        theme: app.theme; entry: app.feature || ({})
                        currentIndex: app.featureIndex; pageCount: app.curated.length
                        settings: app.frameSettings; reduceMotion: app.reduceMotion
                        xrayBackdrop: app.xrayBackdrop; surfaceBackdrop: app.surfaceBackdrop
                        onTriggered: if (app.feature) app.openEntry(app.feature)
                        onPageSelected: function(index) { app.featureIndex=index }
                    }
                    Column {
                        width: (parent.width-12)*0.34; spacing: 8
                        Repeater {
                            model: app.visible && app.section === 0 && !app.selected && !app.query && !app.category ? app.curated.filter(function(p) { return !app.feature || p.id !== app.feature.id }).slice(0,3) : []
                            delegate: Local.SoftwareTile {
                                required property var modelData
                                width: parent.width
                                height: Math.max(44,(Math.max(150,Math.min(240,page.height*0.42))-16)/3)
                                compact: true; theme: app.theme; entry: modelData
                                frameSettings: app.frameSettings; xrayBackdrop: app.xrayBackdrop; surfaceBackdrop: app.surfaceBackdrop
                                reduceMotion: app.reduceMotion
                                onTriggered: app.openEntry(entry)
                            }
                        }
                    }
                }
                Repeater {
                    id: shelfRepeater
                    model: app.visible && app.section === 0 && !app.selected && !app.query && !app.category ? app.categories : []
                    delegate: Panel {
                        id: shelf
                        required property var modelData
                        readonly property var shelfItems: app.categoryItems[modelData.query] || []
                        readonly property bool isLoading: !!app.categoryLoading[modelData.query]
                        property string focusedName: ""
                        width: parent.width
                        height: shelfCol.implicitHeight + 28
                        element: ({type:"software-category",parentType:"software",defaultTone:"surface_container_low"})
                        Column {
                            id: shelfCol
                            x: 16; y: 14; width: parent.width - 32; spacing: 12
                            Item {
                                width: parent.width
                                height: Math.max(36, seeAllChip.implicitHeight)
                                Row {
                                    anchors.left: parent.left
                                    anchors.right: seeAllChip.left
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 10
                                    Glyph {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 22; height: 22
                                        name: shelf.modelData.icon
                                        tint: app.theme.colors.primary
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: shelf.modelData.label
                                        color: app.theme.colors.on_surface
                                        font.pixelSize: 21; font.weight: Font.Bold
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: shelf.focusedName.length > 0
                                        text: "– " + shelf.focusedName
                                        color: app.theme.colors.primary
                                        font.pixelSize: 18; font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                }
                                ActionChip {
                                    id: seeAllChip
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    theme: app.theme; label: "Ver todo"; icon: "chevron_right"
                                    onTriggered: app.searchCategory(shelf.modelData.label, shelf.modelData.query)
                                }
                            }
                            Row {
                                spacing: 10
                                visible: shelf.isLoading && !shelf.shelfItems.length
                                Dux.DLoadingIndicator {
                                    size: 26
                                    running: visible && !app.reduceMotion
                                    color: app.theme.colors.primary
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Cargando " + shelf.modelData.label.toLowerCase() + "…"
                                    color: app.theme.colors.on_surface_variant
                                    font.pixelSize: 15
                                }
                            }
                            Text {
                                visible: !shelf.isLoading && !shelf.shelfItems.length
                                text: !app.software.connected ? "Supervisor desconectado." : "Sin aplicaciones disponibles en esta categoría."
                                color: app.theme.colors.on_surface_variant
                                font.pixelSize: 15
                            }
                            Flickable {
                                id: shelfScroll
                                width: parent.width; height: 132
                                visible: shelf.shelfItems.length > 0
                                contentWidth: shelfRow.implicitWidth; contentHeight: height
                                clip: true; boundsBehavior: Flickable.StopAtBounds
                                function revealFocusItem(item) {
                                    const p = item.mapToItem(shelfRow, 0, 0)
                                    if (p.x < contentX) contentX = Math.max(0, p.x - 10)
                                    else if (p.x + item.width > contentX + width)
                                        contentX = Math.min(Math.max(0, contentWidth - width), p.x + item.width - width + 10)
                                }
                                Row {
                                    id: shelfRow
                                    spacing: 12
                                    Repeater {
                                        model: shelf.shelfItems
                                        delegate: Local.SoftwareTile {
                                            required property var modelData
                                            width: 152; height: 130
                                            property var softwareEntry: modelData
                                            theme: app.theme; entry: modelData
                                            frameSettings: app.frameSettings; xrayBackdrop: app.xrayBackdrop; surfaceBackdrop: app.surfaceBackdrop
                                            reduceMotion: app.reduceMotion
                                            onActiveFocusChanged: if (activeFocus) shelf.focusedName = modelData.name || modelData.id || ""
                                            onTriggered: app.openEntry(modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Text {
                    visible: !app.curated.length
                    text: !app.software.connected ? "Supervisor desconectado." :
                        !app.software.snapshot.flatpak ? "Flatpak no está disponible en este sistema." :
                        "No hay destacados disponibles en el catálogo local."
                    color: app.theme.colors.on_surface_variant; font.pixelSize: 16
                }
                ActionChip {
                    visible: !app.readOnly && !!app.software.snapshot.flatpak
                    theme: app.theme; label: "Habilitar Flathub para este usuario"
                    onTriggered: app.ask("add-flathub",null)
                }
            }
            Column {
                width: parent.width; spacing: 12
                visible: app.section === 1 || (app.section === 0 && (!!app.query || !!app.category))
                Text {
                    text: app.section === 1 ? "Aplicaciones instaladas" : app.category || "Resultados"
                    color: app.theme.colors.on_surface; font.pixelSize: 22; font.weight: Font.Bold
                }
                Row {
                    width: parent.width; spacing: 10
                    visible: app.section === 1 ? !app.installedItems.length : app.software.loading || !!app.software.error || !app.software.items.length
                    Dux.DLoadingIndicator {
                        size: 28
                        visible: app.section !== 1 && app.software.loading
                        running: visible && !app.reduceMotion
                        color: app.theme.colors.primary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        width: Math.max(40, parent.width - (app.section !== 1 && app.software.loading ? 38 : 0))
                        anchors.verticalCenter: parent.verticalCenter
                        text: app.section === 1 ? "No hay aplicaciones instaladas para mostrar." :
                            app.software.loading ? "Consultando catálogo…" : app.software.error || "No hay resultados."
                        color: app.theme.colors.on_surface_variant; wrapMode: Text.WordWrap; font.pixelSize: 16
                    }
                }
                Grid {
                    id: resultGrid
                    width: parent.width
                    columns: Math.max(1,Math.floor((width+10)/160))
                    spacing: 10
                    Repeater {
                        id: resultTiles
                        model: app.visible && !app.selected ? app.resultWindow : []
                        delegate: Local.SoftwareTile {
                            required property var modelData
                            property var softwareEntry: modelData
                            width: (parent.width-(parent.columns-1)*parent.spacing)/parent.columns
                            theme: app.theme; entry: modelData; reduceMotion: app.reduceMotion
                            frameSettings: app.frameSettings; xrayBackdrop: app.xrayBackdrop; surfaceBackdrop: app.surfaceBackdrop
                            onTriggered: app.openEntry(entry)
                        }
                    }
                }
                Row {
                    visible: app.showingResults && app.resultPages > 1
                    spacing: 12
                    ActionChip {
                        theme: app.theme; icon: "chevron_left"; label: "Anterior"
                        enabled: app.resultPage > 0
                        onTriggered: app.changeResultPage(app.resultPage - 1)
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: (app.resultPage + 1) + " / " + app.resultPages
                        color: app.theme.colors.on_surface_variant
                    }
                    ActionChip {
                        theme: app.theme; icon: "chevron_right"; label: "Siguiente"
                        enabled: app.resultPage + 1 < app.resultPages
                        onTriggered: app.changeResultPage(app.resultPage + 1)
                    }
                }
            }
            Column {
                visible: app.section === 2
                width: parent.width; spacing: 12
                Row {
                    spacing: 12
                    Text { text: "Aplicaciones"; color: app.theme.colors.on_surface; font.pixelSize: 22; font.weight: Font.Bold }
                    ActionChip { theme: app.theme; label: "Comprobar"; icon: "refresh"; onTriggered: app.software.refreshCatalog("updates","") }
                }
                Row {
                    width: parent.width; spacing: 10
                    visible: app.software.loading || !!app.software.error || !app.software.items.length
                    Dux.DLoadingIndicator {
                        size: 28
                        visible: app.software.loading
                        running: visible && !app.reduceMotion
                        color: app.theme.colors.primary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: app.software.loading ? "Comprobando actualizaciones…" : app.software.error || "No hay actualizaciones disponibles."
                        color: app.theme.colors.on_surface_variant; font.pixelSize: 16
                    }
                }
                Repeater {
                    model: app.visible && app.section === 2 && !app.selected ? app.software.items || [] : []
                    delegate: Local.SoftwareTile {
                        required property var modelData
                        width: parent.width; compact: true
                        theme: app.theme; entry: modelData; reduceMotion: app.reduceMotion
                        frameSettings: app.frameSettings; xrayBackdrop: app.xrayBackdrop; surfaceBackdrop: app.surfaceBackdrop
                        onTriggered: app.openEntry(entry)
                    }
                }
                Panel {
                    width: parent.width; height: atomicColumn.implicitHeight+28
                    element: ({type:"software-atomic",parentType:"software"})
                    Column {
                        id: atomicColumn
                        x: 14; y: 14; width: parent.width-28; spacing: 10
                        Text { text: "Sistema Atomic"; color: app.theme.colors.on_surface; font.pixelSize: 22; font.weight: Font.Bold }
                        Text {
                            width: parent.width; wrapMode: Text.WordWrap
                            text: app.software.snapshot.atomic && app.software.snapshot.atomic.available ?
                                "Versión activa: "+(app.software.snapshot.atomic.booted || "desconocida")+
                                (app.software.snapshot.atomic.staged ? " · Reinicio pendiente" : "") : "Proveedor Atomic no disponible."
                            color: app.theme.colors.on_surface_variant
                        }
                        ActionChip {
                            visible: !!app.software.snapshot.atomic && app.software.snapshot.atomic.available
                            enabled: !app.software.checkingAtomic && !app.software.busy
                            theme: app.theme; label: app.software.checkingAtomic ? "Comprobando…" : "Consultar sistema"
                            onTriggered: app.software.checkAtomic()
                        }
                        Text {
                            width: parent.width; wrapMode: Text.WordWrap; visible: !!app.software.atomicCheck
                            text: app.software.atomicCheck ? app.software.atomicCheck.summary : ""
                            color: app.theme.colors.on_surface_variant
                        }
                        ActionChip {
                            visible: !!app.software.atomicCheck && app.software.atomicCheck.available
                            enabled: !app.readOnly
                            theme: app.theme; label: "Preparar actualización"; onTriggered: app.ask("atomic-upgrade",null)
                        }
                    }
                }
            }
            Column {
                visible: app.section === 3
                width: parent.width; spacing: 12
                Text { text: "Actividad de instalaciones"; color: app.theme.colors.on_surface; font.pixelSize: 22; font.weight: Font.Bold }
                Repeater {
                    model: app.visible && app.section === 3 && !app.selected ? [
                        {title:"En curso",items:app.activeOperations},
                        {title:"En cola",items:app.queuedOperations},
                        {title:"Últimos 30 días",items:app.recentOperations}
                    ] : []
                    delegate: Column {
                        id: group
                        required property var modelData
                        width: parent.width; spacing: 8
                        visible: modelData.items.length > 0 || modelData.title === "Últimos 30 días"
                        Text {
                            text: group.modelData.title
                            color: app.theme.colors.on_surface; font.pixelSize: 18; font.weight: Font.DemiBold
                        }
                        Text {
                            visible: !group.modelData.items.length
                            text: "No hay operaciones registradas en los últimos 30 días."
                            color: app.theme.colors.on_surface_variant
                        }
                        Repeater {
                            model: group.modelData.items
                            delegate: OperationCard {
                                required property var modelData
                                operation: modelData
                                width: group.width
                            }
                        }
                    }
                }
            }
        }
        Column {
            id: detailLayout
            width: page.width; spacing: 14
            visible: !!app.selected
            Row {
                id: detailTop
                width: parent.width; spacing: 14
                property real cardHeight: Math.max(220,page.height*(app.detailReading ? 0.50 : 0.78))
                Behavior on cardHeight {
                    enabled: !app.reduceMotion
                    NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                }
                Panel {
                    width: (parent.width-14)*0.34
                    height: detailTop.cardHeight
                    element: ({type:"software-header",parentType:"software",defaultTone:"surface_container_high"})
                    Column {
                        id: identity
                        x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width-32
                        spacing: Math.max(4,Math.min(10,(parent.height-190)/8))
                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.min(88,detailTop.cardHeight*0.25); height: width
                            Image {
                                id: detailIcon
                                anchors.fill: parent
                                source: app.selected ? app.selected.icon || (Quickshell.iconPath(app.selected.id,"application-x-executable") || "") : ""
                                fillMode: Image.PreserveAspectFit; asynchronous: true
                            }
                            Glyph {
                                anchors.fill: parent; visible: detailIcon.status !== Image.Ready
                                name: "system.apps"; tint: app.theme.colors.primary
                            }
                        }
                        Text {
                            width: parent.width; text: app.selected ? app.selected.name || app.selected.id : ""
                            color: app.theme.colors.on_surface; font.pixelSize: 24; font.weight: Font.Bold
                            horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: app.selected ? [app.selected.version,app.selected.remote,
                                (app.installedEntry(app.selected) || app.selected).installation].filter(Boolean).join(" · ") : ""
                            color: app.theme.colors.on_surface_variant; font.pixelSize: 14
                            horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        }
                        ActionChip {
                            id: primaryAction
                            width: parent.width
                            onActiveFocusChanged: if (activeFocus && app.selected) page.revealFocusItem(primaryAction)
                            theme: app.theme; checked: true
                            label: app.section === 2 ? "Actualizar" : app.installedEntry(app.selected) ? "Abrir" : "Instalar"
                            enabled: !!app.installedEntry(app.selected) ? !app.backend.isolated : !app.readOnly
                            onTriggered: {
                                const installed=app.installedEntry(app.selected)
                                if (app.section === 2) app.ask("update",app.selected)
                                else if (installed) app.launchRequested(installed.id)
                                else app.ask("install",app.selected)
                            }
                        }
                        Row {
                            width: parent.width; spacing: 8
                            ActionChip {
                                id: secondaryAction
                                onActiveFocusChanged: if (activeFocus && app.selected) page.revealFocusItem(secondaryAction)
                                width: (parent.width-8)/2
                                theme: app.theme
                                label: app.installedEntry(app.selected) ? "Desinstalar" : "Volver"
                                enabled: !app.installedEntry(app.selected) || (!app.readOnly)
                                onTriggered: app.installedEntry(app.selected)
                                    ? app.ask("uninstall",app.installedEntry(app.selected)) : app.back()
                            }
                            ActionChip {
                                id: infoAction
                                onActiveFocusChanged: if (activeFocus && app.selected) page.revealFocusItem(infoAction)
                                width: (parent.width-8)/2
                                theme: app.theme; label: "Información"
                                onTriggered: app.ask("information",app.selected)
                            }
                        }
                    }
                }
                Panel {
                    width: parent.width-(parent.width-14)*0.34-14
                    height: detailTop.cardHeight
                    element: ({type:"software-gallery",parentType:"software"})
                    Column {
                        anchors.fill: parent; anchors.margins: 12; spacing: 8
                        Panel {
                            width: parent.width
                            height: parent.height-(thumbViewport.visible ? 62 : 0)
                            element: ({type:"software-gallery-image",parentType:"software"})
                            Image {
                                id: shot
                                anchors.fill: parent; anchors.margins: 4
                                source: app.details && app.details.screenshots ? app.details.screenshots[app.screenshotIndex] || "" : ""
                                fillMode: Image.PreserveAspectFit; asynchronous: true; sourceSize.width: 1600
                                opacity: status === Image.Ready ? 1 : 0
                                Behavior on opacity {
                                    enabled: !app.reduceMotion
                                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                                }
                            }
                            Column {
                                anchors.centerIn: parent; spacing: 8
                                visible: shot.status !== Image.Ready
                                Dux.DLoadingIndicator {
                                    size: 38
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: app.detailsLoading || shot.status === Image.Loading
                                    running: visible && !app.reduceMotion
                                    color: app.theme.colors.primary
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: app.detailsLoading || shot.status === Image.Loading ? "Cargando capturas…" :
                                        shot.status === Image.Error ? "No se pudo cargar la captura." : "Sin capturas disponibles"
                                    color: app.theme.colors.on_surface_variant
                                }
                            }
                        }
                        Flickable {
                            id: thumbViewport
                            width: parent.width; height: 54
                            visible: !!app.details && !!app.details.screenshots && app.details.screenshots.length > 1
                            contentWidth: thumbRow.width; contentHeight: height; clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            function revealFocusItem(item) {
                                const p=item.mapToItem(thumbRow,0,0)
                                if (p.x < contentX) contentX=p.x
                                else if (p.x+item.width > contentX+width) contentX=p.x+item.width-width
                            }
                            Row {
                                id: thumbRow
                                spacing: 8
                                Repeater {
                                    model: app.selected && app.details && app.details.screenshots ? app.details.screenshots : []
                                    delegate: FocusScope {
                                        id: thumb
                                        required property string modelData
                                        required property int index
                                        width: 84; height: 52
                                        readonly property bool gamepadFocusable: true
                                        function gamepadActivate() { app.screenshotIndex=index }
                                        Image { anchors.fill: parent; source: thumb.modelData; fillMode: Image.PreserveAspectFit; asynchronous: true; sourceSize.width: 180 }
                                        Rectangle {
                                            anchors.fill: parent; color: "transparent"; radius: 6
                                            border.width: thumb.index === app.screenshotIndex || thumb.activeFocus ? 2 : 0
                                            border.color: app.theme.colors.primary
                                            Behavior on border.width {
                                                enabled: !app.reduceMotion
                                                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                                            }
                                        }
                                        Dux.StateLayer {
                                            anchors.fill: parent
                                            hovered: containsMouse
                                            focused: thumb.activeFocus
                                            stateColor: app.theme.colors.primary
                                            cornerRadius: 6
                                            enableRipple: !app.reduceMotion && Style.enableRippleEffects
                                            enabledCursorShape: Qt.PointingHandCursor
                                            onClicked: { thumb.forceActiveFocus(); thumb.gamepadActivate() }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Row {
                id: infoRow
                width: parent.width; spacing: 10
                Panel {
                    id: descriptionPanel
                    width: (infoRow.width-30)*0.40
                    height: Math.max(165,descColumn.implicitHeight+28)
                    element: ({type:"software-description",parentType:"software"})
                    Column {
                        id: descColumn
                        x: 14; y: 14; width: parent.width-28; spacing: 8
                        Text { text: "Descripción"; color: app.theme.colors.on_surface; font.pixelSize: 22; font.weight: Font.Bold }
                        Text {
                            width: parent.width
                            text: app.detailsLoading ? "Consultando metadatos…" :
                                app.details ? app.details.description || app.details.summary || "Sin descripción." :
                                app.detailError || "Descripción no disponible."
                            color: app.theme.colors.on_surface_variant; font.pixelSize: 16; wrapMode: Text.WordWrap
                            maximumLineCount: app.expanded ? 1000 : 3; elide: Text.ElideRight
                        }
                        ActionChip {
                            visible: !!app.details && !!app.details.description && app.details.description.length > 180
                            theme: app.theme; label: app.expanded ? "Leer menos" : "Leer más"
                            onTriggered: app.expanded=!app.expanded
                        }
                    }
                }
                Panel {
                    width: (infoRow.width-30)*0.19; height: descriptionPanel.height
                    element: ({type:"software-rating",parentType:"software"})
                    Column {
                        x: 14; y: 14; width: parent.width-28; spacing: 8
                        Text { text: "Valoración"; color: app.theme.colors.on_surface; font.pixelSize: 20; font.weight: Font.Bold }
                        Text {
                            width: parent.width
                            text: app.localReview ? app.localReview.rating+" / 5 · Tu valoración" : "Sin valoración local"
                            color: app.theme.colors.on_surface_variant; wrapMode: Text.WordWrap
                        }
                        ActionChip { theme: app.theme; label: app.localReview ? "Editar" : "Valorar"
                            onTriggered: app.beginReview() }
                    }
                }
                Panel {
                    width: (infoRow.width-30)*0.22; height: descriptionPanel.height
                    element: ({type:"software-permissions",parentType:"software"})
                    Column {
                        x: 14; y: 14; width: parent.width-28; spacing: 8
                        Text { text: "Permisos"; color: app.theme.colors.on_surface; font.pixelSize: 20; font.weight: Font.Bold }
                        Text {
                            width: parent.width
                            text: app.permissionState === "loading" ? "Consultando…" :
                                app.permissionState !== "ready" ? "Sin metadatos de permisos" :
                                app.permissions.length ? app.permissions.length+" reglas del manifiesto" : "Sin reglas adicionales"
                            color: app.theme.colors.on_surface_variant; wrapMode: Text.WordWrap
                        }
                        ActionChip {
                            visible: app.permissionState === "ready" && app.permissions.length > 0
                            theme: app.theme; label: "Ver permisos"
                            onTriggered: app.ask("permissions",app.selected)
                        }
                    }
                }
                Panel {
                    width: (infoRow.width-30)*0.19; height: descriptionPanel.height
                    element: ({type:"software-origin",parentType:"software"})
                    Column {
                        x: 14; y: 14; width: parent.width-28; spacing: 8
                        Text { text: "Origen"; color: app.theme.colors.on_surface; font.pixelSize: 20; font.weight: Font.Bold }
                        Text {
                            width: parent.width
                            text: app.selected ? ["Flatpak",app.selected.remote,
                                (app.installedEntry(app.selected) || app.selected).installation].filter(Boolean).join(" · ") : ""
                            color: app.theme.colors.on_surface_variant; wrapMode: Text.WordWrap
                        }
                    }
                }
            }
            Panel {
                width: parent.width
                height: comments.implicitHeight+28
                element: ({type:"software-comments",parentType:"software"})
                Column {
                    id: comments
                    x: 14; y: 14; width: parent.width-28; spacing: 10
                    Text { text: "Comentarios locales"; color: app.theme.colors.on_surface; font.pixelSize: 22; font.weight: Font.Bold }
                    Text {
                        width: parent.width; visible: !app.reviewEditing
                        text: app.localReview ? app.localReview.text || "Valoración guardada sin comentario." : "Todavía no has escrito un comentario."
                        color: app.theme.colors.on_surface_variant; wrapMode: Text.Wrap
                    }
                    ActionChip {
                        id: reviewButton
                        visible: !app.reviewEditing && !!app.preferences
                        theme: app.theme; label: app.localReview ? "Editar comentario" : "Escribir comentario"
                        onTriggered: app.beginReview()
                    }
                    Row {
                        visible: app.reviewEditing; spacing: 8
                        Repeater {
                            id: ratingButtons
                            model: 5
                            delegate: ActionChip {
                                required property int index
                                theme: app.theme; label: String(index+1)
                                checked: app.reviewRating === index+1
                                onTriggered: app.reviewRating=index+1
                            }
                        }
                    }
                    ActionChip {
                        visible: app.reviewEditing
                        theme: app.theme; label: app.reviewDraft ? app.reviewDraft : "Escribir comentario"
                        onTriggered: keyboard.open(reviewInput,app.reviewDraft,false)
                    }
                    Row {
                        visible: app.reviewEditing; spacing: 8
                        ActionChip { theme: app.theme; label: "Guardar"; checked: true
                            enabled: app.reviewRating > 0; onTriggered: app.saveReview() }
                        ActionChip { theme: app.theme; label: "Cancelar"; onTriggered: app.back() }
                    }
                }
            }
        }
    }
    ParallelAnimation {
        id: transition
        NumberAnimation { target: page; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation {
            target: offset; property: "x"; to: 0; duration: 340
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Style.expressiveCurves.expressiveDefaultSpatial
        }
    }
    onReduceMotionChanged: if (reduceMotion) { transition.stop(); page.opacity=1; offset.x=0 }
    Item {
        id: confirmation
        anchors.fill: parent
        z: 5
        visible: !!app.confirmKind || opacity > 0.01
        enabled: !!app.confirmKind
        opacity: app.confirmKind ? 1 : 0
        Behavior on opacity {
            enabled: !app.reduceMotion
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }
        Rectangle {
            anchors.fill: parent; color: Qt.alpha(app.theme.colors.scrim,0.75)
            MouseArea { anchors.fill: parent; onClicked: app.cancel() }
        }
        Panel {
            anchors.centerIn: parent
            width: Math.min(480,parent.width-24); height: confirmColumn.implicitHeight+36
            element: ({type:"software-confirm",parentType:"software",defaultTone:"surface_container_high"})
            scale: app.confirmKind ? 1.0 : 0.94
            Behavior on scale {
                enabled: !app.reduceMotion
                NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
            }
            MouseArea { anchors.fill: parent }
            Column {
                id: confirmColumn
                anchors.fill: parent; anchors.margins: 18; spacing: 12
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: app.confirmKind === "permissions" ? "Permisos de la aplicación" :
                        app.confirmKind === "information" || app.confirmKind === "options" ?
                        (app.confirmEntry ? app.confirmEntry.name || app.confirmEntry.id : "Aplicación") :
                        "¿"+({install:"Instalar",update:"Actualizar",uninstall:"Desinstalar",
                        "atomic-upgrade":"Preparar actualización del sistema","add-flathub":"Habilitar Flathub",
                        cancel:"Interrumpir operación"})[app.confirmKind]+" "+
                        (app.confirmEntry ? app.confirmEntry.name || app.confirmEntry.appId || "" : "")+"?"
                    color: app.theme.colors.on_surface; font.pixelSize: 20
                }
                Text {
                    visible: app.confirmKind === "information"
                    width: parent.width; wrapMode: Text.WordWrap
                    text: app.confirmEntry ? [app.confirmEntry.id,app.confirmEntry.remote,app.confirmEntry.installation].filter(Boolean).join(" · ") : ""
                    color: app.theme.colors.on_surface_variant
                }
                Flickable {
                    id: permissionsViewport
                    visible: app.confirmKind === "permissions"
                    width: parent.width; height: Math.min(240,permissionText.implicitHeight)
                    contentWidth: width; contentHeight: permissionText.implicitHeight
                    clip: true; boundsBehavior: Flickable.StopAtBounds
                    Text {
                        id: permissionText
                        width: parent.width; text: app.permissions.join("\n")
                        color: app.theme.colors.on_surface_variant; wrapMode: Text.WrapAnywhere
                    }
                }
                Row {
                    spacing: 8
                    ActionChip {
                        visible: app.confirmKind === "options"
                        theme: app.theme; label: "Abrir ficha"; checked: true
                        onTriggered: { const entry=app.confirmEntry; app.cancel(); app.openEntry(entry) }
                    }
                    ActionChip {
                        visible: app.confirmKind === "options"
                        theme: app.theme; label: "Desinstalar"; enabled: !app.readOnly
                        onTriggered: app.ask("uninstall",app.confirmEntry)
                    }
                    ActionChip {
                        visible: app.confirmKind !== "information" && app.confirmKind !== "options" && app.confirmKind !== "permissions"
                        theme: app.theme; label: app.software.busy && !["cancel","information","permissions","options"].includes(app.confirmKind) ? "Añadir a cola" : "Confirmar"; checked: true
                        onTriggered: {
                            const kind=app.confirmKind, entry=app.confirmEntry
                            app.confirmKind=""; app.confirmEntry=null
                            if (kind === "cancel") app.software.cancelOperation(entry.id)
                            else app.software.start(kind,entry)
                            app.focusContent()
                        }
                    }
                    ActionChip { theme: app.theme; label: "Volver"; onTriggered: app.cancel() }
                }
            }
        }
    }
    Item {
        id: reviewInput
        function applyVirtualText(value) { app.reviewDraft=value.slice(0,1000) }
    }
    ControllerKeyboard {
        id: keyboard
        anchors.fill: parent; z: 8
        theme: app.theme
        onClosed: app.focusContent()
    }
}
