const {chromium}=require('playwright'),fs=require('fs')
;(async()=>{
const b=await chromium.launch({executablePath:process.env.CHROME||'/usr/bin/chromium',args:['--disable-dev-shm-usage','--enable-unsafe-swiftshader']})
try{
 const page=await b.newPage({viewport:{width:Number(process.env.W||800),height:Number(process.env.H||450)}})
 page.on('pageerror',()=>{process.exitCode=1})
 page.on('console',m=>{if(m.type()==='error')process.exitCode=1})
 page.on('pageerror',e=>console.error(e.message,e.stack.slice(0,210)))
 page.on('console',m=>{if(m.type()==='log'||m.type()==='error')console.log(m.text().slice(0,600))})
 await page.route('http://aurora.local/**',r=>r.fulfill({contentType:'text/html',body:fs.readFileSync(process.env.HTML||'dist/Aurora.html')}))
 await page.addInitScript(()=>{window.requestAnimationFrame=()=>0})
 await page.goto('http://aurora.local/game?'+(process.env.MODE||'3d'))
 await page.waitForFunction(()=>document.querySelector('#load').hidden,null,{polling:200,timeout:70000})
 const ev=s=>page.evaluate(s), prefix=process.env.OUT||'base'
 const shot=async id=>page.screenshot({path:prefix+id+'.jpg',type:'jpeg',quality:94})
 if(process.env.SETUP)await ev(process.env.SETUP)
 if(process.env.VIEWS){await eval('(async()=>{'+fs.readFileSync(process.env.VIEWS,'utf8')+'})()');return}
 await ev("muted=true;elapsed=4;garage();frame(0)")
 await shot('garage')
 await ev('launch();frame(.05)');await shot('coast')
 for(let [event,seconds] of [[1,7],[0,10],[4,12]]){
 console.log(await ev(`(()=>{
 night=${event}===4;model=${event}===1?2:1;paint=model;garage();prepareRace(festivals[${event}]);keys.w=true
 for(let i=0;i<120*${seconds};i++)tick(1/120)
 setPose(hero,p,0,true);snapCam();frame(.05);frame(.05)
 const gl=renderer.getContext()
 const sync=new Uint8Array(4),times=[],calls=[],tris=[]
 for(let i=0;i<18;i++){
  let t=performance.now()
  frame(1/30);gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,sync)
  if(i>2){times.push(performance.now()-t);calls.push(renderer.info.render.calls);tris.push(renderer.info.render.triangles)}
 }
 const avg=arr=>arr.reduce((s,v)=>s+v,0)/arr.length
 return {event:${event},w:gl.drawingBufferWidth,h:gl.drawingBufferHeight,calls:round(avg(calls)),tri:round(avg(tris)),fps:1000/avg(times),ms:avg(times),worst:max(...times)}
 })()`))
 await shot('e'+event)
 }
}finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
