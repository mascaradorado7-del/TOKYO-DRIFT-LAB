const {chromium}=require('playwright'),fs=require('fs');
(async()=>{
let b=await chromium.launch({executablePath:'/usr/bin/chromium',args:['--no-sandbox','--enable-unsafe-swiftshader']})
try{
let page=await b.newPage({viewport:{width:400,height:226}})
page.on('pageerror',e=>console.log(e.message))
let txt=fs.readFileSync('../../dist/Aurora.html','utf8')
let head=txt.lastIndexOf('<script>')
let app=txt.slice(head).replace('new (window.AudioContext||window.webkitAudioContext)()','new OfflineAudioContext(1,Math.ceil(44100*288/24),44100)').replaceAll('ac.currentTime','window.timeline').replace('ac.resume().catch(()=>{})','').replaceAll('requestAnimationFrame(loop)','')
await page.setContent(txt.slice(0,head)+app)
await page.waitForFunction(()=>document.getElementById('load').hidden,null,{polling:100,timeout:75000})
let sim=fs.readFileSync('movie-steps','utf8')
const pcm=await page.evaluate(`(async()=>{
 timeline=0;audio()
 for(let n=0;n<288;n++){
 timeline=n/24
 ${sim}
 if(mode==='drive'){for(let j=0;j<5;j++)tick(1/120)}else elapsed+=1/24
 sound()
 }
 mixBus.gain.setTargetAtTime(0,11.75,.025)
 let arr=(await ac.startRendering()).getChannelData(0),s=new Int16Array(arr.length)
 for(let j=0;j<s.length;j++)s[j]=Math.max(-32767,Math.min(32767,arr[j]*76000))
 let a=new Uint8Array(s.buffer),text=''
 for(let k=0;k<a.length;k+=4096)text+=String.fromCharCode(...a.slice(k,k+4096))
 return btoa(text)})()`)
fs.writeFileSync('final.pcm',Buffer.from(pcm,'base64'))
}finally{await b.close()}})()
