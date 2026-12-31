// Local QA harness. Node + Playwright with a Chromium executable.
const {chromium}=require('playwright'),fs=require('fs'),assert=require('node:assert/strict');
(async()=>{
const b=await chromium.launch({executablePath:process.env.CHROME||'/usr/bin/chromium',args:['--disable-dev-shm-usage','--enable-unsafe-swiftshader']})
try{
const page=await b.newPage({viewport:{width:854,height:480},hasTouch:true,...(process.env.MOBILE?{userAgent:'Mozilla/5.0 (Linux; Android 11) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Mobile Safari/537.36'}:{})}),errors=[]
page.on('pageerror',e=>errors.push(e.message+' '+e.stack?.slice(0,200)))
page.on('console',m=>{if(m.type()==='error')errors.push(m.text().slice(0,250))})
await page.route('http://aurora.local/**',r=>r.fulfill({contentType:'text/html',body:fs.readFileSync(process.env.HTML||'dist/Aurora.html')}))
await page.goto('http://aurora.local/game?'+(process.env.MODE||'lite'))
await page.waitForFunction(()=>document.querySelector('#load').hidden,null,{polling:150,timeout:65000})
const ev=s=>page.evaluate(s)
await eval('(async()=>{'+fs.readFileSync(process.argv[2]||__dirname+'/qa.js','utf8')+'})()')
assert.deepEqual(errors,[])
}finally{await b.close()}})().catch(e=>{console.error(e);process.exitCode=1})
