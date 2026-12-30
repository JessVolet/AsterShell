const assert = require("node:assert/strict");
const settings = require("../quickshell/Services/FrameSettings.js");
const geometry = require("../quickshell/Motion/FrameGeometry.js");
const surfaces = require("../quickshell/Services/SurfaceColors.js");

assert.deepEqual(settings.normalize(null),settings.defaults);
assert.equal(settings.set(settings.defaults,"notchRadius",999).notchRadius,40);
assert.equal(settings.set(settings.defaults,"blurRadius",-5).blurRadius,0);
assert.deepEqual(settings.set(settings.defaults,"unknown",3),settings.defaults);
assert.equal(settings.defaults.islandWidget,"none");
assert.equal(settings.normalize({frameMaterial:"glass"}).cardBackgroundEnabled,true);
assert.equal(settings.set(settings.defaults,"cardBackgroundEnabled",false).cardBackgroundEnabled,false);
assert.equal(settings.defaults.glassOpacity,0);
assert.equal(settings.defaults.blurRadius,0);
assert.equal(settings.defaults.frameOpacity,100);
assert.equal(settings.normalize({frameSurfaceTone:"primary_container"}).frameSurfaceTone,"primary_container");
assert.equal(settings.normalize({frameMaterial:"invalid",tileMaterial:"glass"}).frameMaterial,"glass");
assert.equal(settings.normalize({frameMaterial:"invalid",tileMaterial:"glass"}).tileMaterial,"glass");
const swapped=settings.swapMaterials(settings.defaults);
assert.equal(swapped.frameMaterial,"solid");
assert.equal(swapped.tileMaterial,"glass");
assert.deepEqual(settings.swapMaterials(swapped),settings.defaults);
assert.equal(settings.set(settings.defaults,"tileOpacity",200).tileOpacity,100);
const themed = {featureSurface:"#112233",colors:{surface:"#101010",surface_container_low:"#222222",primary_container:"#334455"}};
const custom = settings.normalize({cardTone:"surface",elementTones:{notes:"primary_container",audio:"invalid"}});
assert.equal(settings.normalize({frameOpacity:150}).frameOpacity,100);
assert.equal(settings.defaults.frameOpacity,100);
assert.equal(settings.set(settings.defaults,"frameBlurRadius",99).frameBlurRadius,64);
assert.equal(settings.set(settings.defaults,"tileBlurRadius",-1).tileBlurRadius,0);
assert.equal(settings.normalize({shellFrameOpacity:100}).shellFrameOpacity,undefined);
assert.equal(surfaces.panel(themed,{frameTone:"primary_container"}),"#334455");
assert.deepEqual(custom.elementTones,{notes:"primary_container"});
assert.equal(surfaces.element(themed,custom,{type:"notes"}),"#334455");
assert.equal(surfaces.element(themed,custom,{type:"audio"}),"#101010");
assert.equal(surfaces.element(themed,custom,{type:"notes",style:{background:"#abcdef"}}),"#abcdef");
assert.equal(settings.set(settings.defaults,"islandWidget","media").islandWidget,"media");
assert.equal(settings.set(settings.defaults,"islandWidget","invalid").islandWidget,"none");
for (const width of [1280,1920]) for (const progress of [0,0.01,0.5,1]) {
    const g=geometry.geometry(width,720,settings.defaults,progress);
    const frame=geometry.framePath(g), island=geometry.islandPath(g);
    const home=geometry.homeIslandPath(g);
    const perimeter=geometry.homeFramePath(g);
    assert.ok(perimeter.startsWith("M "+(g.left+Math.min(g.radius,(g.right-g.left)/2,(g.bottom-g.shoulder)/2))+" "+g.shoulder));
    assert.ok(perimeter.endsWith("Z") && !/NaN|Infinity/.test(perimeter));
    assert.ok(perimeter.includes(" "+(g.bottom-g.left*2)+" L "));
    const titled=geometry.homeFramePath({...g,headerRight:340});
    const library=geometry.libraryFramePath({...g,headerRight:340,actionsLeft:width-360});
    assert.ok(library.endsWith("Z") && !/NaN|Infinity/.test(library));
    assert.equal(geometry.contentPath({...g,headerRight:340,actionsLeft:width-360}),library);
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

assert.deepEqual(surfaces.elementMaterial({tileMaterial:"glass",tileOpacity:80,tileBlurRadius:12},
    {style:{material:"glass",opacity:0,blurRadius:100}}),{material:"glass",xray:false,opacity:0,blur:64});
assert.deepEqual(surfaces.elementMaterial({tileMaterial:"solid",tileOpacity:88,tileBlurRadius:16},
    {style:{material:"glass"}}),{material:"glass",xray:false,opacity:88,blur:16});

assert.equal(settings.normalize({cardXray:true,tileXray:"true"}).cardXray,true);
assert.equal(settings.normalize({cardXray:true,tileXray:"true"}).tileXray,false);
assert.equal(surfaces.elementMaterial({tileXray:true},{style:{xray:false}}).xray,false);
assert.equal(surfaces.elementMaterial({tileXray:true},{style:{}}).xray,true);
for (const type of ["settings-nav","settings-content"]) {
    assert.deepEqual(surfaces.elementMaterial({tileMaterial:"glass",tileXray:true,tileOpacity:35,tileBlurRadius:8},
        {type,parentType:"system-center"}),{material:"glass",xray:true,opacity:35,blur:8});
    assert.deepEqual(surfaces.elementMaterial({tileMaterial:"solid",frameMaterial:"glass"},
        {type,parentType:"system-center"}),{material:"solid",xray:false,opacity:88,blur:16});
    assert.deepEqual(surfaces.elementMaterial({elementMaterials:{[type]:{
        material:"solid",xray:false,opacity:90,blurRadius:12
    }}},{type,parentType:"system-center"}),{material:"solid",xray:false,opacity:90,blur:12});
}

// Application cards inherit app settings and allow a more specific override.
const cardSettings=settings.normalize({
    elementTones:{software:"primary_container","software-description":"secondary_container"},
    elementMaterials:{software:{material:"glass",opacity:70,xray:true,blurRadius:12},
        "software-description":{opacity:35,blurRadius:99}}
});
assert.equal(cardSettings.elementMaterials["software-description"].blurRadius,64);
assert.deepEqual(surfaces.elementMaterial(cardSettings,
    {type:"software-description",parentType:"software",style:{xray:false}}),
    {material:"glass",opacity:35,xray:false,blur:64});
const sampleTheme={colors:{surface:"base",surface_container:"container",
    primary_container:"primary",secondary_container:"secondary",surface_container_low:"low"}};
assert.equal(surfaces.element(sampleTheme,cardSettings,
    {type:"software-description",parentType:"software"}),"secondary");
assert.equal(surfaces.element(sampleTheme,cardSettings,
    {type:"software-tile",parentType:"software"}),"primary");

// Docking changes only nearby edges and preserves the legacy path otherwise.
const dockFrame={...geometry.geometry(1280,720,settings.defaults,0),headerRight:330,actionsLeft:950};
const dockCases=[
    {side:"top",x:400,y:76,width:100,height:30,maxGap:4,padding:4},
    {side:"right",x:1190,y:150,width:48,height:220,maxGap:52,padding:8},
    {side:"bottom",x:60,y:632,width:300,height:24,maxGap:36,padding:8},
    {side:"left",x:16,y:200,width:60,height:100,maxGap:8,padding:4}
];
for (const dock of dockCases) {
    assert.equal(geometry.dockIntervals(dockFrame,[dock])[dock.side].length,1);
    const path=geometry.contentPath({...dockFrame,docks:[dock]});
    assert.ok(path.endsWith("Z") && !/NaN|Infinity/.test(path));
}
assert.equal(geometry.contentPath({...dockFrame,docks:[{...dockCases[1],x:700}]}),
    geometry.contentPath(dockFrame));
assert.equal(geometry.contentPath({...dockFrame,docks:[]}),geometry.contentPath(dockFrame));
