import QtQuick
import QtTest
import "../../quickshell/Common" as Common

Item {
    id: fixture
    width: 640; height: 360
    property string event: ""
    QtObject {
        id: shell
        property string panel: "system"
        property string selectedId: "tile"
        property bool editing: false
        property bool lockPreviewOpen: false
        property bool frameEditorOpen: false
        property bool editorOpen: false
        property bool librarySettingsOpen: false
        property bool libraryManagerOpen: false
        property bool gameOverlayOpen: false
        property bool padResizing: false
        function setGameOverlay(value) { gameOverlayOpen = value; fixture.event = "overlay:" + value }
        function forceActiveFocus() { fixture.event += ":focus" }
    }
    QtObject {
        id: system
        function handleKey(key) { fixture.event = "system:" + key; return true }
    }
    QtObject {
        id: library
        property bool assetEditorOpen: false
    }
    QtObject {
        id: fakeWindow
        property bool fullscreen: false
    }
    Common.ShellKeyboardRouter {
        id: router
        shell: shell
        window: fakeWindow
        targets: ({systemCenter: system, libraryView: library, homeShelf: null})
    }
    TestCase {
        name: "KeyboardRouter"
        when: windowShown
        function init() {
            shell.panel = "system"
            shell.gameOverlayOpen = false
            shell.lockPreviewOpen = false
            shell.frameEditorOpen = false
            shell.editorOpen = false
            shell.librarySettingsOpen = false
            shell.libraryManagerOpen = false
            library.assetEditorOpen = false
            fixture.event = ""
        }
        function test_overlay_owns_input_over_system() {
            verify(router.handleKey(Qt.Key_F9))
            compare(fixture.event, "overlay:true")
            verify(!router.handleKey(Qt.Key_Down))
            compare(fixture.event, "overlay:true")
            verify(router.handleKey(Qt.Key_Escape))
            compare(fixture.event, "overlay:false")
            verify(router.handleKey(Qt.Key_Down))
            compare(fixture.event, "system:" + Qt.Key_Down)
        }
        function test_overlay_toggle_from_library() {
            shell.panel = "library"
            verify(router.handleKey(Qt.Key_F9))
            verify(shell.gameOverlayOpen)
            verify(router.handleKey(Qt.Key_F9))
            verify(!shell.gameOverlayOpen)
            compare(shell.panel, "library")
        }
        function test_modal_and_lock_keep_input() {
            shell.librarySettingsOpen = true
            verify(!router.handleKey(Qt.Key_F9))
            verify(!shell.gameOverlayOpen)
            shell.librarySettingsOpen = false
            shell.lockPreviewOpen = true
            verify(!router.handleKey(Qt.Key_F9))
            verify(!shell.gameOverlayOpen)
        }
    }
}
