const assert=require('node:assert/strict')
await ev("elapsed=1.5;muted=true;garage();frame(0)")
await shot('start')
for(let [w,h] of [[640,320],[360,740],[1280,720]]){
 await page.setViewportSize({width:w,height:h})
 await ev("resize();frame(.04)")
 await shot('garage'+w)
 const outside=await ev("Array.from(document.querySelectorAll('button')).filter(b=>b.offsetWidth).filter(b=>{const r=b.getBoundingClientRect();return r.left<0||r.top<0||r.right>W||r.bottom>H}).map(b=>b.textContent)")
 console.log(w,h,outside)
 assert.deepEqual(outside,[])
}
await page.mouse.move(960,404);await page.mouse.down();await page.mouse.move(1360,400);await page.mouse.up()
await ev('frame(.01)')
await shot('rotated')
assert.ok(await ev('studio>1.1'))
for(let q of [0,1,2]){
 await ev("$('quality').click();frame(.01)")
 assert.equal(await ev('level'),q)
}
console.log(await ev(`[Array.from(cacheCar.keys()),[0,1,2,3].map(i=>sculpt(0,i).index.count/3),palms.length,firs.length,towers.length,verge.length]`))
