pragma ComponentBehavior: Bound
import QtQuick

// Software-renderer fallback for Xray. Draw only the wallpaper, in the
// coordinate system of the full scene, clipped to the tile's rounded shape.
Canvas {
    id: slice
    required property var sourceLayer
    required property Item tile
    property real cornerRadius: 0
    readonly property rect sampleRect: tile && sourceLayer
        ? tile.mapToItem(sourceLayer, 0, 0, tile.width, tile.height)
        : Qt.rect(0, 0, 0, 0)
    readonly property url baseUrl: sourceLayer ? sourceLayer.baseDisplayUrl : ""
    readonly property url focusUrl: sourceLayer ? sourceLayer.focusDisplayUrl : ""
    readonly property real focusAmount: sourceLayer ? sourceLayer.focusAmount : 0
    readonly property real imageOpacity: sourceLayer ? sourceLayer.imageOpacity : 1
    readonly property color baseColor: sourceLayer ? sourceLayer.baseColor : "transparent"
    readonly property bool containFocus: sourceLayer ? sourceLayer.containFocus : false
    readonly property real sceneWidth: sourceLayer ? sourceLayer.width : 0
    readonly property real sceneHeight: sourceLayer ? sourceLayer.height : 0

    // Image supplies the decoded dimensions; Canvas uses the same URLs.
    Image {
        id: baseInfo
        source: slice.baseUrl
        visible: false
        asynchronous: true
        onStatusChanged: slice.requestPaint()
    }
    Image {
        id: focusInfo
        source: slice.focusUrl
        visible: false
        asynchronous: true
        onStatusChanged: slice.requestPaint()
    }
    function reloadImages() {
        if (baseUrl.toString()) loadImage(baseUrl)
        if (focusUrl.toString()) loadImage(focusUrl)
        requestPaint()
    }
    onBaseUrlChanged: reloadImages()
    onFocusUrlChanged: reloadImages()
    onSampleRectChanged: requestPaint()
    onFocusAmountChanged: requestPaint()
    onImageOpacityChanged: requestPaint()
    onBaseColorChanged: requestPaint()
    onContainFocusChanged: requestPaint()
    onSceneWidthChanged: requestPaint()
    onSceneHeightChanged: requestPaint()
    onCornerRadiusChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Component.onCompleted: reloadImages()
    onImageLoaded: requestPaint()

    function drawArt(ctx, url, info, contain, alpha) {
        if (!url.toString() || !isImageLoaded(url) || info.status !== Image.Ready ||
                !info.implicitWidth || !info.implicitHeight || alpha <= 0) return
        const sx = sceneWidth / info.implicitWidth
        const sy = sceneHeight / info.implicitHeight
        const scale = contain ? Math.min(sx, sy) : Math.max(sx, sy)
        const w = info.implicitWidth * scale
        const h = info.implicitHeight * scale
        ctx.globalAlpha = alpha
        ctx.drawImage(url, (sceneWidth-w)/2-sampleRect.x,
                      (sceneHeight-h)/2-sampleRect.y, w, h)
        ctx.globalAlpha = 1
    }
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        if (width <= 0 || height <= 0 || sceneWidth <= 0 || sceneHeight <= 0) return
        const r = Math.max(0, Math.min(cornerRadius, width/2, height/2))
        ctx.beginPath()
        ctx.moveTo(r, 0)
        ctx.lineTo(width-r, 0)
        ctx.quadraticCurveTo(width, 0, width, r)
        ctx.lineTo(width, height-r)
        ctx.quadraticCurveTo(width, height, width-r, height)
        ctx.lineTo(r, height)
        ctx.quadraticCurveTo(0, height, 0, height-r)
        ctx.lineTo(0, r)
        ctx.quadraticCurveTo(0, 0, r, 0)
        ctx.closePath()
        ctx.clip()
        ctx.fillStyle = baseColor
        ctx.fillRect(0, 0, width, height)
        drawArt(ctx, baseUrl, baseInfo, false, imageOpacity)
        drawArt(ctx, focusUrl, focusInfo, containFocus, imageOpacity * focusAmount)
    }
}
