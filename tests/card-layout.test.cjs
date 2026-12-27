const test=require("node:test")
const assert=require("node:assert/strict")
const {layout}=require("../quickshell/Services/CardLayout.js")

test("card content stays inside its bounds across grid sizes",()=>{
    for (const w of [40,70,100,160,280,600]) {
        for (const h of [40,58,90,130,160,250,400]) {
            for (const hero of [false,true]) for (const meter of [false,true]) {
                const g=layout(w,h,hero,meter,true)
                assert.ok(g.innerW>=0)
                assert.ok(g.titleY>=0 && g.titleY<h)
                assert.ok(g.titleY+g.titleSize<=h)
                if (g.showDetail) assert.ok(g.titleY+g.titleSize*1.25+g.detailSize*1.3+4<=h-g.pad-(meter && h>=100 ? 9 : 0)+1e-8)
            }
        }
    }
})
