// Timings include a blocking GPU readback and are for relative checks only.
const check=require('node:assert/strict')
for(const profile of [0,1,2]){
 const report=await ev(`(()=>{
  level=${profile};muted=true;quality=1;model=0;paint=4;garage();start(at(34));snapCam();resize()
  const gl=renderer.getContext(),pixel=new Uint8Array(4),timings=[]
  for(let n=0;n<10;n++){
   const begin=performance.now()
   frame(1/60)
   gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,pixel)
   if(n>=3)timings.push(performance.now()-begin)
  }
  const ms=timings.reduce((a,b)=>a+b)/timings.length
  const {calls,triangles}=renderer.info.render
  return {profile:renderPlan().label,width:gl.drawingBufferWidth,height:gl.drawingBufferHeight,calls,triangles,ms:+ms.toFixed(2),fps:+(1000/ms).toFixed(2),errors:gl.getError()}
 })()`)
 console.log(JSON.stringify(report))
 check.ok(report.calls>0&&report.triangles>0&&report.errors===0)
}
