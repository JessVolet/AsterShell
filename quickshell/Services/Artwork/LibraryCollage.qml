pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io

// One background job per library change or rotation interval. The renderer
// only receives the resulting local PNG.
Item {
    id: collage
    visible: false
    property var covers: []
    readonly property string coverList: JSON.stringify(covers || [])
    property string requestedList: ""
    property url imageUrl

    function refresh() {
        if (worker.running) return
        requestedList=coverList
        const paths=JSON.parse(requestedList)
        if (!paths.length) { imageUrl=""; return }
        const script=decodeURIComponent(Qt.resolvedUrl("../generate_library_collage.py").toString().replace(/^file:\/\//,""))
        worker.command=["python3",script].concat(paths)
        worker.running=true
    }
    // Recheck file timestamps even when the catalog returns the same URLs.
    onCoversChanged: debounce.restart()
    Component.onCompleted: debounce.restart()
    Timer { id: debounce; interval: 500; onTriggered: collage.refresh() }
    Timer {
        interval: 15*60*1000
        repeat: true
        running: true
        onTriggered: collage.refresh()
    }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                if (collage.requestedList !== collage.coverList) return
                try {
                    const result=JSON.parse(text)
                    collage.imageUrl=result.url || ""
                } catch (error) { console.warn("Aster: collage de biblioteca:",error) }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) console.warn("Aster: collage de biblioteca:",text.trim())
        }
        onRunningChanged: if (!running && collage.requestedList !== collage.coverList) debounce.restart()
    }
}
