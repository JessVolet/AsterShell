const assert = require("node:assert/strict");
const settings = require("../quickshell/Services/FrameSettings.js");
const geometry = require("../quickshell/Motion/FrameGeometry.js");

assert.deepEqual(settings.normalize(null),settings.defaults);
assert.equal(settings.set(settings.defaults,"notchRadius",999).notchRadius,40);
assert.equal(settings.set(settings.defaults,"blurRadius",-5).blurRadius,0);
assert.deepEqual(settings.set(settings.defaults,"unknown",3),settings.defaults);
assert.equal(settings.defaults.islandWidget,"none");
assert.equal(settings.set(settings.defaults,"islandWidget","media").islandWidget,"media");
assert.equal(settings.set(settings.defaults,"islandWidget","invalid").islandWidget,"none");
for (const width of [1280,1920]) for (const progress of [0,0.01,0.5,1]) {
    const g=geometry.geometry(width,720,settings.defaults,progress);
    const frame=geometry.framePath(g), island=geometry.islandPath(g);
    const home=geometry.homeIslandPath(g);
    const perimeter=geometry.homeFramePath(g);
    assert.ok(perimeter.startsWith("M "+(g.left+Math.min(g.radius,(g.right-g.left)/2,(g.bottom-g.shoulder)/2))+" "+g.shoulder));
    assert.ok(perimeter.endsWith("Z") && !/NaN|Infinity/.test(perimeter));
    const solid=geometry.solidFramePath(g);
    assert.equal(geometry.outerFramePath(g),`M 0 0 L ${width} 0 L ${width} 720 L 0 720 Z`);
    assert.equal(solid,geometry.outerFramePath(g)+" "+perimeter);
    assert.ok(perimeter.includes(" "+(g.bottom-g.left*5)+" L "));
    assert.ok(solid.startsWith("M ") && !/NaN|Infinity/.test(solid));
    const titled=geometry.homeFramePath({...g,headerRight:340});
    assert.notEqual(titled,perimeter);
    assert.ok(titled.endsWith("Z") && !/NaN|Infinity/.test(titled));
    assert.ok(titled.includes("340 "));
    assert.ok(home.endsWith("Z") && !/NaN|Infinity/.test(home));
    const content=geometry.contentFramePath(g);
    assert.ok(content.endsWith("Z") && !/NaN|Infinity/.test(content));
    assert.ok(!/NaN|Infinity/.test(frame+island));
    assert.ok(frame.endsWith("Z") && island.endsWith("Z"));
    assert.ok(g.panel <= g.tab && g.tab < g.right);
    assert.ok(g.panelBottom >= g.shoulder);
}
console.log("OK: geometría y límites del frame");
for (const width of [1024,1066,1280,1920]) for (const tabWidth of [320,520,560])
    for (const notchRadius of [12,28,40]) {
        const status=geometry.statusHeaderBounds(width,{tabWidth,notchRadius});
        const nav=geometry.navigationBounds(width,status.left);
        assert.ok(nav.x>=176);
        assert.ok(nav.x+5*nav.button+4*nav.gap<=status.left-12+1e-8);
    }
