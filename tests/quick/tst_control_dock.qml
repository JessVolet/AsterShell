import QtQuick
import QtTest
import "../../quickshell/Modules/ControlCenter/ControlCenterDockGeometry.js" as Dock
import "../../quickshell/Motion/FrameGeometry.js" as Frame

Item {
    width: 1200; height: 720
    TestCase {
        name: "ControlDock"
        function test_bounds_data() {
            return [{tag:"handheld",w:728,h:582},{tag:"desktop",w:1920,h:1080},
                {tag:"laptop",w:1200,h:720}]
        }
        function test_bounds(data) {
            const header=Frame.statusHeaderBounds(data.w,{notchRadius:28,tabWidth:520})
            const b=Dock.bounds(data.w,data.h,header)
            compare(b.x+b.width,header.right)
            verify(b.x < header.left)
            verify(b.y+b.height < data.h)
            verify(b.width > 0 && b.height > 0)
            for (const p of [0,0.01,0.35,0.75,1]) {
                const path=Dock.path(b,p)
                verify(path.indexOf("NaN") < 0)
                verify(path.endsWith(" Z"))
            }
        }
    }
}
