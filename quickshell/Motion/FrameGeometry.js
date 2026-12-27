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
    var l=g.left, r=g.right, t=g.shoulder, b=g.bottom-g.left*5;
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
// Bleed to the window edges. The compositor may round the window itself.
// Rounding this outer contour exposes a small wallpaper crescent at each corner.
function outerFramePath(g) {
    var r=g.right+g.left, b=g.bottom+g.left;
    return "M 0 0"+line(r,0)+line(r,b)+line(0,b)+" Z";
}
function solidFramePath(g) { return outerFramePath(g)+" "+homeFramePath(g); }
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
if (typeof module !== "undefined") module.exports = {geometry,framePath,homeFramePath,outerFramePath,solidFramePath,islandPath,homeIslandPath,contentFramePath,statusHeaderBounds,navigationBounds};
