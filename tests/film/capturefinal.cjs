const {chromium}=require('playwright'),fs=require('fs')
;(async()=>{
let b=await chromium.launch({executablePath:'/usr/bin/chromium',args:['--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
try{
let page=await b.newPage({viewport:{width:960,height:540}})
page.on('pageerror',e=>console.error(e.message))
await page.addInitScript(()=>{window.requestAnimationFrame=()=>0})
await page.route('http://aurora.local/**',r=>r.fulfill({contentType:'text/html',body:fs.readFileSync('../../dist/Aurora.html')}));await page.goto('http://aurora.local/Aurora.html')
await page.waitForFunction(()=>document.getElementById('load').hidden,null,{polling:100,timeout:75000})
await page.evaluate('window.requestAnimationFrame=()=>0;muted=true;resize();garage();frame(0)')
await page.waitForTimeout(700)
const steps=fs.readFileSync('movie-steps','utf8')
for(let i=0;i<384;i++){
 let info=await page.evaluate(`(()=>{let n=${i}
 ${steps}
 frame(1/24);return [mode,round(p.v*3.6),round((p.slip||0)*57),floor(streak+score)]})()`)
 const buf=await page.screenshot({type:'jpeg',quality:95,timeout:30000})
 fs.writeFileSync('finalmovie/'+String(i).padStart(3,'0')+'.jpg',buf)
 if(i%24===0)console.log(i,new Date().toISOString(),...info)
}
}finally{await b.close()}})()
