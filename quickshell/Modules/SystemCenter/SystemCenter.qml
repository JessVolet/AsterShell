pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import "../../Widgets"
import "../../Services/GamepadFocus.js" as Pad
import "../../Services/NavigationMotion.js" as Motion

Item {
    id: center
    property var hapticService: null
    required property var theme
    required property var backend
    required property var systemData
    required property var sleepLock
    required property var updates
    property var shellBackend: null
    property var notificationService: null
    property var frameDockRegistry
    readonly property real frameHeadingRight: heading.x+heading.width+12
    required property var preferences
    required property var framePreferences
    property Item wallpaperSource
    property Item surfaceBackdrop
    readonly property var settingsCardMaterials: ({
        settings: center.framePreferences.values, xrayBackdrop: center.wallpaperSource, surfaceBackdrop: center.surfaceBackdrop
    })
    property bool wallpaperAvailable: false
    property url previewWallpaperUrl
    property bool fullscreen: false
    property int effectiveScale: 100
    property string route: "general"
    property string zone: "nav"
    property alias searchQuery: search.query
    readonly property bool dc: route.startsWith("dc:")
    readonly property string dcSection: dc ? route.slice(3) : ""
    readonly property var activePage: pageLoader.item
    readonly property var destinations: [
        {id:"general",label:"General",icon:"system.settings"},
        {id:"appearance",label:"Apariencia",icon:"appearance.palette"},
        {id:"display",label:"Pantalla",icon:"control.display"},
        {id:"accessibility",label:"Accesibilidad",icon:"appearance.accessibility"},
        {id:"osd",label:"Indicadores en pantalla",icon:"control.osd"},
        {id:"island",label:"Isla dinámica",icon:"appearance.island"},
        {id:"gestures",label:"Gestos táctiles",icon:"controls.input"},
        {id:"notifications",label:"Notificaciones",icon:"notification.bell"},
        {id:"controls",label:"Controles",icon:"input.gamepad"},
        {id:"devices",label:"Mandos",icon:"input.controller_settings"},
        {id:"profiles",label:"Perfiles de mando",icon:"input.controller_settings"},
        {id:"remap",label:"Remapeo del mando",icon:"input.remap"},
        {id:"haptics",label:"Vibración",icon:"input.haptics"},
        {id:"shortcuts",label:"Atajos del mando",icon:"input.shortcuts"},
        {id:"audio",label:"Audio",icon:"media.volume"},
        {id:"network",label:"Red",icon:"network.wifi"},
        {id:"bluetooth",label:"Bluetooth",icon:"network.bluetooth"},
        {id:"media",label:"Reproducción",icon:"media.play"},
        {id:"power",label:"Energía",icon:"power.battery"},
        {id:"hardware",label:"Hardware y almacenamiento",icon:"system.hardware"},
        {id:"datetime",label:"Fecha y hora",icon:"system.clock"},
        {id:"security",label:"Seguridad y cuenta",icon:"security.lock"},
        {id:"library",label:"Biblioteca",icon:"library.games"},
        {id:"romSources",label:"Fuentes de juegos",icon:"storage.roms"},
        {id:"integrations",label:"Integraciones de juegos",icon:"system.extension"},
        {id:"vault",label:"Galería de capturas",icon:"media.screenshot"},
        {id:"sessionTools",label:"Capturas y sesión",icon:"media.recording"},
        {id:"vshell",label:"V-Shell",icon:"brand"},
        {id:"dconsole",label:"Dconsole",icon:"system.settings"}
    ]
    readonly property var navEntries: {
        const query=search.query.trim().toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g,"")
        const entries=[]
        for (const entry of destinations) {
            const children=entry.id==="dconsole" && (dc || query)
                ? sections.map(s => ({id:"dc:"+s.id,label:s.label,icon:"arrow",indented:true}))
                : entry.id==="appearance" && (route==="appearance:surfaces" || query)
                    ? [{id:"appearance:surfaces",label:"Superficies y vidrio",icon:"palette",indented:true}] : []
            const keywords={appearance:"tema color fondo wallpaper paleta", display:"pantalla escala brillo resolución", controls:"mando gamepad botones vibración", audio:"volumen sonido micrófono salida", network:"wifi wi-fi bluetooth internet conexión", power:"batería suspensión energía carga", library:"juegos rom arte", vault:"capturas grabaciones", vshell:"versión actualizar registros", dconsole:"perfiles servicios", "dc:gamepad":"mando controlador remapeo", "appearance:surfaces":"frame vidrio opacidad desenfoque"}
            const matches=e => (e.label+" "+(keywords[e.id] || "")).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g,"").includes(query)
            if (!query || matches(entry)) entries.push(entry)
            for (const child of children) if (!query || matches(child)) entries.push(child)
        }
        return entries
    }
    readonly property var sections: [
        {id:"ambient",label:"Actividad"}, {id:"supervisor",label:"Tareas"},
        {id:"gamepad",label:"Mando"}, {id:"capture",label:"Capturas"},
        {id:"library",label:"Biblioteca"}, {id:"discord",label:"Discord"},
        {id:"social",label:"Multimedia"}, {id:"credentials",label:"Credenciales"},
        {id:"hooks",label:"Hooks"}
    ]
    signal closeRequested()
    signal externalRequested(string destination)
    signal commandRequested(string command, var value)
    onVisibleChanged: if (visible) Qt.callLater(focusNav)
    property var navFocusTarget: null
    property var returnFocus: null
    property string pendingRoute: ""
    readonly property bool confirming: pendingRoute !== ""
    readonly property bool hasPendingChanges: !!activePage && activePage.hasUnsaved === true
    function openKeyboard(field,value,secret) {
        returnFocus=field
        textKeyboard.open(field,value,secret)
    }
    function open(section) {
        pendingRoute=""
        route=section || "general"
        zone="nav"
        motion.restart()
        Qt.callLater(focusNav)
    }
    function focusNav() {
        zone="nav"
        const index=navEntries.findIndex(d => d.id===route)
        const item=navRepeater.itemAt(Math.max(0,index))
        if (item) Pad.focus(item)
    }
    function focusContent() {
        zone="content"
        Pad.focus(Pad.targets(contentPane)[0])
    }
    function navigate(section, fromNav, discard) {
        if (!discard && route!==section && hasPendingChanges) {
            pendingRoute=section
            Qt.callLater(function() { Pad.focus(cancelLeave) })
            return
        }
        if (route!==section) {
            route=section
            motion.restart()
        }
        if (fromNav) Qt.callLater(focusContent)
    }
    function focusSection(section) {
        const destination=section==="dconsole" ? "dc:ambient" : section
        if (route===destination || confirming || textKeyboard.visible) return
        if (hasPendingChanges) return
        const changesTree=dc !== destination.startsWith("dc:")
        navigate(destination,false)
        if (changesTree) Qt.callLater(focusNav)
    }
    function previewSection(section, item) {
        const destination=section==="dconsole" ? "dc:ambient" : section
        if (confirming || textKeyboard.visible) return
        // Hover must never discard a form or open a confirmation dialog.
        if (route!==destination && hasPendingChanges) return
        if (!item.activeFocus) item.focusFromPointer()
        zone="nav"
        if (route!==destination) navigate(destination,false)
    }
    function requestExternal(destination) {
        if (hasPendingChanges) {
            pendingRoute="external:"+destination
            Qt.callLater(function() { Pad.focus(cancelLeave) })
        } else externalRequested(destination)
    }
    function requestClose() {
        if (hasPendingChanges) {
            pendingRoute="__close"
            Qt.callLater(function() { Pad.focus(cancelLeave) })
        } else closeRequested()
    }
    function discardAndLeave() {
        const next=pendingRoute
        pendingRoute=""
        if (next==="__close") closeRequested()
        else if (next.startsWith("external:")) externalRequested(next.slice(9))
        else navigate(next,true,true)
    }
    function cancelConfirmation() { pendingRoute=""; Qt.callLater(focusNav) }
    function back() {
        if (route==="appearance:surfaces") {
            navigate("appearance",false)
            Qt.callLater(focusNav)
            return
        }
        if (route==="vault" && activePage && activePage.selected) {
            activePage.selected=null
            return
        }
        if (route==="network" && activePage && activePage.passwordPrompt) {
            activePage.cancelPassword()
            return
        }
        if (zone==="content") focusNav()
        else requestClose()
    }
    function contentScope() {
        if (route==="vault" && activePage && activePage.selected) return activePage.detailScope
        if (route==="network" && activePage && activePage.passwordPrompt)
            return activePage.promptScope
        return contentPane
    }
    function move(dx,dy) {
        if (zone==="nav") {
            if (dx>0) { focusContent(); return }
            if (dy) Pad.move(navPane,0,dy)
        } else {
            const scope=contentScope()
            if (dx && Pad.adjust(scope,dx)) return
            if (route==="vault" && activePage && activePage.selected) { Pad.move(scope,dx,dy); return }
            if (route==="vault" && activePage && activePage.moveGrid(dx,dy)) return
            if (scope!==contentPane) { Pad.move(scope,dx,dy); return }
            Pad.move(scope,dx,dy)
        }
    }
    function activate() {
        if (zone==="nav") Pad.activate(navPane)
        else Pad.activate(contentScope())
    }
    function gamepadPress(code) {
        if (textKeyboard.visible) { textKeyboard.gamepadPress(code); return }
        if (confirming) {
            if (code==="BTN_EAST") cancelConfirmation()
            else if (code==="BTN_SOUTH") Pad.activate(confirmPanel)
            else if (code==="BTN_DPAD_LEFT" || code==="BTN_DPAD_RIGHT")
                Pad.move(confirmPanel,code==="BTN_DPAD_LEFT" ? -1 : 1,0)
            return
        }
        const dirs={BTN_DPAD_LEFT:[-1,0],BTN_DPAD_RIGHT:[1,0],BTN_DPAD_UP:[0,-1],BTN_DPAD_DOWN:[0,1]}
        if (code==="BTN_EAST") back()
        else if (code==="BTN_SOUTH") activate()
        else if (dirs[code]) move(dirs[code][0],dirs[code][1])
    }
    function handleKey(key) {
        if (textKeyboard.visible) return false
        if (confirming) {
            if (key===Qt.Key_Escape) cancelConfirmation()
            else if (key===Qt.Key_Left || key===Qt.Key_Right) Pad.move(confirmPanel,key===Qt.Key_Left ? -1 : 1,0)
            else if (key===Qt.Key_Return || key===Qt.Key_Enter || key===Qt.Key_Space) Pad.activate(confirmPanel)
            else return false
            return true
        }
        if (key===Qt.Key_Escape || key===Qt.Key_Backspace) back()
        else if (key===Qt.Key_Left) move(-1,0)
        else if (key===Qt.Key_Right) move(1,0)
        else if (key===Qt.Key_Up) move(0,-1)
        else if (key===Qt.Key_Down) move(0,1)
        else if (key===Qt.Key_Return || key===Qt.Key_Enter || key===Qt.Key_Space) activate()
        else return false
        return true
    }
    // The shell draws the continuous Frame contour and its content fill.
    MouseArea {
        x: 12; y: 76; width: parent.width-24; height: parent.height-88
    }
    // Independent, configurable cards leave the wallpaper visible in the gaps.
    SurfaceCard {
        x: navPane.x; y: navPane.y+56
        width: navPane.width; height: Math.max(1,navPane.height-56)
        theme: center.theme; settings: center.framePreferences.values
        xrayBackdrop: center.wallpaperSource; surfaceBackdrop: center.surfaceBackdrop
        cornerRadius: 20
        element: ({type:"settings-nav",parentType:"system-center",defaultTone:"surface"})
    }
    SurfaceCard {
        x: contentPane.x-16; y: contentPane.y-12
        width: contentPane.width+24; height: contentPane.height+24
        theme: center.theme; settings: center.framePreferences.values
        xrayBackdrop: center.wallpaperSource; surfaceBackdrop: center.surfaceBackdrop
        cornerRadius: 20
        element: ({type:"settings-content",parentType:"system-center",defaultTone:"surface"})
    }
    Row {
        id: heading
        x: 60; y: 92; height: 40
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Configuración"
            color: center.theme.colors.on_surface
            font.pixelSize: 26; font.weight: Font.Bold
        }
    }
    FrameFooter {
        id: footer
        x: 60; y: parent.height-56
        theme: center.theme; compact: true
        reduceMotion: center.preferences.reduceMotion
        maxWidth: Math.max(0,center.width-120)
        hints: [{key:"✥",label:"Navegar",priority:2},
            {key:"A",label:"Seleccionar",priority:3},{key:"B",label:"Volver",priority:4}]
    }
    FrameDock {
        registry: center.frameDockRegistry
        target: footer; side: "bottom"; maxGap: 36; padding: 4
        enabled: center.visible
    }
    FocusScope {
        id: navPane
        onActiveFocusChanged: if (activeFocus) center.zone="nav"
        x: 32; y: 148; width: Math.min(300,Math.max(164,center.width*0.23)); height: Math.max(1,parent.height-216)
        SettingsSearch {
            id: search
            x: 4; y: 0; width: parent.width-8
            theme: center.theme
            onEditRequested: function(field,value,secret) { center.openKeyboard(field,value,secret) }
        }
        SettingsFlickable {
            id: navScroll
            reduceMotion: center.preferences.reduceMotion
            x: 4; y: 56; width: parent.width-8; height: Math.max(1,parent.height-56)
            contentWidth: width; contentHeight: navList.implicitHeight+8
            clip: true; boundsBehavior: Flickable.StopAtBounds
            Rectangle {
                id: navFocusRing
                readonly property var target: center.navFocusTarget
                x: target ? target.mapToItem(navScroll.contentItem,0,0).x + (target.indented ? 18 : 0) : 0
                y: target ? target.mapToItem(navScroll.contentItem,0,0).y : 0
                width: target ? target.width-(target.indented ? 18 : 0) : 0
                height: target ? target.height : 0
                radius: 14
                color: "transparent"
                border.width: 2
                border.color: center.theme.colors.primary
                visible: !!target && target.activeFocus && !target.pointerFocused
                z: 3
                Behavior on y {
                    enabled: navFocusRing.visible && !center.preferences.reduceMotion
                    NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                }
                Behavior on height {
                    enabled: navFocusRing.visible && !center.preferences.reduceMotion
                    NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                }
            }
            Column {
                id: navList
                width: navScroll.width; spacing: 3
                Repeater {
                    id: navRepeater
                    model: center.navEntries
                    delegate: SettingsNavItem {
                        id: navItem
                        required property var modelData
                        width: navList.width
                        theme: center.theme
                        label: modelData.label
                        iconName: modelData.icon
                        indented: !!modelData.indented
                        selected: center.route===modelData.id
                        animatedFocus: true
                        onPreviewed: center.previewSection(modelData.id, navItem)
                        onTriggered: {
                            const destination=modelData.id
                            search.query=""
                            center.navigate(destination==="dconsole" ? "dc:ambient" : destination,true)
                        }
                        onActiveFocusChanged: if (activeFocus) {
                            center.zone="nav"
                            center.navFocusTarget=navItem
                            center.focusSection(modelData.id)
                        }
                    }
                }
                Text {
                    visible: center.navEntries.length===0
                    width: parent.width; text: "Sin resultados"
                    color: center.theme.colors.on_surface_variant
                    font.pixelSize: 15; padding: 10
                }
            }
        }
    }
    Rectangle {
        x: navPane.x+navPane.width+8; y: navPane.y
        width: 1; height: navPane.height
        color: center.theme.colors.outline_variant
    }
    FocusScope {
        id: contentPane
        onActiveFocusChanged: if (activeFocus) center.zone="content"
        x: navPane.x+navPane.width+32; y: 148
        width: Math.max(1,parent.width-x-36); height: Math.max(1,parent.height-y-72)
    function contentFocusTarget() {
        let item=center.Window.window ? center.Window.window.activeFocusItem : null
        let candidate=null
        while (item && item!==contentPane) {
            if (!candidate && item.gamepadFocusable===true) candidate=item
            item=item.parent
        }
        return item===contentPane ? candidate : null
    }
    function contentFocusRect(item) {
        if (!item) return Qt.rect(0,0,0,0)
        // Read scroll offsets so the binding follows animated reveals.
        let ancestor=item.parent
        while (ancestor && ancestor!==contentPane) {
            if (typeof ancestor.contentY==="number") { const offset=ancestor.contentY }
            ancestor=ancestor.parent
        }
        const point=item.mapToItem(contentPane,0,0)
        return Qt.rect(point.x,point.y,item.width,item.height)
    }
    MovingFocus {
        id: contentFocus
        readonly property var target: contentPane.contentFocusTarget()
        targetRect: contentPane.contentFocusRect(target)
        active: center.zone==="content" && !!target
        tint: center.theme.colors.primary
        reduceMotion: center.preferences.reduceMotion
        z: 5
    }
        Item {
            id: pageSlot
            y: 0
            width: parent.width; height: Math.max(1,parent.height-y)
            clip: true
            Loader {
                id: pageLoader
                anchors.fill: parent
                transform: Translate { id: slide; x: 0 }
                sourceComponent: center.dc ? (center.dcSection === "hooks" ? hooksPage : dcPage) :
                    center.route==="appearance:surfaces" ? surfacesPage :
                    center.route==="accessibility" ? accessibilityPage :
                    center.route==="osd" ? osdPage :
                    center.route==="island" ? islandPage :
                    center.route==="gestures" ? gesturesPage :
                    center.route==="notifications" ? notificationsPage :
                    center.route==="hardware" ? hardwarePage :
                    center.route==="display" ? displaySettingsPage :
                    center.route==="bluetooth" ? bluetoothPage :
                    center.route==="media" ? mediaSettingsPage :
                    center.route==="romSources" ? romSourcesPage :
                    center.route==="integrations" ? integrationsPage :
                    center.route==="devices" ? devicesPage :
                    center.route==="profiles" ? profilesPage :
                    center.route==="remap" ? remapPage :
                    center.route==="haptics" ? hapticsPage :
                    center.route==="shortcuts" ? shortcutsPage :
                    center.route==="audio" ? audioPage : center.route==="network" ? networkPage :
                    center.route==="power" ? powerPage : center.route==="sessionTools" ? sessionToolsPage : center.route==="vault" ? vaultPage :
                    center.route==="general" ? generalPage : center.route==="vshell" ? vShellPage : shellPage
            }
        }
    }
    ParallelAnimation {
        id: motion
        NumberAnimation { target: pageSlot; property: "opacity"; from: 0; to: 1; duration: Motion.duration("fade",center.framePreferences.values.motionMs,center.preferences.reduceMotion); easing.type: Easing.OutCubic }
        NumberAnimation { target: slide; property: "x"; from: center.preferences.reduceMotion ? 0 : 18; to: 0; duration: Motion.duration("page",center.framePreferences.values.motionMs,center.preferences.reduceMotion); easing.type: Easing.OutCubic }
    }
    Component {
        id: generalPage
        Item {
            SettingsFlickable {
                id: generalScroll
                reduceMotion: center.preferences.reduceMotion
                anchors.fill: parent
                contentWidth: width; contentHeight: generalBody.implicitHeight+20
                clip: true; boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: generalBody
                    width: generalScroll.width; spacing: 10
                    Text {
                        width: parent.width; text: "General"
                        color: center.theme.colors.on_surface; font.pixelSize: 32; font.weight: Font.Bold
                    }
                    Text {
                        width: parent.width; wrapMode: Text.WordWrap
                        text: "Preferencias generales del sistema."
                        color: center.theme.colors.on_surface_variant; font.pixelSize: 16
                    }
                    SettingAction {
                        theme: center.theme
                        label: "Centro de software"
                        description: "Instalar y actualizar aplicaciones y consultar Atomic."
                        onTriggered: center.requestExternal("software")
                    }
                    SettingAction {
                        theme: center.theme
                        label: "Notificaciones"
                        description: "Servidor, No molestar y reglas por aplicación."
                        onTriggered: center.navigate("notifications", true)
                    }
                }
            }
        }
    }
    Component {
        id: vShellPage
        VShellPage {
            theme: center.theme; preferences: center.preferences
            updates: center.updates; shellBackend: center.shellBackend; backend: center.backend
        }
    }
    Component {
        id: romSourcesPage
        RomSourcesPage {
            theme: center.theme
            backend: center.backend
            showBack: false
            onBackRequested: center.focusNav()
            onTextEntryRequested: function(field,value,secret) { center.openKeyboard(field,value,secret) }
        }
    }
    Component {
        id: bluetoothPage
        BluetoothSettingsPage {
            theme: center.theme
            simulator: center.systemData ? center.systemData.simulator : null
            showBack: false
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: mediaSettingsPage
        MediaSettingsPage {
            theme: center.theme
            systemData: center.systemData
            reduceMotion: center.preferences.reduceMotion
            showBack: false
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: hapticsPage
        HapticsSettingsPage {
            theme: center.theme
            preferences: center.preferences
            haptics: center.hapticService
        }
    }
    Component {
        id: displaySettingsPage
        DisplaySettingsPage {
            theme: center.theme
            preferences: center.preferences
            fullscreen: center.fullscreen
            effectiveScale: center.effectiveScale
            onCommandRequested: function(command,value) { center.commandRequested(command,value) }
            onNavigateRequested: function(section) { center.navigate(section,false) }
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: hardwarePage
        HardwarePage {
            backend: center.backend
            theme: center.theme
            reduceMotion: center.preferences.reduceMotion
            showBack: false
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: osdPage
        OsdSettingsPage {
            theme: center.theme
            preferences: center.preferences
        }
    }
    Component {
        id: profilesPage
        ControllerProfilesPage {
            theme: center.theme
            backend: center.backend
            onTextEntryRequested: function(field,value,secret) { center.openKeyboard(field,value,secret) }
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: shortcutsPage
        ControllerShortcutsPage {
            theme: center.theme
            backend: center.backend
        }
    }
    Component {
        id: remapPage
        ControllerRemapPage {
            theme: center.theme
            backend: center.backend
        }
    }
    Component {
        id: integrationsPage
        IntegrationsPage {
            theme: center.theme
            backend: center.backend
            onNavigateRequested: function(route) { center.navigate(route, true) }
        }
    }
    Component {
        id: notificationsPage
        NotificationSettingsPage {
            theme: center.theme
            preferences: center.preferences
            service: center.notificationService
        }
    }
    Component {
        id: islandPage
        IslandSettingsPage {
            theme: center.theme
            preferences: center.preferences
            framePreferences: center.framePreferences
            showBack: false
        }
    }
    Component {
        id: gesturesPage
        TouchGesturesPage {
            theme: center.theme
            preferences: center.preferences
            showBack: false
        }
    }
    Component {
        id: devicesPage
        ControllerDevicesPage {
            theme: center.theme
            backend: center.backend
        }
    }
    Component {
        id: accessibilityPage
        AccessibilityPage {
            theme: center.theme
            preferences: center.preferences
            effectiveScale: center.effectiveScale
        }
    }
    Component {
        id: shellPage
        ShellSettings {
            theme: center.theme; preferences: center.preferences; framePreferences: center.framePreferences
            sleepLock: center.sleepLock
            section: center.route; fullscreen: center.fullscreen; effectiveScale: center.effectiveScale
            onCommandRequested: function(command,value) { center.commandRequested(command,value) }
            onNavigateRequested: function(section) { center.navigate(section,false) }
            onTextEntryRequested: function(field,value,secret) { center.openKeyboard(field,value,secret) }
        }
    }
    Component {
        id: surfacesPage
        SurfaceSettings {
            theme: center.theme
            preferences: center.framePreferences
            wallpaperUrl: center.preferences.backgroundUrl || ""
            wallpaperSource: center.wallpaperSource
            wallpaperAvailable: center.wallpaperAvailable
            previewWallpaperUrl: center.previewWallpaperUrl
            onBackRequested: { center.navigate("appearance",false); center.focusNav() }
        }
    }
    Component {
        id: hooksPage
        DconsoleHooks {
            theme: center.theme; backend: center.backend
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: dcPage
        DconsoleSettings {
            showBack: false
            theme: center.theme; backend: center.backend; section: center.dcSection
            onBackRequested: center.focusNav()
            onTextEntryRequested: function(field,value,secret) { center.openKeyboard(field,value,secret) }
        }
    }
    Component {
        id: audioPage
        AudioPage {
            showBack: false
            theme: center.theme; systemData: center.systemData
            preferences: center.preferences
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: networkPage
        NetworkPage {
            showBack: false
            theme: center.theme
            simulator: center.systemData ? center.systemData.simulator : null
            onBackRequested: center.focusNav()
            onTextEntryRequested: function(field,value,secret) { center.openKeyboard(field,value,secret) }
        }
    }
    Component {
        id: powerPage
        PowerPolicyPage {
            showBack: false
            theme: center.theme
            preferences: center.preferences
            sleepLock: center.sleepLock
            simulator: center.systemData ? center.systemData.simulator : null
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: sessionToolsPage
        SessionToolsPage {
            theme: center.theme
            backend: center.backend
        }
    }
    Component {
        id: vaultPage
        VaultPage {
            showBack: false
            theme: center.theme; backend: center.backend
            onBackRequested: center.focusNav()
        }
    }
    ControllerKeyboard {
        id: textKeyboard
        anchors.fill: parent
        z: 20
        theme: center.theme
        onClosed: {
            const field=center.returnFocus
            center.returnFocus=null
            if (field) Qt.callLater(function() { if (field) field.forceActiveFocus() })
        }
    }
    Item {
        anchors.fill: parent
        visible: center.confirming
        z: 21
        Rectangle {
            anchors.fill: parent; color: Qt.alpha(center.theme.colors.scrim,0.65)
            MouseArea { anchors.fill: parent; onClicked: center.cancelConfirmation() }
        }
        Rectangle {
            id: confirmPanel
            anchors.centerIn: parent
            width: Math.min(470,parent.width-32); height: 180; radius: 24
            color: center.theme.colors.surface_container_high
            MouseArea { anchors.fill: parent }
            Text {
                x: 20; y: 16; width: parent.width-40
                text: "Hay cambios sin guardar"
                color: center.theme.colors.on_surface; font.pixelSize: 22; font.weight: Font.Bold
            }
            Text {
                x: 20; y: 52; width: parent.width-40
                text: "Puedes volver al formulario o descartar los cambios."
                color: center.theme.colors.on_surface_variant; font.pixelSize: 16; wrapMode: Text.WordWrap
            }
            Row {
                x: 20; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; spacing: 8
                ActionChip { id: cancelLeave; theme: center.theme; label: "Volver"; onTriggered: center.cancelConfirmation() }
                ActionChip { theme: center.theme; label: "Descartar"; onTriggered: center.discardAndLeave() }
            }
        }
    }
}
