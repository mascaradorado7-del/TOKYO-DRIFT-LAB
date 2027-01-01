// Open the standalone file with the network disabled, including map reload.
const {chromium}=require('playwright'),assert=require('node:assert/strict')
const {pathToFileURL}=require('node:url')
;(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME||'/usr/bin/chromium',args:['--enable-unsafe-swiftshader','--disable-dev-shm-usage']})
 try{
  const page=await b.newPage({viewport:{width:800,height:450},offline:true,hasTouch:true})
  const errors=[]
  page.on('pageerror',e=>errors.push(e.message))
  page.on('console',m=>{if(m.type()==='error')errors.push(m.text().slice(0,250))})
  await page.addInitScript(()=>{window.requestAnimationFrame=()=>0})
  await page.goto(pathToFileURL(process.env.HTML||'dist/Aurora.html').href)
  const ready=async name=>page.waitForFunction(k=>document.querySelector('#load')?.hidden&&document.querySelector('#destination').textContent.startsWith(k),name,{polling:200,timeout:80000})
  await ready('VALE')
  assert.ok(await page.evaluate('!liteMode&&hero.imported&&hero.level===0'))
  await page.evaluate("gameSave.stars[0]=3;storeGame();$('destination').click()")
  await ready('ILHA')
  assert.ok(await page.evaluate('!liteMode&&totalStars()===0'))
  await page.evaluate("$('destination').click()")
  await ready('VALE')
  assert.ok(await page.evaluate('totalStars()===3'))
  await page.evaluate("muted=true;$('play').click();keys.w=true;for(let j=0;j<240;j++)tick(1/120);frame(.016)")
  assert.ok(await page.evaluate('p.v>0&&mode==="drive"&&renderer.getContext().getError()===0'))
  assert.deepEqual(errors,[])
  console.log('Standalone file offline: WebGL, both regions, save and acceleration OK')
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
