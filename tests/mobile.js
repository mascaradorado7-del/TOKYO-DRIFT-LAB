// Profile, touch steering and renderer switching on a wide Android viewport.
// This checks the DOM via Chromium. It is not a physical device test.
assert.ok(await ev('touch'))
assert.ok(await ev("liteMode||level===1"))
await page.setViewportSize({width:1024,height:480})
await page.tap('#measure')
assert.ok(await ev("showStats&&!$('debug').hidden"))
if(!await ev('liteMode')){
 await page.tap('#quality')
 assert.equal(await ev('level'),2)
 await page.reload()
 await page.waitForFunction(()=>document.getElementById('load').hidden,null,{timeout:65000})
 assert.equal(await ev('level'),2)
}
await page.tap('#play')
assert.ok(await ev("mode==='drive'&&$('touch').offsetWidth>0"))
await page.tap('#pause')
await page.tap('#exit')
await page.tap('#renderMode')
await page.waitForFunction(()=>document.getElementById('load').hidden&&liteMode===location.search.includes("lite"),null,{timeout:65000})
assert.equal(await ev('liteMode'),process.env.MODE==='3d')
assert.equal(await ev('mode'),'garage')
console.log('Touch, stats, profile, renderer switch OK')
