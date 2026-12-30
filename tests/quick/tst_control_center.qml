import QtQuick
import QtTest
import "../../quickshell/Modules/ControlCenter" as Control
import "../../quickshell/Modules/ControlCenter/ControlCenterState.js" as State

Item {
    id: fixture
    width: 1200; height: 720
    QtObject {
        id: theme
        property bool reduceMotion: true
        property var colors: ({
            surface:"#171217", surface_container:"#251c23", surface_container_high:"#30252d",
            surface_container_highest:"#40333d", primary:"#ffb0cf", on_primary:"#45102b",
            primary_container:"#712445", on_primary_container:"#ffe0eb", on_surface:"#ffedf4",
            on_surface_variant:"#d8c1cb", secondary_container:"#49333e",
            on_secondary_container:"#ffdaea", outline_variant:"#59434e"
        })
    }
    QtObject {
        id: controller
        property bool runningPanel: false
        property var tileOrder: ["wifi","bt","tdp","audio"]
        property var tilesModel: tileOrder.map(function(id) { return {id:id,title:id,subtitle:id,icon:"audio",active:false} })
        property var quickActionsModel: []
        property int batteryPercent: 61
        property int batteryHealth: 90
        property string profileLabel: "Equilibrado"
        property var services: ({batteryState:"En uso"})
        property real brightness: 0.5
        property real volume: 0.5
        property bool brightnessAvailable: true
        property bool audioAvailable: true
        property bool muted: false
        property string lastAction: ""
        function setBrightness(v) { brightness=v }
        function setVolume(v) { volume=v }
        function toggleAutoBrightness() { lastAction="auto" }
        function toggleMute() { muted=!muted }
        function toggleTile(id) { lastAction=id }
        function selectDetailItem(id,item) { lastAction=id+":"+item }
        function getDetailModel(id) { return [{id:"one",label:"Uno"}] }
        function scan() {}
        function reorderTile(from,to) { tileOrder=State.moveOrder(tileOrder,from,to) }
        function powerAction(id) { lastAction=id }
    }
    Control.ControlCenterPanel {
        id: center
        anchors.fill: parent
        theme: theme
        controller: controller
        open: false
    }
    TestCase {
        name: "ControlCenter"
        when: windowShown
        function init() {
            center.open=false
            center.inputMode="gamepad"
            controller.tileOrder=["wifi","bt","tdp","audio"]
            controller.brightness=0.5
            controller.volume=0.5
            controller.lastAction=""
            center.open=true
            wait(30)
        }
        function cleanup() { center.open=false }
        function test_initial_and_touch() {
            compare(center.focusKey,"tile-wifi")
            verify(center.showFocus)
            center.inputMode="touch"
            verify(!center.showFocus)
            compare(center.focusKey,"tile-wifi")
        }
        function test_dock_header_controls_do_not_overlap() {
            const oldWidth=fixture.width
            fixture.width=720
            wait(20)
            const tab=center.findKey("tab-audio")
            const battery=center.findKey("action-battery")
            const edit=center.findKey("action-edit")
            verify(!!tab && !!battery && !!edit)
            const tabEnd=tab.mapToItem(center,tab.width,0)
            const batteryStart=battery.mapToItem(center,0,0)
            const batteryEnd=battery.mapToItem(center,battery.width,0)
            const editStart=edit.mapToItem(center,0,0)
            verify(tabEnd.y < batteryStart.y || tabEnd.x <= batteryStart.x)
            verify(batteryEnd.x <= editStart.x)
            fixture.width=oldWidth
        }
        function test_split_tile_details() {
            const detail=center.findKey("details-wifi")
            verify(!!detail)
            const p=detail.mapToItem(center,detail.width/2,detail.height/2)
            mouseClick(center,p.x,p.y)
            compare(center.activeDetailId,"wifi")
            compare(center.viewMode,"detail")
            center.back()
            compare(center.focusKey,"tile-wifi")
            center.activate("details-bt",false)
            compare(center.activeDetailId,"bt")
        }
        function test_slider() {
            center.focusKey="brightness"
            center.gamepadPress("BTN_DPAD_UP",false)
            compare(controller.brightness,0.55)
            compare(center.focusKey,"brightness")
            center.gamepadPress("BTN_DPAD_DOWN",true)
            compare(controller.brightness,0.45)
            center.gamepadPress("BTN_DPAD_RIGHT")
            verify(center.focusKey !== "brightness")
            center.focusKey="volume"
            center.gamepadPress("BTN_DPAD_DOWN")
            compare(controller.volume,0.45)
        }
        function test_detail_and_shoulders() {
            center.gamepadPress("BTN_WEST")
            compare(center.viewMode,"detail")
            compare(center.activeDetailId,"wifi")
            center.gamepadPress("BTN_EAST")
            compare(center.viewMode,"overview")
            compare(center.focusKey,"tile-wifi")
            center.gamepadPress("BTN_TR")
            compare(center.activeDetailId,"tdp")
            center.gamepadPress("BTN_TR")
            compare(center.activeDetailId,"wifi")
            center.gamepadPress("BTN_TL")
            compare(center.activeDetailId,"tdp")
            center.gamepadPress("BTN_TL")
            compare(center.viewMode,"overview")
        }
        function test_edit_reorder() {
            center.gamepadPress("BTN_NORTH")
            compare(center.viewMode,"edit")
            center.gamepadPress("BTN_SOUTH")
            compare(center.grabbedId,"wifi")
            center.gamepadPress("BTN_DPAD_RIGHT")
            compare(controller.tileOrder[1],"wifi")
            center.gamepadPress("BTN_SOUTH")
            compare(center.grabbedId,"")
            center.gamepadPress("BTN_EAST")
            compare(center.viewMode,"overview")
        }
        function test_normalization() {
            compare(State.normalizeOrder(["audio","audio","invalid"]).join(","),"audio,wifi,bt,tdp")
            compare(State.nextTab("overview",-1),"audio")
        }
        function test_keyboard_and_back() {
            verify(center.handleKey(Qt.Key_X))
            compare(center.activeDetailId,"wifi")
            verify(center.handleKey(Qt.Key_Escape))
            compare(center.viewMode,"overview")
            verify(center.handleKey(Qt.Key_Y))
            compare(center.viewMode,"edit")
            verify(center.handleKey(Qt.Key_Return))
            compare(center.grabbedId,"wifi")
            verify(center.handleKey(Qt.Key_Escape))
            compare(center.grabbedId,"")
            compare(center.viewMode,"edit")
        }
        function test_touch_reorder_commits_on_release() {
            center.action("edit")
            const first=center.findKey("tile-wifi")
            const second=center.findKey("tile-bt")
            verify(!!first && !!second)
            const a=first.mapToItem(center,first.width/2,first.height/2)
            const b=second.mapToItem(center,second.width/2,second.height/2)
            mousePress(center,a.x,a.y)
            mouseMove(center,b.x,b.y,30)
            compare(controller.tileOrder[0],"wifi")
            mouseRelease(center,b.x,b.y)
            compare(controller.tileOrder[1],"wifi")
        }
    }
}
