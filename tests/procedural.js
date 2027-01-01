const assert=require('node:assert/strict')
const result=await ev(`(()=>{
 const sizes=[]
 for(let i=0;i<3;i++){
  let ns=[]
  for(let lod=0;lod<=4;lod++){
   let g=sculpt(i,lod),n=g.attributes.position.count
   if(!g.index.array.every(k=>k<n))throw Error("índice")
   if(!g.attributes.position.array.every(Number.isFinite)||!g.attributes.normal.array.every(Number.isFinite))throw Error("vértice")
   if(g!==sculpt(i,lod))throw Error('cache')
   g.computeBoundingBox()
   const dims=g.boundingBox.getSize(new V())
   if(dims.x<1.86||dims.y<1.18||dims.z<4.45) throw Error('dimensão')
   ns.push(g.index.count/3)
  }
  sizes.push(ns)
 }
 for(let i=0;i<3;i++){
  level=i
  let {near,far}=carBands[i]
  if(vehicleLOD(far-2,4)!==4||vehicleLOD(far+2,3)!==3)throw Error('far LOD')
  if(near&&(vehicleLOD(near-1,3)!==3||vehicleLOD(near+1,2)!==2))throw Error('near LOD')
 }
 return sizes
})()`)
console.table(result)
for(const ns of result)assert.ok(ns.every((v,i)=>i===0||ns[i-1]>v))
const state=await ev(`(()=>{
 muted=true;model=2;paint=3;garage();prepareRace(festivals[1])
 keys.w=true;keys[' ']=false
 for(let i=0;i<120*6.95;i++)tick(1/120)
 snapCam()
 keys[' ']=true;keys.d=true
 for(let i=0;i<11;i++) frame(1/24)
 return [smoke.visible,marks.count,renderer.info.render.calls,hero.level,hero.uniforms.wheels.value.toArray(),hero.uniforms.rack.value.toArray(),hero.uniforms.attitude.value.toArray(),p.wheels.map(w=>w.spin),p.wheels.slice(0,2).map(w=>w.steer)]
})()`)
console.log('smoke, marks, draws, LOD, spin, steer',state)
await shot('drift')
assert.ok(state[0]&&state[1]>0&&state[4].some(Boolean)&&state[5].some(Boolean)&&state[6].some(Boolean))
assert.deepEqual(state[4],state[7]);assert.deepEqual(state[5],state[8])
for(const [name,s,tr,night] of [['cidade',.715,0,true],['enseada',.81,0,false],['crista',.65,1,false],['vista',.9,2,true]]){
 await ev(`night=${night};garage();start();Object.assign(p,at(${s}*tracks[${tr}].len,0,tracks[${tr}]));p.dir=p.a;setPose(hero,p,0,true);snapCam();frame(.001);frame(.001)`)
 await shot(name)
}
