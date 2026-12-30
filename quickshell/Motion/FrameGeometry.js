// Both surfaces use exactly the same raised-tab contour and right edge.
var K = 0.55228475;
function statusHeaderBounds(width, settings) {
    var right=width-16-settings.notchRadius;
    var size=settings.tabWidth-2*settings.notchRadius-8;
    return {left:right-size, width:size, right:right};
}
function navigationBounds(width, rightLimit) {
    var gap=6, count=5, left=176;
    var button=Math.max(24,Math.min(48,(rightLimit-left-12-gap*(count-1))/count));
    var total=button*count+gap*(count-1);
    return {x:Math.max(left,Math.min(width*0.42-total/2,rightLimit-12-total)),
        button:button, gap:gap};
}
function geometry(width,height,settings,progress) {
    var p = Math.max(0,Math.min(1,progress));
    var right = width-12, top = 12, shoulder = 76, left = 12, bottom = height-12;
    var radius = Math.min(settings.frameRadius,(bottom-shoulder)/3);
    var notch = Math.min(settings.notchRadius, (right-left)/12);
    var tab = right-Math.min(settings.tabWidth,right-left-120);
    var panel = right-Math.min(settings.panelWidth,right-left-80);
    return {p:p,right:right,top:top,shoulder:shoulder,left:left,bottom:bottom,
        radius:radius,notch:notch,tab:tab,panel:tab+(panel-tab)*p,
        panelBottom:shoulder+(Math.min(height-72,648)-shoulder)*p};
}
function line(x,y) { return " L "+x+" "+y; }
function curve(a,b,c,d,x,y) { return " C "+a+" "+b+" "+c+" "+d+" "+x+" "+y; }
function tabContour(g) {
    var n=g.notch, t=g.tab, s=g.shoulder, k=K;
    return line(t-n,s)
        +curve(t-n+n*k,s,t,s-n+n*k,t,s-n)
        +curve(t,g.top+(s-n-g.top)*(1-k),t+n-n*k,g.top,t+n,g.top)
        +line(g.right-n,g.top)
        +curve(g.right-n+n*k,g.top,g.right,g.top+n-n*k,g.right,g.top+n);
}
function framePath(g) {
    var r=g.radius, k=K;
    return "M "+(g.left+r)+" "+g.shoulder+tabContour(g)
        +line(g.right,g.bottom-r)
        +curve(g.right,g.bottom-r+r*k,g.right-r+r*k,g.bottom,g.right-r,g.bottom)
        +line(g.left+r,g.bottom)
        +curve(g.left+r-r*k,g.bottom,g.left,g.bottom-r+r*k,g.left,g.bottom-r)
        +line(g.left,g.shoulder+r)
        +curve(g.left,g.shoulder+r-r*k,g.left+r-r*k,g.shoulder,g.left+r,g.shoulder)+" Z";
}
// Inicio uses a single perimeter with no raised status tab.
function homeFramePath(g) {
    var l=g.left, r=g.right, t=g.shoulder, b=g.bottom-g.left*2;
    var q=Math.max(0,Math.min(g.radius,(r-l)/2,(b-t)/2)), k=K;
    var headerRight=Math.min(r-q-24,Math.max(l+q+48,g.headerRight || 0));
    var hasHeader=g.headerRight > 0 && headerRight > l+q && b-t > 100;
    var h=Math.min(b-t-2*q,64);
    var n=Math.min(18,h/3), hy=t+h;
    var start=hasHeader && h>2*n
        ? "M "+l+" "+(hy+n)
          +curve(l,hy+n-n*k,l+n-n*k,hy,l+n,hy)
          +line(headerRight-n,hy)
          +curve(headerRight-n+n*k,hy,headerRight,hy-n+n*k,headerRight,hy-n)
          +line(headerRight,t+n)
          +curve(headerRight,t+n-n*k,headerRight+n-n*k,t,headerRight+n,t)
        : "M "+(l+q)+" "+t;
    return start+line(r-q,t)
        +curve(r-q+q*k,t,r,t+q-q*k,r,t+q)
        +line(r,b-q)+curve(r,b-q+q*k,r-q+q*k,b,r-q,b)
        +line(l+q,b)+curve(l+q-q*k,b,l,b-q+q*k,l,b-q)
        +(hasHeader && h>2*n ? line(l,hy+n)
          : line(l,t+q)+curve(l,t+q-q*k,l+q-q*k,t,l+q,t))+" Z";
}
// Library title and actions sit on extensions of the same Frame surface.
function libraryFramePath(g) {
    var l=g.left, r=g.right, t=g.shoulder, b=g.bottom-g.left*2
    var q=Math.max(0,Math.min(g.radius,(r-l)/2,(b-t)/2)), k=K
    var hr=Math.min(r-q-24,Math.max(l+q+48,g.headerRight || 0))
    var a=Math.min(r-q-24,Math.max(hr+56,g.actionsLeft || 0))
    var hy=t+64, n=18
    if (!g.headerRight || !g.actionsLeft || a <= hr+56 || b-t<160)
        return homeFramePath(g)
    return "M "+l+" "+(hy+n)
        +curve(l,hy+n-n*k,l+n-n*k,hy,l+n,hy)
        +line(hr-n,hy)+curve(hr-n+n*k,hy,hr,hy-n+n*k,hr,hy-n)
        +line(hr,t+n)+curve(hr,t+n-n*k,hr+n-n*k,t,hr+n,t)
        +line(a-n,t)+curve(a-n+n*k,t,a,t+n-n*k,a,t+n)
        +line(a,hy-n)+curve(a,hy-n+n*k,a+n-n*k,hy,a+n,hy)
        +line(r-q,hy)+curve(r-q+q*k,hy,r,hy+q-q*k,r,hy+q)
        +line(r,b-q)+curve(r,b-q+q*k,r-q+q*k,b,r-q,b)
        +line(l+q,b)+curve(l+q-q*k,b,l,b-q+q*k,l,b-q)
        +line(l,hy+n)+" Z"
}
// Resolve opt-in surfaces against the content edges. Rectangles outside the
// proximity threshold leave the original contour untouched.
function dockIntervals(g, docks) {
    var edges={top:[],right:[],bottom:[],left:[]}
    var l=g.left, r=g.right, t=g.shoulder, b=g.bottom-g.left*2
    var bounds={top:[l,r],bottom:[l,r],left:[t,b],right:[t,b]}
    ;(docks || []).forEach(function(d) {
        if (!d || ![d.x,d.y,d.width,d.height].every(Number.isFinite) || d.width<=0 || d.height<=0) return
        var x=d.x,y=d.y,xx=x+d.width,yy=y+d.height
        var distance={top:Math.max(0,y-t,t-yy),bottom:Math.max(0,y-b,b-yy),
            left:Math.max(0,x-l,l-xx),right:Math.max(0,x-r,r-xx)}
        var sides=d.side === "auto" || !d.side
            ? Object.keys(distance).sort(function(a,c) { return distance[a]-distance[c] }) : [d.side]
        var side=sides[0], gap=Math.max(0,Number(d.maxGap) || 0), pad=Math.max(0,Number(d.padding) || 0)
        if (!edges[side] || distance[side]>gap) return
        var horizontal=side === "top" || side === "bottom"
        var start=(horizontal ? x : y)-pad, end=(horizontal ? xx : yy)+pad
        // Keep the corners of the Frame intact.
        var limit=bounds[side], margin=Math.max(g.radius,g.notch)*1.2
        start=Math.max(limit[0]+margin,start); end=Math.min(limit[1]-margin,end)
        var depth=side === "top" ? yy-t+pad : side === "bottom" ? b-y+pad :
            side === "left" ? xx-l+pad : r-x+pad
        depth=Math.min(depth,horizontal ? b-t-24 : (r-l)*0.45)
        // Ease the join as the surface approaches the frame.
        var strength=gap>0 ? Math.min(1,Math.max(0,(gap-distance[side])/(gap*0.35))) : 1
        strength=strength*strength*(3-2*strength)
        depth*=strength
        if (end<=start || depth<0.5) return
        edges[side].push({start:start,end:end,depth:depth})
    })
    return edges
}
function roundedPolygon(points, outerRadius, innerRadius, isOuter) {
    var clean=[]
    points.forEach(function(p) {
        var last=clean[clean.length-1]
        if (!last || last[0] !== p[0] || last[1] !== p[1]) clean.push(p)
    })
    if (clean.length>1 && clean[0][0]===clean[clean.length-1][0] &&
            clean[0][1]===clean[clean.length-1][1]) clean.pop()
    var corners=clean.map(function(p,i) {
        var prev=clean[(i+clean.length-1)%clean.length], next=clean[(i+1)%clean.length]
        var a=Math.hypot(prev[0]-p[0],prev[1]-p[1]), b=Math.hypot(next[0]-p[0],next[1]-p[1])
        var rad=Math.min(isOuter(p) ? outerRadius : innerRadius,a/2,b/2)
        return {p:p, before:[p[0]+(prev[0]-p[0])*rad/a,p[1]+(prev[1]-p[1])*rad/a],
            after:[p[0]+(next[0]-p[0])*rad/b,p[1]+(next[1]-p[1])*rad/b]}
    })
    if (!corners.length) return ""
    var path="M "+corners[0].before.join(" ")
    corners.forEach(function(c,i) {
        if (i) path+=line(c.before[0],c.before[1])
        path+=" Q "+c.p.join(" ")+" "+c.after.join(" ")
    })
    return path+" Z"
}
function dockedContentPath(g, docks) {
    var edges=dockIntervals(g,docks)
    if (!Object.keys(edges).some(function(k) { return edges[k].length }))
        return g.actionsLeft > 0 ? libraryFramePath(g) : homeFramePath(g)
    var l=g.left,r=g.right,t=g.shoulder,b=g.bottom-g.left*2
    // Preserve the title and action extensions of the existing Frame.
    var hr=Math.min(r-g.radius-24,Math.max(l+g.radius+48,g.headerRight || 0))
    var a=Math.min(r-g.radius-24,Math.max(hr+56,g.actionsLeft || 0))
    if (g.headerRight && b-t>160) {
        edges.top.push({start:l,end:hr,depth:64})
        if (g.actionsLeft && a>hr+56) edges.top.push({start:a,end:r,depth:64})
    }
    function merge(list) {
        var result=[]
        list.sort(function(x,y) { return x.start-y.start }).forEach(function(v) {
            var last=result[result.length-1]
            if (last && v.start<=last.end) {
                last.end=Math.max(last.end,v.end); last.depth=Math.max(last.depth,v.depth)
            } else result.push({start:v.start,end:v.end,depth:v.depth})
        })
        return result
    }
    var points=[]
    function add(x,y) { points.push([x,y]) }
    var top=merge(edges.top), right=merge(edges.right), left=merge(edges.left)
    var leftDepth=top.length && top[0].start===l ? top[0].depth : 0
    var rightDepth=top.length && top[top.length-1].end===r ? top[top.length-1].depth : 0
    // Join an edge dock directly to a title/action extension when they meet.
    // This avoids a thin, doubled strip of frame between the two surfaces.
    var joinRight=right.length && right[0].start<=t+rightDepth+2*g.notch &&
        (!rightDepth || right[0].depth<r-top[top.length-1].start)
    var joinLeft=left.length && left[0].start<=t+leftDepth+2*g.notch &&
        (!leftDepth || left[0].depth<top[0].end-l)
    add(l+(joinLeft ? left[0].depth : 0),t+leftDepth)
    top.forEach(function(v) {
        if (v.start>l) { add(v.start,t); add(v.start,t+v.depth) }
        if (v.end<r) { add(v.end,t+v.depth); add(v.end,t) }
        else if (joinRight) {
            add(r-right[0].depth,t+v.depth)
            add(r-right[0].depth,right[0].end)
            if (right[0].end!==b) add(r,right[0].end)
        }
    })
    if (!joinRight) add(r,t+rightDepth)
    else if (!rightDepth) {
        add(r-right[0].depth,t)
        add(r-right[0].depth,right[0].end)
        if (right[0].end!==b) add(r,right[0].end)
    }
    right.slice(joinRight ? 1 : 0).forEach(function(v) {
        add(r,v.start); add(r-v.depth,v.start); add(r-v.depth,v.end)
        if (v.end!==b) add(r,v.end)
    })
    if (!right.length || right[right.length-1].end!==b) add(r,b)
    merge(edges.bottom).reverse().forEach(function(v) {
        add(v.end,b); add(v.end,b-v.depth); add(v.start,b-v.depth); add(v.start,b)
    })
    var leftBottom=left.length && left[left.length-1].end===b
    if (!leftBottom) add(l,b)
    left.slice(joinLeft ? 1 : 0).reverse().forEach(function(v) {
        if (v.end!==b) add(l,v.end)
        add(l+v.depth,v.end); add(l+v.depth,v.start); add(l,v.start)
    })
    if (joinLeft) {
        add(l,left[0].end); add(l+left[0].depth,left[0].end)
        add(l+left[0].depth,t+leftDepth)
    }
    return roundedPolygon(points,g.radius,g.notch,function(p) {
        return (p[0]===l || p[0]===r) && (p[1]===b || p[1]===t)
    })
}
function contentPath(g) {
    if (g.docks && g.docks.length) return dockedContentPath(g,g.docks)
    return g.actionsLeft > 0 ? libraryFramePath(g) : homeFramePath(g)
}
function islandPath(g) {
    var p=g.p, n=g.notch*p, r=Math.min(g.radius,32)*p, b=g.panelBottom, k=K;
    return "M "+(g.tab-g.notch)+" "+g.shoulder+tabContour(g)
        +line(g.right,b-r)
        +curve(g.right,b-r+r*k,g.right-r+r*k,b,g.right-r,b)
        +line(g.panel+r,b)
        +curve(g.panel+r-r*k,b,g.panel,b-r+r*k,g.panel,b-r)
        +line(g.panel,g.shoulder+n)
        +curve(g.panel,g.shoulder+n-n*k,g.panel-n+n*k,g.shoulder,g.panel-n,g.shoulder)
        +line(g.tab-g.notch,g.shoulder)+" Z";
}
// The home island extends into the header band, leaving the grid untouched.
function homeIslandPath(g) {
    var home=Object.assign({},g,{p:1,panel:g.tab-36,panelBottom:140});
    return islandPath(home);
}
// The content surface follows the frame's lower edge without a second inset corner.
function contentFramePath(g) {
    var r=g.radius, k=K;
    return "M "+(g.left+r)+" "+g.shoulder+line(g.right,g.shoulder)
        +line(g.right,g.bottom-r)
        +curve(g.right,g.bottom-r+r*k,g.right-r+r*k,g.bottom,g.right-r,g.bottom)
        +line(g.left+r,g.bottom)
        +curve(g.left+r-r*k,g.bottom,g.left,g.bottom-r+r*k,g.left,g.bottom-r)
        +line(g.left,g.shoulder+r)
        +curve(g.left,g.shoulder+r-r*k,g.left+r-r*k,g.shoulder,g.left+r,g.shoulder)+" Z";
}
if (typeof module !== "undefined") module.exports = {geometry,framePath,homeFramePath,libraryFramePath,contentPath,islandPath,homeIslandPath,contentFramePath,statusHeaderBounds,navigationBounds,dockIntervals,dockedContentPath};
