pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../../Services/GamepadFocus.js" as Pad
import "../../Services/NavigationMotion.js" as Motion

Item {
    id: center
    required property var theme
    required property var backend
    required property var systemData
    required property var sleepLock
    required property var updates
    property var shellBackend: null
    required property var preferences
    required property var framePreferences
    property bool fullscreen: false
    property int effectiveScale: 100
    property string route: "general"
    property string zone: "nav"
    readonly property bool dc: route.startsWith("dc:")
    readonly property string dcSection: dc ? route.slice(3) : ""
    readonly property var activePage: pageLoader.item
    readonly property var destinations: [
        {id:"general",label:"General"}, {id:"appearance",label:"Apariencia"},
        {id:"display",label:"Pantalla"}, {id:"controls",label:"Controles"},
        {id:"audio",label:"Audio"}, {id:"network",label:"Red"},
        {id:"power",label:"Energía"}, {id:"library",label:"Biblioteca"},
        {id:"vault",label:"Capturas"}, {id:"vshell",label:"V-Shell"},
        {id:"dc:ambient",label:"Dconsole"}
    ]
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
    property var returnFocus: null
    property string pendingRoute: ""
    readonly property bool confirming: pendingRoute !== ""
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
        const index=destinations.findIndex(d => d.id===route || (dc && d.id.startsWith("dc:")))
        const item=navRepeater.itemAt(Math.max(0,index))
        if (item) Pad.focus(item)
    }
    function focusContent() {
        zone="content"
        Pad.focus(Pad.targets(contentPane)[0])
    }
    function navigate(section, fromNav, discard) {
        if (!discard && route!==section && dc && activePage && activePage.hasUnsaved) {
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
    function requestExternal(destination) {
        if (dc && activePage && activePage.hasUnsaved) {
            pendingRoute="external:"+destination
            Qt.callLater(function() { Pad.focus(cancelLeave) })
        } else externalRequested(destination)
    }
    function requestClose() {
        if (dc && activePage && activePage.hasUnsaved) {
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
            if (dx<0) { focusNav(); return }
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
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(center.theme.colors.surface,0.96)
        radius: 28
        MouseArea { anchors.fill: parent }
    }
    FocusScope {
        id: navPane
        onActiveFocusChanged: if (activeFocus) center.zone="nav"
        x: 12; y: 12; width: Math.min(230,Math.max(150,center.width*0.23)); height: parent.height-24
        Text {
            x: 12; y: 8; text: "Sistema"
            color: center.theme.colors.on_surface; font.pixelSize: 27; font.weight: Font.Bold
        }
        Flickable {
            id: navScroll
            x: 4; y: 56; width: parent.width-8; height: parent.height-116
            contentWidth: width; contentHeight: navList.implicitHeight+8
            clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: navList
                width: navScroll.width; spacing: 5
                Repeater {
                    id: navRepeater
                    model: center.destinations
                    delegate: ActionChip {
                        required property var modelData
                        width: navList.width; height: 44
                        theme: center.theme; label: modelData.label
                        checked: center.route===modelData.id || (center.dc && modelData.id.startsWith("dc:"))
                        onTriggered: { center.zone="nav"; center.navigate(modelData.id,true) }
                        onActiveFocusChanged: if (activeFocus) center.zone="nav"
                    }
                }
            }
        }
        ActionChip {
            x: 4; anchors.bottom: parent.bottom
            theme: center.theme; label: "Volver"
            onTriggered: center.requestClose()
        }
    }
    Rectangle {
        x: navPane.x+navPane.width+8; y: 20; width: 1; height: parent.height-40
        color: center.theme.colors.outline_variant
    }
    FocusScope {
        id: contentPane
        onActiveFocusChanged: if (activeFocus) center.zone="content"
        x: navPane.x+navPane.width+26; y: 16
        width: Math.max(1,parent.width-x-20); height: parent.height-32
        Flow {
            id: dcNav
            width: parent.width; spacing: 6; visible: center.dc
            Repeater {
                model: center.sections
                delegate: ActionChip {
                    required property var modelData
                    theme: center.theme; label: modelData.label
                    checked: center.dcSection===modelData.id
                    onTriggered: center.navigate("dc:"+modelData.id,false)
                }
            }
        }
        Item {
            id: pageSlot
            y: center.dc ? dcNav.implicitHeight+10 : 0
            width: parent.width; height: Math.max(1,parent.height-y)
            clip: true
            Loader {
                id: pageLoader
                anchors.fill: parent
                transform: Translate { id: slide; x: 0 }
                sourceComponent: center.dc ? (center.dcSection === "hooks" ? hooksPage : dcPage) :
                    center.route==="audio" ? audioPage : center.route==="network" ? networkPage :
                    center.route==="power" ? powerPage : center.route==="vault" ? vaultPage :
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
            Flickable {
                id: generalScroll
                anchors.fill: parent
                contentWidth: width; contentHeight: generalBody.implicitHeight+20
                clip: true; boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: generalBody
                    width: generalScroll.width; spacing: 10
                    Text {
                        width: parent.width; text: "Centro del sistema"
                        color: center.theme.colors.on_surface; font.pixelSize: 32; font.weight: Font.Bold
                    }
                    Text {
                        width: parent.width; wrapMode: Text.WordWrap
                        text: "Configura la shell y abre las herramientas del sistema."
                        color: center.theme.colors.on_surface_variant; font.pixelSize: 16
                    }
                    Repeater {
                        model: center.destinations.slice(1)
                        delegate: SettingAction {
                            required property var modelData
                            theme: center.theme; label: modelData.label
                            onTriggered: center.navigate(modelData.id,false)
                        }
                    }
                    SettingAction {
                        theme: center.theme
                        label: "Servidor de notificaciones"
                        description: "Reinicia V-Shell para aplicar. Desactiva antes cualquier otro servidor de avisos."
                        checked: center.preferences.notificationServerEnabled
                        trailing: checked ? "Sí" : "No"
                        onTriggered: center.preferences.notificationServerEnabled = !center.preferences.notificationServerEnabled
                    }
                }
            }
        }
    }
    Component {
        id: vShellPage
        VShellPage {
            theme: center.theme; preferences: center.preferences
            updates: center.updates; shellBackend: center.shellBackend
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
        id: hooksPage
        DconsoleHooks {
            theme: center.theme; backend: center.backend
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: dcPage
        DconsoleSettings {
            theme: center.theme; backend: center.backend; section: center.dcSection
            onBackRequested: center.focusNav()
            onTextEntryRequested: function(field,value,secret) { center.openKeyboard(field,value,secret) }
        }
    }
    Component {
        id: audioPage
        AudioPage {
            theme: center.theme; systemData: center.systemData
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: networkPage
        NetworkPage {
            theme: center.theme
            simulator: center.systemData ? center.systemData.simulator : null
            onBackRequested: center.focusNav()
            onTextEntryRequested: function(field,value,secret) { center.openKeyboard(field,value,secret) }
        }
    }
    Component {
        id: powerPage
        BatteryPage {
            theme: center.theme
            simulator: center.systemData ? center.systemData.simulator : null
            onBackRequested: center.focusNav()
        }
    }
    Component {
        id: vaultPage
        VaultPage {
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
