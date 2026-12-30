const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const vm = require("node:vm")
const path = require("node:path")
function moduleAt(name) {
    const source = fs.readFileSync(path.join(__dirname, "../quickshell/Modules/Library", name), "utf8").replace(/^\.pragma library\s*/, "")
    const context = vm.createContext({})
    vm.runInContext(source, context)
    return context
}
const model = moduleAt("LibraryModel.js")
const renderer = moduleAt("LibraryCanvas.js")
test("preview banner follows the library layout and stays inside the viewport", () => {
    for (const [w,h] of [[960,540],[1280,720],[1920,1080]]) {
        for (const icon of [32,64,112]) {
            const banner=renderer.previewBanner(w,h,icon)
            assert.ok(banner && banner.w > 0 && banner.h >= 28)
            assert.ok(banner.x >= renderer.layout(w,h).previewX)
            assert.ok(banner.x+banner.w <= w && banner.y+banner.h <= h)
        }
    }
    assert.equal(renderer.previewBanner(600,540,64),null)
})
test("recent folder contains at most five played games in descending order", () => {
    const games = Array.from({length:8}, (_,i) => ({id:i, platform:i%2 ? "PSP" : "PC", last_played_at:i, is_favorite:i===2}))
    const folders = model.folders(games)
    assert.deepEqual(Array.from(folders[0].games, g => g.id), [7,6,5,4,3])
    assert.deepEqual(Array.from(folders[1].games, g => g.id), [2])
    assert.deepEqual(Array.from(folders.slice(2), f => f.label), ["PC","PSP"])
})
test("empty folders and asset paths are handled", () => {
    assert.equal(model.folders([]).length, 2)
    assert.equal(model.asset("/tmp/a b.png"), "file:///tmp/a%20b.png")
    assert.equal(model.time(3660), "1 h 1 min")
    assert.equal(model.hit([{x:1,y:2,w:5,h:6,action:"game"}],3,4).action, "game")
    assert.equal(model.hit([],0,0), null)
})
test("library mosaic uses customized covers first, deduplicates and respects its limit", () => {
    const games=[{id:1,iconUrl:"/original.png"},{id:2,coverUrl:"/cover b.png"},
        {id:3,iconUrl:"/cover b.png"},{id:4,iconUrl:"/last.png"}]
    assert.deepEqual(Array.from(model.coverArt(games,{"1":{icon:"/custom.png"}},{},2)),
        ["file:///custom.png","file:///cover%20b.png"])
    assert.equal(model.coverArt([],{}, {},36).length,0)
})
test("artwork uses uniform scaling for crop and contain", () => {
    for (const [sw,sh,w,h] of [[1920,1080,300,300],[512,768,600,180],[1,1000,90,40],[400,400,50,50]]) {
        for (const contain of [false,true]) {
            const d=renderer.imageRect(sw,sh,w,h,contain)
            assert.ok(Math.abs(d.w/sw-d.h/sh)<1e-9)
            assert.ok(Math.abs(d.x*2+d.w-w)<1e-8)
            assert.ok(Math.abs(d.y*2+d.h-h)<1e-8)
            if (contain) assert.ok(d.w<=w+1e-8 && d.h<=h+1e-8)
            else assert.ok(d.w>=w-1e-8 && d.h>=h-1e-8)
        }
    }
    assert.equal(renderer.imageRect(0,100,20,20,false),null)
})
test("per-game artwork settings and variable rows remain bounded", () => {
    const games=[{id:1},{id:2},{id:3}]
    const overrides=model.readAssets('{"2":{"icon":"/tmp/cover.png","iconSize":112,"bannerFit":"contain"}}')
    const settings=g => model.assetSettings(overrides,g)
    assert.equal(settings(games[0]).iconSize,72)
    assert.equal(settings(games[1]).bannerFit,"contain")
    assert.equal(model.assetSettings({"1":{iconSize:999}},games[0]).iconSize,112)
    assert.equal(Object.keys(model.readAssets("invalid")).length,0)
    const a=model.rows(games,1,350,100,settings)
    assert.equal(a.items[1].h,132)
    assert.ok(a.scroll>=0)
    const b=model.rows(games,1.5,350,100,settings)
    assert.ok(b.scroll>=a.scroll)
})
test("platform illustrations resolve common names and bundled assets exist", () => {
    for (const [name,key] of [["Game Boy Advance","gba"],["N64","n64"],["PlayStation 4","ps4"],["Nintendo DS","nds"]]) {
        assert.equal(model.platformArtKey(name),key)
        assert.ok(fs.existsSync(path.join(__dirname,"../assets/platforms",key+".png")))
    }
    assert.equal(model.platformArtKey("Linux"),"")
    assert.equal(model.assetSettings({},null).iconFit,"cover")
    assert.equal(model.assetSettings({},{id:1},{iconFit:"contain"}).iconFit,"contain")
})
test("global artwork is inherited per game and bulk display changes preserve artwork", () => {
    const defaults={icon:"/art/{id}.png",bg:"/wall.jpg",iconSize:88,iconFit:"cover"}
    const overrides={"7":{banner:"/custom.jpg",iconSize:48},"8":{icon:""}}
    assert.equal(model.assetSettings(overrides,{id:7},defaults).icon,"/art/7.png")
    assert.equal(model.assetSettings(overrides,{id:7},defaults).iconSize,48)
    assert.equal(model.assetSettings(overrides,{id:8},defaults).icon,"")
    const reset=model.withoutDisplayOverrides(overrides)
    assert.equal(model.assetSettings(reset,{id:7},defaults).iconSize,88)
    assert.equal(reset["7"].banner,"/custom.jpg")
    assert.equal(overrides["7"].iconSize,48)
    const inherited=model.assetSettings({},{id:7},defaults)
    assert.equal(Object.keys(model.assetDifference(inherited,inherited)).length,0)
})
function context() {
    const gradient = {addColorStop() {}}
    return new Proxy({createLinearGradient: () => gradient, measureText: s => ({width:String(s).length*8})}, {
        get(t,k) { return k in t ? t[k] : () => {} }
    })
}
test("canvas draws folders and detail with actionable hit regions at multiple sizes", () => {
    const g={id:1,title:"Test",platform:"PC"}
    const p={surface:"#222222",container:"#333333",text:"#ffffff",muted:"#aaaaaa",accent:"#99bbff",onAccent:"#000000",
        primaryContainer:"#334466",onPrimaryContainer:"#ffffff"}
    const s={folders:model.folders([g]),folderIndex:2,folderOffset:2,pane:1,games:[g],game:g,gameIndex:0,offset:0,
        icon:"",hero:"",iconFor:()=>"",color:p.accent,time:"0 h 0 min",date:"Sin sesiones",achievements:[],empty:"Vacío"}
    for (const [w,h] of [[360,640],[930,1004],[1920,1080]]) {
        const hits=renderer.draw(context(),w,h,s,p,()=>false)
        assert.ok(!hits.some(x=>x.action==="game" || x.action==="folder"))
        assert.ok(hits.some(x=>x.action==="detail"))
        const b=renderer.bounds(w,h), layout=renderer.layout(b.w,b.h)
        assert.ok(layout.railTop+layout.railHeight < layout.top)
        const detail=renderer.draw(context(),w,h,{...s,selected:g,tab:1,scroll:0,achievementMessage:"Sin logros"},p,()=>false)
        for (const action of ["back","favorite","play","tab"]) assert.ok(detail.some(x=>x.action===action))
    }
})
test("vertical game list and platform carousel fit the viewport", () => {
    for (const [w,h] of [[280,520],[640,700],[930,1004],[1920,1080]]) {
        const l=renderer.layout(w,h), count=43
        assert.ok(l.columns>=1 && l.size>0)
        assert.equal(l.columns,1)
        assert.ok(l.listWidth<=w && l.rowHeight===l.stride)
        assert.ok(l.railHeight>=72)
        assert.ok(l.top>l.railTop+l.railHeight)
        const games=Array.from({length:count},(_,id)=>({id}))
        const rows=model.rows(games,count-1,l.listWidth,l.bottom-l.top,()=>({iconSize:72}))
        const end=rows.scroll, last=rows.items[count-1]
        assert.ok(last.y+last.h-end<=l.bottom-l.top+1e-8)
        assert.ok(end>=0)
    }
})
test("list and preview retain management and game actions at narrow and wide sizes", () => {
    const g={id:1,title:"Test",platform:"PC"}
    const p={surface:"#222222",container:"#333333",text:"#ffffff",muted:"#aaaaaa",accent:"#99bbff",onAccent:"#000000",
        primaryContainer:"#334466",onPrimaryContainer:"#ffffff"}
    const s={folders:model.folders([g]),folderIndex:2,folderOffset:2,games:[g],game:g,gameIndex:0,offset:0,
        iconFor:()=>"",coverFor:()=>"",color:p.accent,focusZone:2,actionIndex:2}
    for (const [w,h] of [[360,640],[1024,600],[930,1004],[1920,1080]]) {
        const hits=renderer.draw(context(),w,h,s,p,()=>false)
        for (const a of ["detail","play","pin","editAssets"])
            assert.ok(hits.some(t=>t.action===a),a)
        const b=renderer.bounds(w,h)
        const management=renderer.layout(b.w,b.h).narrow
            ? hits.map(t=>t.action) : Array.from(renderer.headerActions(),t=>t.action)
        for (const a of ["add","scrape","settings"]) assert.ok(management.includes(a),a)
    }
})
test("larger artwork expands its row and keeps click targets aligned", () => {
    const games=[{id:1,title:"A"},{id:2,title:"B"}]
    const ink={surface:"#222222",container:"#333333",text:"#ffffff",muted:"#aaaaaa",
        accent:"#99bbff",onAccent:"#000000",primaryContainer:"#334466",onPrimaryContainer:"#ffffff"}
    const scene={folders:model.folders(games),folderIndex:2,folderOffset:2,games,game:games[0],
        gameIndex:0,offset:0,focusZone:0,iconFor:()=>"",hero:"",color:ink.accent,
        rowsFor:(items,offset,width,height) => model.rows(items,offset,width,height,
            game => model.assetSettings({"1":{iconSize:112}},game))}
    const rows=model.rows(games,0,350,300,game=>model.assetSettings({"1":{iconSize:112}},game)).items
    assert.equal(rows[0].h,132)
    assert.equal(rows[0].y+rows[0].h,rows[1].y)
})
