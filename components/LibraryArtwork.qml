pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import "../menus/LibraryCanvas.js" as Art

// One clip for the slanted mosaic and the rounded outer card.
Item {
    id: mosaic
    required property var covers
    required property real cornerRadius
    required property real renderScale
    property bool hasArt: false
    readonly property real raster: Math.max(1, Screen.devicePixelRatio*renderScale)
    property bool allowPartial: false
    onCoversChanged: {
        allowPartial=false
        settleTimeout.restart()
        artwork.requestPaint()
    }
    onCornerRadiusChanged: artwork.requestPaint()
    // A slow or unavailable cover must not block the entire collage.
    Timer {
        id: settleTimeout
        interval: 2000
        onTriggered: { mosaic.allowPartial=true; artwork.requestPaint() }
    }

    Repeater {
        id: probes
        model: mosaic.covers
        delegate: Image {
            required property string modelData
            source: modelData
            visible: false
            asynchronous: true
            onStatusChanged: artwork.requestPaint()
        }
    }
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
            const c=getContext("2d")
            const w=mosaic.width, h=mosaic.height
            if (!w || !h) return
            const ready=[]
            let pending=false
            for (let i=0;i<probes.count;i++) {
                const probe=probes.itemAt(i) as Image
                if (!probe || probe.status===Image.Null || probe.status===Image.Loading) {
                    pending=true
                    continue
                }
                if (probe.status!==Image.Ready) continue
                const url=String(probe.source)
                if (!isImageLoaded(url) && !isImageLoading(url) && !isImageError(url)) loadImage(url)
                if (isImageLoaded(url)) ready.push({url:url,w:probe.implicitWidth,h:probe.implicitHeight})
                else if (!isImageError(url)) pending=true
            }
            // Keep the last complete texture while the next set loads.
            // Repainting for every image reorders the mosaic as it loads.
            if (pending && !mosaic.allowPartial) return
            c.reset()
            c.clearRect(0,0,width,height)
            mosaic.hasArt=ready.length>0
            if (!mosaic.hasArt) return

            c.scale(mosaic.raster,mosaic.raster)
            const angle=-13*Math.PI/180
            const cosine=Math.cos(angle), sine=Math.sin(angle), artWidth=w*0.52
            const tileHeight=Math.max(34,h/3.7), tileWidth=tileHeight*0.71
            const cols=Math.ceil((artWidth*cosine-h*sine)/tileWidth)+1
            const rows=Math.ceil((-artWidth*sine+h*cosine)/tileHeight)+1
            const middleX=w-artWidth/2, middleY=h/2
            const centerX=cols*tileWidth/2, centerY=rows*tileHeight/2
            function point(x,y) {
                const dx=x-middleX, dy=y-middleY
                return {x:centerX+dx*cosine+dy*sine,y:centerY-dx*sine+dy*cosine}
            }
            function line(x,y) {
                const p=point(x,y)
                c.lineTo(p.x,p.y)
            }
            function corner(cx,cy,x,y) {
                const control=point(cx,cy), end=point(x,y)
                c.quadraticCurveTo(control.x,control.y,end.x,end.y)
            }
            c.save()
            c.translate(middleX,middleY)
            c.rotate(angle)
            c.translate(-centerX,-centerY)
            // Define the clip in the same coordinate system as the tile draws.
            const radius=Math.min(mosaic.cornerRadius,w*0.20,h*0.50)
            const first=point(w*0.66,0)
            c.beginPath()
            c.moveTo(first.x,first.y)
            line(w-radius,0)
            corner(w,0,w,radius)
            line(w,h-radius)
            corner(w,h,w-radius,h)
            line(w*0.48,h)
            c.closePath()
            c.clip()
            for (let row=0;row<rows;row++) {
                for (let col=0;col<cols;col++) {
                    const cover=ready[(row*cols+col)%ready.length]
                    const dw=tileWidth+0.8, dh=tileHeight+0.8
                    const dst=Art.imageRect(cover.w,cover.h,dw,dh,false)
                    if (!dst) continue
                    const scale=(dst.w/cover.w)*1.001
                    const sw=dw/scale, sh=dh/scale
                    c.drawImage(cover.url,(cover.w-sw)/2,(cover.h-sh)/2,sw,sh,
                        col*tileWidth,row*tileHeight,dw,dh)
                }
            }
            c.restore()
        }
    }
}
