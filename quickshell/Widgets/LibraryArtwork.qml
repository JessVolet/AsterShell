pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import Quickshell.Io

// Render the artwork and its alpha edge once at the display's physical size.
Item {
    id: mosaic
    required property url source
    required property real cornerRadius
    required property real renderScale
    readonly property real raster: Math.max(1, Screen.devicePixelRatio*renderScale)
    readonly property bool hasArt: art.status === Image.Ready
    readonly property int pixelWidth: Math.ceil(width*0.52*raster)
    readonly property int pixelHeight: Math.ceil(height*raster)
    readonly property real pixelRadius: Math.round(Math.min(cornerRadius,width*0.20,height*0.50)*raster*100)/100
    readonly property string requestKey: JSON.stringify([source.toString(),pixelWidth,pixelHeight,pixelRadius])
    property string runningKey: ""
    property url renderedUrl

    function requestRender() {
        if (!source.toString()) { renderedUrl=""; return }
        if (worker.running || pixelWidth < 1 || pixelHeight < 1) return
        runningKey=requestKey
        const script=decodeURIComponent(Qt.resolvedUrl("../Services/render_library_artwork.py").toString().replace(/^file:\/\//,""))
        worker.command=["python3",script,source.toString(),String(pixelWidth),String(pixelHeight),String(pixelRadius)]
        worker.running=true
    }
    onRequestKeyChanged: debounce.restart()
    Component.onCompleted: debounce.restart()
    Timer { id: debounce; interval: 200; onTriggered: mosaic.requestRender() }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                if (mosaic.runningKey !== mosaic.requestKey) return
                try {
                    const result=JSON.parse(text)
                    if (result.url) mosaic.renderedUrl=result.url
                } catch (error) { console.warn("Aster: arte de biblioteca:",error) }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) console.warn("Aster: arte de biblioteca:",text.trim())
        }
        onRunningChanged: if (!running && mosaic.runningKey !== mosaic.requestKey) debounce.restart()
    }
    Image {
        id: art
        x: mosaic.width*0.48
        width: mosaic.width-x
        height: mosaic.height
        source: mosaic.source.toString() ? mosaic.renderedUrl : ""
        fillMode: Image.PreserveAspectCrop
        smooth: true
        mipmap: true
        asynchronous: true
        retainWhileLoading: true
    }
}
