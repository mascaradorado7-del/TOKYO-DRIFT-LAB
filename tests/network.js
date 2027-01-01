// Quantify the two maps from their playable road samples.
const check=require('node:assert/strict')
const report=await ev(`(()=>{
 const paths=[]
 for(const src of festivals)for(const dst of festivals){
  const route=pathTo(src.p,dst.p)
  if(!Number.isFinite(route.distance))throw Error('unreachable event')
  for(let i=1;i<route.nodes.length;i++){
   const a=route.nodes[i-1],b=route.nodes[i]
   if(hypot(a.x-b.x,a.z-b.z)>11)throw Error('disconnected graph')
  }
  paths.push(route.distance)
 }
 const lengths=tracks.map(t=>t.len)
 let samples=0,blocked=0,underwater=0
 for(const t of tracks)for(const q of t.pts){
  samples++
  if(q.y<.45)underwater++
  if(nearby(solids,q.x,q.z).some(o=>hypot(q.x-o.x,q.z-o.z)<o.r+1.35))blocked++
 }
 return {region,lengths,total:lengths.reduce((a,b)=>a+b),routes:paths.length,samples,blocked,underwater}
})()`)
console.log(JSON.stringify(report))
check.equal(report.routes,36)
check.equal(report.blocked+report.underwater,0)
