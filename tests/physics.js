// Deterministic input at 120 Hz, running the shipped simulator on the island.
const assert=require('node:assert/strict')
const metrics=await ev(`(()=>{
 muted=true;assist=false
 const out=[]
 for(model=0;model<3;model++){
  const c=chassis[model]
  const reset=()=>{garage();start({...at(-38),a:at(30).a})}
  const advance=(frames,commands)=>{
   keys=commands
   for(let i=0;i<frames;i++){
    tick(1/120)
    if(p.hit||![p.x,p.z,p.v,p.a,p.yaw,p.roll,p.pitch,p.revs].every(Number.isFinite))throw Error('invalid run')
    for(const w of p.wheels){
     const limit=w.load*c.mu*(w.road?1:.55)*clamp(1-.085*(4*w.load/(c.mass*gravity)-1),.83,1.09)
     if(!(w.load>0&&hypot(w.fx,w.fy)<=limit+.001&&Number.isFinite(w.omega)))throw Error('tire force')
    }
   }
  }
  const frontLoad=()=> (p.wheels[0].load+p.wheels[1].load)/(c.mass*gravity)
  reset();advance(120,{})
  const idle=p.v,rest=frontLoad()
  advance(140,{s:true})
  const reverse=p.v,gearR=p.gear
  advance(150,{w:true})
  const forward=p.v
  reset();advance(120,{w:true})
  const launch=frontLoad(),squat=p.pitch
  advance(360,{w:true})
  const gear=p.gear
  advance(52,{s:true})
  const braking=frontLoad(),dive=p.pitch
  reset();advance(200,{w:true});advance(38,{d:true})
  const [fl,fr,rl,rr]=p.wheels
  const bank=p.roll,transfer=fl.load+rl.load-fr.load-rr.load
  const steer=fr.steer-fl.steer,spin=fl.omega-fr.omega
  advance(30,{d:true,' ':true})
  const skid=p.scrub,lock=abs(rl.omega)+abs(rr.omega)
  garage();start(at(0,7.3));advance(2,{w:true})
  const paved=p.wheels.filter(w=>w.road).length
  out.push({car:specs[model].name,idle,reverse,gearR,forward,rest,launch,squat,gear,braking,dive,bank,transfer,steer,spin,skid,lock,paved})
 }
 return out
})()`)
console.table(metrics.map(row=>Object.fromEntries(Object.entries(row).map(([k,v])=>[k,typeof v==='number'?+v.toFixed(4):v]))))
for(const r of metrics){
 assert.ok(r.idle===0&&r.reverse<0&&r.gearR===-1&&r.forward>0&&r.gear>=2)
 assert.ok(r.launch<r.rest&&r.squat>0&&r.braking>r.rest&&r.dive<0)
 assert.ok(r.bank>0&&r.transfer>0&&r.steer>0&&r.spin>0)
 assert.ok(r.skid>.5&&r.lock<1)
 assert.equal(r.paved,2)
}
// A rewound event must resume at the same angular speeds and accumulated spins.
// Also check the 1/120 s integrator cap used by frame() at common refresh rates.
const report=await ev(`(()=>{
 model=2;assist=true;garage();prepareRace(festivals[1]);keys.w=true
 for(let i=0;i<900;i++){keys[' ']=i>870;tick(1/120)}
 const state=q=>JSON.stringify([q.revs,q.gear,q.rollRate,q.pitchRate,q.rack,q.wheels])
 const first=tape[0].car
 if(first.wheels.some((w,i)=>w===p.wheels[i]))throw Error('aliased wheel')
 const saved=state(first)
 rewind();while(rewinding)spool(.034)
 if(state(p)!==saved)throw Error('rewind state mismatch')
 assist=false;model=0
 return [30,60,90,120,144].map(hz=>{
  garage();start({...at(-38),a:at(30).a});keys.w=true
  const n=Math.ceil(120/hz)
  for(let i=0;i<hz*3*n;i++)tick(1/(hz*n))
  return {hz,speed:p.v*3.6,x:p.x,z:p.z,gear:p.gear}
 })
})()`)
console.table(report)
for(const m of report){
 assert.equal(m.gear,report[0].gear)
 assert.ok(Math.abs(m.speed-report[0].speed)<2)
 assert.ok(Math.hypot(m.x-report[0].x,m.z-report[0].z)<1)
}
