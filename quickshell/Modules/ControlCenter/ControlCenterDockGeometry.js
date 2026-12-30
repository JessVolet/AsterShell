.pragma library

function bounds(width,height,header) {
    const right=header.right
    const w=Math.max(0,Math.min(right-12,Math.max(header.width+32,Math.min(1120,width*0.60))))
    const top=70
    const h=Math.max(0,Math.min(height-top-14,Math.max(340,Math.min(800,height*0.72))))
    return {x:right-w,y:top,width:w,height:h,right:right,headerLeft:header.left}
}
function path(b,progress) {
    const p=Math.max(0,Math.min(1,progress)), k=0.55228475
    const r=b.right, top=14, shoulder=b.y, hl=b.headerLeft
    const l=hl+(b.x-hl)*p, bottom=shoulder+b.height*p
    const n=Math.min(14,(shoulder-top)/3), q=Math.min(26,(bottom-shoulder)/2)
    function line(x,y) { return " L "+x+" "+y }
    function curve(a,c,d,e,x,y) { return " C "+a+" "+c+" "+d+" "+e+" "+x+" "+y }
    if (hl-l < 2*n || bottom-shoulder < 2*n) {
        const radius=Math.min(n,(r-hl)/2,(bottom-top)/2)
        return "M "+(hl+radius)+" "+top+line(r-radius,top)
            +curve(r-radius+radius*k,top,r,top+radius-radius*k,r,top+radius)
            +line(r,bottom-radius)+curve(r,bottom-radius+radius*k,r-radius+radius*k,bottom,r-radius,bottom)
            +line(hl+radius,bottom)+curve(hl+radius-radius*k,bottom,hl,bottom-radius+radius*k,hl,bottom-radius)
            +line(hl,top+radius)+curve(hl,top+radius-radius*k,hl+radius-radius*k,top,hl+radius,top)+" Z"
    }
    return "M "+(hl+n)+" "+top
        +line(r-n,top)+curve(r-n+n*k,top,r,top+n-n*k,r,top+n)
        +line(r,bottom-q)+curve(r,bottom-q+q*k,r-q+q*k,bottom,r-q,bottom)
        +line(l+q,bottom)+curve(l+q-q*k,bottom,l,bottom-q+q*k,l,bottom-q)
        +line(l,shoulder+q)+curve(l,shoulder+q-q*k,l+q-q*k,shoulder,l+q,shoulder)
        +line(hl-n,shoulder)+curve(hl-n+n*k,shoulder,hl,shoulder-n+n*k,hl,shoulder-n)
        +line(hl,top+n)+curve(hl,top+n-n*k,hl+n-n*k,top,hl+n,top)+" Z"
}
