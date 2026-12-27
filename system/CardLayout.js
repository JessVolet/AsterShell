// Geometry is expressed in scene units, before the viewport transform.
function layout(width,height,hero,meter,value) {
    const w=Math.max(0,width), h=Math.max(0,height)
    const pad=Math.min(24,Math.max(6,Math.min(w,h)*0.09))
    const innerW=Math.max(0,w-2*pad)
    const tiny=w<70 || h<58
    const icon=Math.min(38,Math.max(16,h*0.23),innerW)
    const showIcon=!tiny && h>=130 && innerW>=70
    const inline=!tiny && !showIcon && innerW>=110
    const titleY=showIcon ? pad+icon+Math.min(12,h*0.045) : pad
    const bottom=pad+(meter && h>=100 ? 9 : 0)
    const available=Math.max(0,h-titleY-bottom)
    const titleSize=Math.max(1,Math.min(hero ? 40 : value ? 34 : 25,h*(value ? 0.30 : 0.23),available*0.60))
    const detailSize=Math.max(1,Math.min(17,h*0.14,available*0.37))
    const textX=pad+(inline ? icon+8 : 0)
    const textW=Math.max(0,w-pad-textX)
    const showDetail=!tiny && available>=titleSize*1.25+detailSize*1.3+4 && textW>=65
    return {pad,innerW,tiny,icon,showIcon,inline,textX,textW,titleY,titleSize,detailSize,showDetail}
}
if (typeof module !== "undefined") module.exports={layout}
