pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import "../menus/LibraryCanvas.js" as Art

// Draw one cached collage. The individual covers are handled by the generator.
Item {
    id: mosaic
    required property url source
    required property real cornerRadius
    required property real renderScale
    property bool hasArt: false
    property string activeUrl: ""
    readonly property real raster: Math.max(1, Screen.devicePixelRatio*renderScale)

    onSourceChanged: artwork.requestPaint()
    onCornerRadiusChanged: artwork.requestPaint()
    Canvas {
        id: artwork
        width: Math.ceil(mosaic.width*mosaic.raster)
        height: Math.ceil(mosaic.height*mosaic.raster)
        scale: 1/mosaic.raster
        transformOrigin: Item.TopLeft
        renderTarget: Canvas.Image
        onImageLoaded: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const c=getContext("2d"), w=mosaic.width, h=mosaic.height
            const next=mosaic.source.toString()
            if (!next) {
                if (mosaic.activeUrl) unloadImage(mosaic.activeUrl)
                mosaic.activeUrl=""; mosaic.hasArt=false
                c.reset(); c.clearRect(0,0,width,height)
                return
            }
            if (!isImageLoaded(next) && !isImageLoading(next) && !isImageError(next)) loadImage(next)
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
