pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import QtQuick.Shapes
import QtQuick.Effects
import "../menus/LibraryCanvas.js" as Art

// Draw one cached collage. The individual covers are handled by the generator.
Item {
    id: mosaic
    required property url source
    required property real cornerRadius
    required property real renderScale
    property bool hasArt: false
    property string activeUrl: ""
    property string requestedUrl: ""
    property int requestedSize: 0
    readonly property real raster: Math.max(1, Screen.devicePixelRatio*renderScale)

    readonly property bool software: GraphicsInfo.api === GraphicsInfo.Software
    onSourceChanged: artwork.requestPaint()
    onCornerRadiusChanged: artwork.requestPaint()
    // Keep the artwork in Qt's image pipeline so mipmaps filter strong
    // downscales. Only the mask is rendered as a separate layer.
    Shape {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: !mosaic.software
        ShapePath {
            fillColor: "white"
            strokeColor: "transparent"
            PathSvg {
                path: {
                    const w=mosaic.width, h=mosaic.height
                    const r=Math.min(mosaic.cornerRadius,w*0.20,h*0.50)
                    return "M "+w*0.66+" 0 L "+(w-r)+" 0 Q "+w+" 0 "+w+" "+r+
                        " L "+w+" "+(h-r)+" Q "+w+" "+h+" "+(w-r)+" "+h+
                        " L "+w*0.48+" "+h+" Z"
                }
            }
        }
    }
    Item {
        anchors.fill: parent
        visible: !mosaic.software
        layer.enabled: !mosaic.software
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask }
        Image {
            id: nativeArt
            x: mosaic.width*0.48
            width: mosaic.width-x
            height: mosaic.height
            source: mosaic.software ? "" : mosaic.source
            fillMode: Image.PreserveAspectCrop
            clip: true
            smooth: true
            mipmap: true
            asynchronous: true
            retainWhileLoading: true
            onStatusChanged: if (!mosaic.software) {
                if (status === Image.Ready) mosaic.hasArt=true
                else if (status === Image.Null || status === Image.Error) mosaic.hasArt=false
            }
        }
    }
    Canvas {
        id: artwork
        visible: mosaic.software
        width: Math.ceil(mosaic.width*mosaic.raster)
        height: Math.ceil(mosaic.height*mosaic.raster)
        scale: 1/mosaic.raster
        transformOrigin: Item.TopLeft
        smooth: true
        renderTarget: Canvas.Image
        onImageLoaded: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            if (!mosaic.software) return
            const c=getContext("2d"), w=mosaic.width, h=mosaic.height
            const next=mosaic.source.toString()
            if (!next) {
                if (mosaic.activeUrl) unloadImage(mosaic.activeUrl)
                mosaic.activeUrl=""; mosaic.hasArt=false
                mosaic.requestedUrl=""; mosaic.requestedSize=0
                c.reset(); c.clearRect(0,0,width,height)
                return
            }
            const target=Math.max(1,Math.ceil(Math.max(w*0.52,h)*mosaic.raster))
            if (next !== mosaic.requestedUrl || target !== mosaic.requestedSize) {
                if (isImageLoaded(next) || isImageLoading(next) || isImageError(next)) unloadImage(next)
                mosaic.requestedUrl=next; mosaic.requestedSize=target
                loadImage(next,Qt.size(target,target))
            }
            if (isImageLoaded(next) && mosaic.activeUrl !== next) {
                const old=mosaic.activeUrl
                mosaic.activeUrl=next
                if (old) unloadImage(old)
            }
            const url=mosaic.activeUrl
            if (!url || !isImageLoaded(url) || !w || !h) return
            c.reset(); c.clearRect(0,0,width,height)
            mosaic.hasArt=true
            c.scale(mosaic.raster,mosaic.raster)
            const radius=Math.min(mosaic.cornerRadius,w*0.20,h*0.50)
            c.save(); c.beginPath()
            c.moveTo(w*0.66,0)
            c.lineTo(w-radius,0); c.quadraticCurveTo(w,0,w,radius)
            c.lineTo(w,h-radius); c.quadraticCurveTo(w,h,w-radius,h)
            c.lineTo(w*0.48,h); c.closePath(); c.clip()
            const x=w*0.48, dst=Art.imageRect(1,1,w-x,h,false)
            c.drawImage(url,x+dst.x,dst.y,dst.w,dst.h)
            c.restore()
        }
    }
}
