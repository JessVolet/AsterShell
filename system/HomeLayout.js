.pragma library
.import "GridLayout.js" as Grid

// A home retains both arrangements when switching modes.
var WORLD_LIMIT = 1000000;
function copy(x) { return JSON.parse(JSON.stringify(x)) }
function initial(layout) {
    var world=copy(layout); world.infinite=true;
    return {version:3,mode:"pages",pageX:0,pageY:0,worldInitialized:false,
        pages:[{x:0,y:0,layout:copy(layout)}],world:world};
}
function pageIndex(home,x,y) {
    return home.pages.findIndex(function(p) { return p.x===x && p.y===y; });
}
function current(home) {
    if (home.mode==="infinite") return home.world;
    var i=pageIndex(home,home.pageX,home.pageY);
    return home.pages[Math.max(0,i)].layout;
}
function restore(json,catalog) {
    try {
        var data=JSON.parse(json);
        if (data && data.version===3 && Array.isArray(data.pages) && data.pages.length &&
            data.pages.every(function(p) {
                return Number.isInteger(p.x) && Number.isInteger(p.y) && p.x>=0 && p.y>=0 &&
                    p.x<100 && p.y<100 && !p.layout.infinite && Grid.valid(p.layout,catalog);
            }) && new Set(data.pages.map(function(p) { return p.x+","+p.y; })).size===data.pages.length &&
            data.world && data.world.infinite && Grid.valid(data.world,catalog)) {
            if (pageIndex(data,data.pageX,data.pageY)<0) { data.pageX=data.pages[0].x; data.pageY=data.pages[0].y; }
            data.mode=data.mode==="infinite" ? "infinite" : "pages";
            data.worldInitialized=!!data.worldInitialized || data.mode==="infinite";
            return data;
        }
    } catch (error) {}
    return initial(Grid.restore(json,catalog));
}
function replace(home,layout,catalog) {
    if (!layout || !Grid.valid(layout,catalog)) return null;
    var next=copy(home);
    if (next.mode==="infinite") {
        layout.infinite=true; next.world=layout;
    } else {
        var i=pageIndex(next,next.pageX,next.pageY);
        if (i<0) return null;
        next.pages[i].layout=layout;
    }
    return next;
}
function mode(home,value) {
    var next=copy(home);
    if (value==="infinite" && !next.worldInitialized) {
        // On first use, place every page into the corresponding area of the canvas.
        var strideX=Math.max.apply(null,next.pages.map(function(p) { return p.layout.columns; }));
        var strideY=Math.max.apply(null,next.pages.map(function(p) { return p.layout.rows; }));
        var cols=1, rows=1, items=[], ids=Object.create(null);
        for (var i=0;i<next.pages.length;i++) {
            var page=next.pages[i];
            cols=Math.max(cols,(page.x+1)*strideX);
            rows=Math.max(rows,(page.y+1)*strideY);
            if (cols>WORLD_LIMIT || rows>WORLD_LIMIT) return null;
            page.layout.items.forEach(function(a) {
                var item=Object.assign({},a,{x:a.x+page.x*strideX,y:a.y+page.y*strideY});
                var base=item.id, n=1;
                while (ids[item.id]) item.id=base+"-"+n++;
                ids[item.id]=true; items.push(item);
            });
        }
        next.world={version:2,infinite:true,columns:cols,rows:rows,items:items};
        next.worldInitialized=true;
    }
    next.mode=value==="infinite" ? "infinite" : "pages";
    return next;
}
function go(home,x,y,create) {
    if (!Number.isInteger(x) || !Number.isInteger(y) || x<0 || y<0 || x>=100 || y>=100) return null;
    var next=copy(home), i=pageIndex(next,x,y);
    if (i<0) {
        if (!create) return null;
        var base=next.pages[0].layout;
        next.pages.push({x:x,y:y,layout:{version:2,columns:base.columns,rows:base.rows,items:[]}});
    }
    next.pageX=x; next.pageY=y; return next;
}
function grow(layout,cols,rows) {
    if (!layout.infinite || cols>WORLD_LIMIT || rows>WORLD_LIMIT) return null;
    return Grid.resizeGrid(layout,Math.max(layout.columns,cols),Math.max(layout.rows,rows));
}
function changeWorld(layout,id,x,y,w,h) {
    if (!Number.isInteger(x) || !Number.isInteger(y) || x<0 || y<0) return null;
    var expanded=grow(layout,x+w,y+h);
    return expanded ? Grid.change(expanded,id,x,y,w,h) : null;
}
function addWorld(layout,type,catalog,x,y) {
    x=Math.max(0,Math.floor(x || 0)); y=Math.max(0,Math.floor(y || 0));
    var meta=catalog.find(function(m) { return m.type===type; });
    if (!meta) return null;
    var expanded=grow(layout,x+meta.size[0],y+meta.size[1]);
    if (!expanded) return null;
    var added=Grid.add(expanded,type,catalog,x,y);
    if (added) return added;
    expanded=grow(expanded,expanded.columns,expanded.rows+meta.size[1]);
    return expanded ? Grid.add(expanded,type,catalog,x,y) : null;
}
function transfer(home,id,dx,dy) {
    if (home.mode!=="pages") return null;
    var target=go(home,home.pageX+dx,home.pageY+dy,true);
    if (!target) return null;
    var sourceIndex=pageIndex(target,home.pageX,home.pageY);
    var source=target.pages[sourceIndex].layout;
    var item=source.items.find(function(a) { return a.id===id; });
    if (!item) return null;
    var dest=current(target), candidate=null;
    for (var y=0;y<=dest.rows-item.h && !candidate;y++) for (var x=0;x<=dest.columns-item.w;x++) {
        var test=Object.assign({},item,{x:x,y:y});
        if (Grid.fits(test,dest.items,dest.columns,dest.rows)) { candidate=test; break; }
    }
    if (!candidate) return null;
    var base=candidate.id, n=1;
    while (dest.items.some(function(a) { return a.id===candidate.id; })) candidate.id=base+"-"+n++;
    dest.items.push(candidate);
    source.items=source.items.filter(function(a) { return a.id!==id; });
    return target;
}
