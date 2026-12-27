const assert = require("node:assert/strict");
const grid = require("../quickshell/Services/GridLayout.js");
const catalog = require("../quickshell/Services/ElementRegistry.js").builtins();
const initial = grid.fresh();
assert.equal(grid.valid(initial,catalog),true);
assert.deepEqual(grid.restore("invalid json",catalog),initial);
const legacy = initial.items.map(({id,x,y,w,h}) => ({id,x,y,w,h}));
assert.deepEqual(grid.restore(JSON.stringify(legacy),catalog),initial);
assert.deepEqual(grid.restore(JSON.stringify(initial),catalog),initial);
assert.equal(grid.dimensions(0,3),false);
assert.equal(grid.dimensions(21,3),false);
assert.equal(grid.resizeGrid(initial,1,1),null);
assert.equal(grid.change(initial,"library",3,2,2,2),null);
assert.equal(grid.add(initial,"photos",catalog),null);
let layout = grid.resizeGrid(initial,6,4);
assert.equal(grid.valid(layout,catalog),true);
layout = grid.add(layout,"photos",catalog);
assert.equal(grid.valid(layout,catalog),true);
const photo = layout.items.at(-1);
assert.equal(photo.type,"photos");
assert.equal(photo.w,2);
layout = grid.update(layout,photo.id,{sources:["file:///tmp/a.png"],interval:2},{accent:"#ff88aa",radius:18});
assert.equal(layout.items.at(-1).options.interval,2);
const resized = grid.change(layout,photo.id,photo.x,photo.y,1,1);
assert.equal(grid.valid(resized,catalog),true);
assert.equal(layout.items.at(-1).w,2,"changes must be immutable");
assert.equal(grid.remove(resized,photo.id).items.length,initial.items.length);
const unknown = structuredClone(initial);
unknown.items[0].type = "missing-plugin";
assert.deepEqual(grid.restore(JSON.stringify(unknown),catalog),unknown,"retain missing plugins");
let count = 0;
for (let i=0;i<1500;i++) {
    const item = layout.items[i%layout.items.length];
    const x = (i*7)%layout.columns, y = (i*11)%layout.rows;
    const next = grid.change(layout,item.id,x,y,1+(i%2),1+((i>>1)%2));
    if (next) {
        assert.equal(grid.valid(next,catalog),true);
        assert.equal(next.items.length,layout.items.length);
        layout=next; count++;
    }
}
assert.equal(grid.valid(initial,catalog),true);
assert.ok(count>500);
console.log(`OK: migración, tamaños, altas, bajas y ${count} cambios válidos`);
