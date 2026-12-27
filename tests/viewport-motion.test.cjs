const test=require("node:test")
const assert=require("node:assert/strict")
const viewport=require("../quickshell/Services/Viewport.js")
const motion=require("../quickshell/Services/NavigationMotion.js")
test("scale adapts to screen size and keeps a usable logical viewport",()=>{
    for (const [w,h] of [[800,480],[1280,720],[1920,1080],[2560,1600]]) {
        for (const p of [80,100,120,140]) {
            const s=viewport.scale(w,h,p)
            assert.ok(w/s>=1024-1e-8)
            assert.ok(h/s>=600-1e-8)
        }
        assert.equal(viewport.effectivePercent(w,h,100),100)
    }
    assert.equal(viewport.scale(0,0,100),1)
})
test("reduced motion removes screen delays",()=>{
    assert.equal(motion.duration("page",250,false),200)
    assert.equal(motion.duration("fade",250,true),1)
    assert.equal(motion.screenScale(0,true),1)
    assert.equal(motion.screenScale(1,false),1)
    assert.equal(motion.pageShift(-1,800,false),-96)
    assert.equal(motion.pageShift(1,800,true),0)
})
