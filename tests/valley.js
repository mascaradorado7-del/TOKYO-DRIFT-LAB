// Run through the shipped HTML, including the GL shaders and offline data.
const check=require('node:assert/strict')
const report=await ev(`(()=>{
 muted=true;level=2;showStats=true;garage();studio=0;elapsed=4;frame(.01)
 const lods=[]
 for(let i=0;i<5;i++){
  const g=gtGeometry(i),count=g.attributes.position.count
  g.computeBoundingBox()
  const size=g.boundingBox.getSize(new V())
  if(size.x<1.9||size.x>2.4||size.z<4.5||size.z>5.1||size.y<1.2||size.y>1.6)throw Error('GT dimensions')
  if(!g.index.array.every(idx=>idx<count)||!g.attributes.position.array.every(Number.isFinite))throw Error('GT indices')
  const wheels=new Set()
  for(let k=0;k<count;k++)if(g.attributes.part.getY(k))wheels.add([Math.sign(g.attributes.position.getX(k)),Math.sign(g.attributes.position.getZ(k))].join())
  if(wheels.size!==4)throw Error('Wheel regions')
  lods.push(g.index.count/3)
 }
 if(!hero.imported||!gtCache[0]||!lens||!blossoms.length)throw Error('Missing 3D content')
 const roads=tracks.map(t=>({meters:round(t.len),minY:min(...t.pts.map(q=>q.y)),slope:max(...t.pts.slice(1).map((q,i)=>abs(q.y-t.pts[i].y)/t.step))}))
 return {lods,roads,blossoms:blossoms.length,region,assets:[...Object.values(sharedGTMaps)].map(t=>t.value.image.naturalWidth)}
})()`)
console.log(report)
check.ok(report.lods.every((n,i)=>i===0||n<report.lods[i-1]))
check.ok(report.roads.every(r=>r.minY>.45&&r.slope<.15))
check.ok(report.assets.every(n=>n===2048))
await shot('garage')
await ev('studio=1.75;frame(.02)')
await shot('front')
await ev('studio=0;start();showStats=false;tipTimer=0;gps(-1)')
for(const [id,s,i,angle,quality] of [['lake',320,0,-1.3,2],['snow',2450,0,0,2],['village',494,1,0,1],['eco',4200,0,0,0],['night',695,1,0,2]]){
 const data=await ev(`(()=>{
 level=${quality};night=${id==='night'};lighting();resize()
 Object.assign(p,at(${s},0,tracks[${i}]));p.dir=p.a;setPose(hero,p,0,true);snapCam();orbit=${angle};frame(.001)
 return [landscape.active,landscape.loads,renderer.info.render.calls,renderer.info.render.triangles,mirrorMix.value,renderer.getContext().getError(),hero.level]
 })()`)
 console.log(id,data)
 check.equal(data[0],[25,49,81][quality])
 check.equal(data[5],0)
 check.equal(data[6],quality?1:2)
 if(id==='lake')check.ok(data[4]>.5)
 await shot(id)
}
const rivals=await ev(`(()=>{
 night=false;garage();prepareRace(festivals[0]);keys.w=true
 for(let i=0;i<120*8;i++)tick(1/120)
 setPose(hero,p,0,true);snapCam();frame(.016);frame(.016)
 const snapshot=JSON.stringify(tape[0].positions.map(v=>v[3].wheels))
 if(!bots.every(b=>b.wheels.length===4&&b.wheels.some(w=>w.omega>1)&&b.v>0))throw Error("rivals")
 if(lens.uniforms.shutter.value<=0)throw Error('motion')
 return [p.v,...bots.map(b=>b.v),snapshot===JSON.stringify(bots.map(b=>b.wheels))]
})()`)
console.log('speeds and alias check',rivals)
check.equal(rivals[6],false)
await shot('race')
check.ok(await ev(`(()=>{
 const snapshot=JSON.stringify(tape[0].positions.map(v=>v[3].wheels))
 rewind();while(rewinding)spool(.034)
 return snapshot===JSON.stringify(bots.map(b=>b.wheels))
})()`))
console.log('Rewind OK')
