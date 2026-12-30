// Layouts are immutable values. Coordinates and spans are measured in cells.
var MAX_CELLS = 20;
// Sparse canvas coordinates have a safety ceiling.
var MAX_WORLD = 1000000;
function integer(n) { return Number.isInteger(n); }
function dimensions(c,r,max) {
    max = max || MAX_CELLS;
    return integer(c) && integer(r) && c >= 1 && r >= 1 && c <= max && r <= max;
}
function metadata(catalog, type) {
    for (var i=0; i<catalog.length; i++) if (catalog[i].type === type) return catalog[i];
    return null;
}
function overlaps(a,b) {
    return a.x < b.x+b.w && a.x+a.w > b.x && a.y < b.y+b.h && a.y+a.h > b.y;
}
function fits(a, placed, cols, rows) {
    return integer(a.x) && integer(a.y) && integer(a.w) && integer(a.h)
        && a.x >= 0 && a.y >= 0 && a.w > 0 && a.h > 0
        && a.x+a.w <= cols && a.y+a.h <= rows
        && !placed.some(function(b) { return overlaps(a,b); });
}
function copy(value) { return JSON.parse(JSON.stringify(value)); }
function valid(layout, catalog) {
    if (!layout || layout.version !== 2 || !dimensions(layout.columns,layout.rows,layout.infinite ? MAX_WORLD : MAX_CELLS)
        || !Array.isArray(layout.items)) return false;
    var placed = [], ids = Object.create(null);
    for (var i=0; i<layout.items.length; i++) {
        var a = layout.items[i];
        if (!a || typeof a.id !== "string" || !a.id || ids[a.id]
            || typeof a.type !== "string" || !/^[a-zA-Z0-9_-]+$/.test(a.type)
            || !fits(a,placed,layout.columns,layout.rows)) return false;
        ids[a.id] = true; placed.push(a);
    }
    return true;
}
function fresh() {
    var entries = [
        ["library",0,0,2,2],["settings",2,0,1,1],["clock",3,0,1,1],
        ["battery",2,1,1,1],["recent",3,1,1,1],["connections",0,2,1,1],
        ["audio",1,2,1,1],["notes",2,2,1,1],["layout",3,2,1,1]
    ];
    return {version:2, columns:4, rows:3, items:entries.map(function(e) {
        return {id:e[0],type:e[0],x:e[1],y:e[2],w:e[3],h:e[4],options:{},style:{}};
    })};
}
function restore(json, catalog) {
    try {
        var data = JSON.parse(json);
        if (Array.isArray(data)) {
            // The original layout used the type as the unique ID.
            data = {version:2,columns:4,rows:3,items:data.map(function(a) {
                return {id:a.id,type:a.id,x:a.x,y:a.y,w:a.w,h:a.h,options:{},style:{}};
            })};
        }
        if (valid(data,catalog)) return data;
    } catch (error) {}
    return fresh();
}
function nearest(item, placed, cols, rows) {
    var maxX=cols-item.w, maxY=rows-item.h;
    if (maxX<0 || maxY<0) return null;
    var ox=Math.max(0,Math.min(maxX,item.x)), oy=Math.max(0,Math.min(maxY,item.y));
    for (var distance=0;distance<=maxX+maxY;distance++) {
        for (var y=Math.max(0,oy-distance);y<=Math.min(maxY,oy+distance);y++) {
            var dx=distance-Math.abs(y-oy);
            var xs=dx ? [ox-dx,ox+dx] : [ox];
            for (var i=0;i<xs.length;i++) {
                var candidate=Object.assign({},item,{x:xs[i],y:y});
                if (fits(candidate,placed,cols,rows)) return candidate;
            }
        }
    }
    return null;
}
// Keep the requested element fixed, then place remaining elements near their
// previous positions. Failure leaves the original layout untouched.
function arrange(layout, fixed, cols, rows) {
    if (!dimensions(cols,rows,layout.infinite ? MAX_WORLD : MAX_CELLS)) return null;
    var placed = [];
    if (fixed) {
        if (!fits(fixed,[],cols,rows)) return null;
        placed.push(fixed);
    }
    var rest = layout.items.filter(function(a) { return !fixed || a.id !== fixed.id; });
    rest.sort(function(a,b) { return b.w*b.h-a.w*a.h; });
    // Preserve every still-valid position before moving displaced elements.
    var pending = [];
    rest.forEach(function(a) {
        if (fits(a,placed,cols,rows)) placed.push(a); else pending.push(a);
    });
    for (var i=0; i<pending.length; i++) {
        var candidate = nearest(pending[i],placed,cols,rows);
        if (!candidate) return null;
        placed.push(candidate);
    }
    var order = layout.items.map(function(a) {
        return placed.filter(function(p) { return p.id === a.id; })[0];
    });
    var result = {version:2,columns:cols,rows:rows,items:order};
    if (layout.infinite) result.infinite = true;
    return result;
}
function change(layout,id,x,y,w,h) {
    var item = layout.items.filter(function(a) { return a.id === id; })[0];
    if (!item) return null;
    return arrange(layout,Object.assign({},item,{x:x,y:y,w:w,h:h}),layout.columns,layout.rows);
}
function resizeGrid(layout,cols,rows) {
    return arrange(layout,null,cols,rows);
}
function add(layout, type, catalog, x, y) {
    var meta = metadata(catalog,type);
    if (!meta) return null;
    var n=1, id;
    do { id=type+"-"+n++; } while (layout.items.some(function(a) { return a.id === id; }));
    var item = {id:id,type:type,x:integer(x) ? x : 0,y:integer(y) ? y : 0,w:meta.size[0],h:meta.size[1],options:{},style:{}};
    // Prefer the default size, then smaller free rectangles without moving others.
    var sizes = [];
    for (var h=1; h<=Math.min(item.h,layout.rows); h++)
        for (var w=1; w<=Math.min(item.w,layout.columns); w++) sizes.push({w:w,h:h});
    sizes.sort(function(a,b) { return b.w*b.h-a.w*a.h; });
    var slot = null;
    for (var i=0; i<sizes.length && !slot; i++)
        slot = nearest(Object.assign({},item,sizes[i]),layout.items,layout.columns,layout.rows);
    if (!slot) return null;
    var next = copy(layout); next.items.push(slot); return next;
}
function remove(layout,id) {
    var next = copy(layout);
    next.items = next.items.filter(function(a) { return a.id !== id; });
    return next;
}
function update(layout,id,options,style) {
    var next = copy(layout);
    var item = next.items.filter(function(a) { return a.id === id; })[0];
    if (!item) return null;
    item.options = options; item.style = style; return next;
}
function neighbor(items,id,dx,dy) {
    var a=items.filter(function(p) { return p.id === id })[0];
    if (!a) return items.length ? items[0].id : "";
    var horizontal=!!dx, sign=horizontal ? dx : dy;
    var along=function(p) { return horizontal ? p.x : p.y };
    var size=function(p) { return horizontal ? p.w : p.h };
    var cross=function(p) { return horizontal ? p.y : p.x };
    var breadth=function(p) { return horizontal ? p.h : p.w };
    var best=id, score=Infinity;
    items.forEach(function(b) {
        if (b.id === id) return;
        var forward=(along(b)+size(b)/2-along(a)-size(a)/2)*sign;
        if (forward <= 0) return;
        var crossDistance=Math.abs(cross(b)+breadth(b)/2-cross(a)-breadth(a)/2);
        var crossGap=Math.max(0,cross(b)-cross(a)-breadth(a),cross(a)-cross(b)-breadth(b));
        var overlap=Math.min(cross(b)+breadth(b),cross(a)+breadth(a))-Math.max(cross(b),cross(a));
        var edgeGap=Math.max(0,forward-(size(b)+size(a))/2);
        var distance=edgeGap+forward*0.15+crossDistance*0.35+crossGap*3+(overlap>0 ? 0 : 1);
        if (distance < score) { score=distance; best=b.id; }
    });
    return best;
}
if (typeof module !== "undefined") module.exports = {
    dimensions, fits, valid, fresh, restore, change, resizeGrid, add, remove, update, neighbor
};
