import QtQuick
import QtTest
import "../../quickshell/Services/Input" as Input

Item {
    id: fixture
    width: 640
    height: 360
    property string event: ""

    QtObject {
        id: shell
        property bool librarySettingsOpen: false
        property bool libraryManagerOpen: false
        property bool gameOverlayOpen: false
        property bool lockPreviewOpen: false
        property bool frameEditorOpen: false
        property bool editorOpen: false
        property bool padResizing: false
        property bool editing: false
        property bool shelfFocused: false
        property bool padMoving: false
        property string panel: ""
        property string statusPage: "calendar"
        property string selectedId: "tile"
        function direction(x, y) { fixture.event = "direction:" + x + "," + y }
        function activate(id) { fixture.event = "activate:" + id }
        function openStatus() { fixture.event = "status" }
        function setEditing(v) { editing = v }
        function setGameOverlay(v) { fixture.event = "overlay:" + v }
        function openLibraryManager(v) { fixture.event = "manager:" + v }
        function finishResize(v) { fixture.event = "resize:" + v }
        function startResize(id) { fixture.event = "startResize:" + id }
        function forceActiveFocus() { fixture.event += ":focus" }
    }
    QtObject {
        id: library
        property bool assetEditorOpen: false
        property bool selected: false
        function gamepadMove(x,y) { fixture.event = "libraryMove:" + x + "," + y }
        function gamepadAccept() { fixture.event = "libraryAccept" }
        function favorite() { fixture.event = "favorite" }
        function editAssets() { fixture.event = "assets" }
        function assetGamepadPress(code) { fixture.event = "asset:" + code }
        function back() { selected = false; fixture.event = "back" }
        function forceActiveFocus() { fixture.event += ":focus" }
    }
    QtObject {
        id: handler
        property var gamepadScope: null
        property string tab: ""
        function gamepadPress(code) { fixture.event = "press:" + code }
        function navigate(code) { fixture.event = "navigate:" + code }
    }
    Item {
        id: scope
        width: 200; height: 120
        Item {
            id: slider
            width: 100; height: 40
            property bool gamepadFocusable: true
            function gamepadAdjust(delta) { fixture.event = "adjust:" + delta }
            function gamepadActivate() { fixture.event = "slider" }
        }
        Item {
            x: 110
            y: 65
            width: 80; height: 40
            property bool gamepadFocusable: true
            function gamepadActivate() { fixture.event = "button" }
        }
    }
    QtObject {
        id: controlCenter
        function gamepadPress(code,repeat) { fixture.event="control:"+code }
    }
    Input.GamepadRouter {
        id: router
        haptics: ({pulse: function(kind) {}})
        shell: shell
        targets: ({
            librarySettings: handler, libraryManager: handler, libraryView: library,
            overlayPreview: handler, lockPreview: handler, systemCenter: handler,
            notesPanel: handler, homeShelf: scope, gridEditor: handler,
            frameEditor: handler, quickShade: controlCenter, legacyShade: scope, mediaPopup: scope, historyView: scope
        })
    }
    TestCase {
        name: "GamepadRouter"
        when: windowShown
        function init() {
            shell.librarySettingsOpen = false
            shell.libraryManagerOpen = false
            shell.gameOverlayOpen = false
            shell.lockPreviewOpen = false
            shell.frameEditorOpen = false
            shell.editorOpen = false
            shell.padResizing = false
            shell.editing = false
            shell.shelfFocused = false
            shell.padMoving = false
            shell.panel = ""
            shell.statusPage = "calendar"
            library.assetEditorOpen = false
            library.selected = false
            handler.gamepadScope = null
            fixture.event = ""
        }
        function test_home_commands() {
            router.press("BTN_DPAD_DOWN")
            compare(fixture.event, "direction:0,1")
            router.press("BTN_SOUTH")
            compare(fixture.event, "activate:tile")
            router.press("BTN_NORTH")
            compare(fixture.event, "status")
            router.press("BTN_WEST")
            verify(shell.editing)
        }
        function test_modal_priority() {
            shell.panel = "library"
            shell.gameOverlayOpen = true
            shell.libraryManagerOpen = true
            shell.librarySettingsOpen = true
            router.press("BTN_SOUTH")
            compare(fixture.event, "press:BTN_SOUTH")
            shell.librarySettingsOpen = false
            shell.libraryManagerOpen = false
            library.assetEditorOpen = true
            router.press("BTN_NORTH")
            compare(fixture.event, "asset:BTN_NORTH")
            library.assetEditorOpen = false
            router.press("BTN_EAST")
            compare(fixture.event, "navigate:BTN_EAST")
        }
        function test_library_detail_returns_to_list() {
            shell.panel = "library"
            library.selected = true
            router.press("BTN_NORTH")
            compare(fixture.event, "assets")
            router.press("BTN_WEST")
            compare(fixture.event, "favorite")
            router.press("BTN_EAST")
            compare(fixture.event, "back:focus")
            verify(!library.selected)
            router.press("BTN_DPAD_RIGHT")
            compare(fixture.event, "libraryMove:1,0")
            router.press("BTN_NORTH")
            compare(fixture.event, "manager:add")
        }
        function test_system_and_lock_routes() {
            shell.panel = "system"
            router.press("BTN_DPAD_DOWN")
            compare(fixture.event, "press:BTN_DPAD_DOWN")
            shell.lockPreviewOpen = true
            router.press("BTN_EAST")
            compare(fixture.event, "press:BTN_EAST")
        }
        function test_resize_cancel_and_confirm() {
            shell.editing = true
            router.press("BTN_NORTH")
            verify(shell.padResizing)
            compare(fixture.event, "startResize:tile")
            router.press("BTN_EAST")
            verify(!shell.padResizing)
            compare(fixture.event, "resize:true:focus")
            router.press("BTN_NORTH")
            router.press("BTN_SOUTH")
            compare(fixture.event, "resize:false")
        }
        function test_status_adjust_and_focus() {
            shell.panel = "status"
            slider.forceActiveFocus()
            router.press("BTN_DPAD_RIGHT")
            compare(fixture.event, "adjust:1")
            router.press("BTN_DPAD_DOWN")
            router.press("BTN_SOUTH")
            compare(fixture.event, "button")
        }
        function test_control_center_owns_modal_input() {
            shell.panel="status"
            shell.statusPage="overview"
            router.press("BTN_EAST")
            compare(fixture.event,"control:BTN_EAST")
            router.press("BTN_TR")
            compare(fixture.event,"control:BTN_TR")
            router.press("BTN_WEST")
            compare(fixture.event,"control:BTN_WEST")
        }
    }
}
