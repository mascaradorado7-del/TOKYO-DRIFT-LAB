assert.equal(await ev('mode'), 'garage')
const click=sel=>page.tap(sel)
await click('#cars button:nth-child(3)');await click('#weather button:nth-child(2)')
await click('#paint button:nth-child(8)')
assert.deepEqual(await ev('[model,night,paint]'),[2,true,4])
await click('#play')
await click('#atlas');await click('#eventList button:nth-child(4)');await click('#navigate')
assert.deepEqual(await ev('[mode,navId,roadGuide.distance>0]'),['drive',3,true])
console.log('Tap, garage, navigation OK')
const session=await page.context().newCDPSession(page)
const buttons=await ev("Array.from(document.querySelectorAll('[data-k]')).map(b=>{let r=b.getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2}})")
await session.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[buttons[5],buttons[0],buttons[3]]})
await page.waitForTimeout(220)
assert.equal(await ev("!!(keys.a&&keys.w&&keys[' '])"),true)
await session.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})
await page.waitForTimeout(140)
assert.equal(await ev("!!(keys.a||keys.w||keys[' '])"),false)
await page.keyboard.press('m');await page.keyboard.press('Enter')
assert.deepEqual(await ev('[mode,free,current.id]'),['drive',false,3])
await click('#pause');await click('#roam')
assert.deepEqual(await ev('[mode,free,nearbyEvent.id]'),['drive',true,3])
await click('#join');await page.keyboard.press('Escape')
await click('#exit')
console.log('3-finger inputs, map, event entry and return OK')
let results=await ev(`(()=>{
window.requestAnimationFrame=()=>0;muted=true;night=false;garage()
let tests=[]
for(let e of festivals){
 const isDrift=eventPoints(e)
 model=isDrift?2:1;garage();prepareRace(e);keys.w=true
 let k=0,turn=0,off=0,maxSlip=0
 for(let j=0;j<120*205&&mode==='drive';j++){
  if(isDrift){
   if(time>=1.75+k*1.85){k++;turn=Math.sign(delta(course(p.progress+33).a-p.dir))}
   keys[' ']=k>0&&time<(k-1)*1.85+1.75+(e.id===3?(alpine?.37:.48):.4);keys.a=keys[' ']&&turn<0;keys.d=keys[' ']&&turn>0
  }else{
   let a=course(p.progress),b=course(p.progress+35),c=course(p.progress+77)
   keys.shift=abs(delta(b.a-a.a))<.24&&abs(delta(c.a-b.a))<.31&&p.v>20
  }
  tick(1/120);if(!p.road)off++;maxSlip=Math.max(maxSlip,p.slip)
 }
 frame(.01)
 tests.push([e.id,mode,isDrift?floor(score):rank,round(time*10)/10,gameSave.stars[e.id],next-1,off])
 returnWorld()
}
return tests})()`)
console.table(results)
assert.ok(results.every(v=>v[1]==='finish'&&v[4]===3))
await page.reload()
await page.waitForFunction(()=>document.querySelector('#load').hidden,null,{polling:150,timeout:65000})
assert.equal(await ev('totalStars()'),18)
await click('#paint button:nth-child(9)')
assert.equal(await ev('paint'),8)
console.log('Persistence and rewards OK')
let result=await ev(`(()=>{
 const pad={mapping:'standard',axes:[.65],buttons:Array.from({length:16},()=>({pressed:false,value:0}))}
 navigator.getGamepads=()=>[pad]
 pad.buttons[9].pressed=true;readPad()
 pad.buttons[9].pressed=false;pad.buttons[7].value=.51;readPad()
 for(let i=0;i<72;i++)tick(1/120)
 let speed=p.v,steer=p.steer
 navigator.getGamepads=()=>[];readPad()
 return speed>0&&steer>.2&&steer<.9&&mode==='pause'&&!padState.go
})()`)
assert.ok(result);console.log('Synthetic gamepad OK')
let rollback=await ev(`(()=>{
const status=[]
for(let e of festivals){
 model=2;garage();prepareRace(e);keys.w=true
 for(let j=0;j<120*9;j++)tick(1/120)
 const n=tape[0],before=time
 rewind()
 while(rewinding)spool(.034)
 const capture=p.x===n.car.x&&p.nitro===n.car.nitro&&time===n.time&&score===n.score&&rank===n.rank&&next===n.next
 const grid=!runners()||n.positions.every((q,i)=>q[0]===bots[i].s&&bots[i].lane===q[2])
 rewind()
 status.push(capture&&grid&&before-time>2.9&&!rewinding&&rewindUsed)
}
return status
})()`)
assert.deepEqual(rollback,[true,true,true,true,true,true]);console.log('Single rewind and rivals OK')
