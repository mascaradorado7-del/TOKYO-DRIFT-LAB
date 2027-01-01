// Fixed viewpoint across builds: no throttle, camera travel or moving rivals.
const assert=require('node:assert/strict')
for(const name of ['garage','road','night']){
 const data=await ev(`(()=>{
  muted=true;model=0;paint=0;night=${name==='night'};level=2
  garage();resize();elapsed=3.4;studio=-.12
  if(${name!=='garage'}){start(at(34));snapCam()}
  const gl=renderer.getContext(),pixel=new Uint8Array(4),times=[]
  for(let i=0;i<14;i++){
   const t=performance.now()
   frame(0)
   gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,pixel)
   if(i>=4)times.push(performance.now()-t)
  }
  const {calls,triangles}=renderer.info.render
  const ms=times.reduce((x,y)=>x+y,0)/times.length
  return {width:gl.drawingBufferWidth,height:gl.drawingBufferHeight,calls,triangles,ms:+ms.toFixed(2),fps:+(1000/ms).toFixed(2),error:gl.getError()}
 })()`)
 console.log(name,JSON.stringify(data))
 assert.equal(data.error,0)
 assert.ok(data.calls>0&&data.triangles>0)
 await shot(name)
}
