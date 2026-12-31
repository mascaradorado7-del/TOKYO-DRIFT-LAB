// VIEWS script for bench.cjs. Hash the actual spatial data, then replay a
// deterministic keyboard timeline with five AI cars in each race that has AI.
const crypto=require('node:crypto')
const hash=s=>crypto.createHash('sha256').update(s).digest('hex')
console.log('terrain + roads',hash(await ev('JSON.stringify(tracks.map(t=>t.pts.map(p=>[p.x,p.y,p.z,p.a,p.s])))')))
console.log('solids',hash(await ev('JSON.stringify([...new Set([...solids.values()].flat())])')))
for(let i=0;i<6;i++){
 let replay=await ev(`(()=>{
  muted=true;model=${i}%3;garage();prepareRace(festivals[${i}])
  let record=[]
  for(let j=0;j<120*15&&mode==='drive';j++){
   keys.w=j<1330||j>1460;keys.s=!keys.w
   keys.a=j>=530&&j<581;keys.d=j>=585&&j<636
   keys[' ']=j>=535&&j<563;keys.shift=j>=1100&&j<1310
   tick(1/120)
   if(j%5===0)record.push([p.x,p.z,p.a,p.v,p.dir,p.slip,p.gear,p.nitro,p.progress,score,next,rank,runners()?bots.map(b=>[b.x,b.z,b.v]):[]])
  }
  return JSON.stringify(record)
 })()`)
 console.log('event '+i,hash(replay))
}
