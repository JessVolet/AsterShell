import QtQuick
import QtTest
import "../../quickshell/Services/Input" as Input

Item {
    id: fixture
    width: 640; height: 360
    property int step: 0
    property var shellState: ({
        librarySettingsOpen: false, libraryManagerOpen: false, gameOverlayOpen: false,
        lockPreviewOpen: false, editorOpen: false, frameEditorOpen: false,
        panel: "", editing: false,
        goHomePage: function(dx,dy) { fixture.step=dx }
    })
    property var library: ({
        assetEditorOpen: false, selected: null, folderIndex: 2,
        selectFolder: function(index) { fixture.step=index },
        stepTab: function(delta) { fixture.step=delta }
    })
    Input.GamepadRouter {
        id: router
        haptics: ({pulse: function(kind) {}})
        shell: fixture.shellState
        targets: ({libraryView: fixture.library})
    }
    TestCase {
        name: "ShoulderNavigation"
        when: windowShown
        function init() {
            fixture.step=0
            fixture.shellState.panel=""
            fixture.shellState.editing=false
            fixture.library.selected=null
        }
        function test_home() {
            router.press("BTN_TR")
            compare(fixture.step,1)
            router.press("BTN_TL")
            compare(fixture.step,-1)
        }
        function test_library() {
            fixture.shellState.panel="library"
            router.press("BTN_TR")
            compare(fixture.step,3)
            fixture.library.selected={id:1}
            router.press("BTN_TL")
            compare(fixture.step,-1)
        }
        function test_editor_owns_input() {
            fixture.shellState.editing=true
            router.press("BTN_TR")
            compare(fixture.step,0)
        }
    }
}
