// SI units. Local axes are forward and right, positive yaw turns right.
// These are tunings for fictional cars, not manufacturer specifications.
const chassis=[
 {mass:1495,inertia:2460,front:.516,cg:.49,mu:1.23,torque:594,driveFront:.22,cdA:.64,roll:12,steer:.56},
 {mass:1370,inertia:2110,front:.485,cg:.44,mu:1.34,torque:513,driveFront:.36,cdA:.68,roll:14,steer:.60},
 {mass:1280,inertia:2040,front:.531,cg:.50,mu:1.12,torque:482,driveFront:0,cdA:.71,roll:11,steer:.66}
]
const ratios=[-3.14,3.32,2.19,1.59,1.23,.99,.82],finalDrive=3.68
const wheelbase=2.76,trackWidth=1.82,gravity=9.81
function initDynamics(q){
 Object.assign(q,{roll:0,pitch:0,rollRate:0,pitchRate:0,ax:0,ay:0,gear:1,rpm:.12,
  revs:900,shift:0,reverseHold:0,rack:0,scrub:0,slip:0,
  wheels:Array.from({length:4},()=>({spin:0,omega:0,steer:0,load:0,alpha:0,kappa:0,fx:0,fy:0}))})
}
function drivetrain(q,c,gas,brake,dt){
 if(brake&&q.v<.25)q.reverseHold+=dt
 else q.reverseHold=0
 const reverse=q.reverseHold>.32||q.v<-.25
 let stop=reverse?gas:brake,throttle=reverse?brake:gas
 if(reverse)q.gear=-1
 else if(q.gear<1)q.gear=1
 const wheels=q.wheels
 let shaft=((wheels[0].omega+wheels[1].omega)*c.driveFront+
   (wheels[2].omega+wheels[3].omega)*(1-c.driveFront))*.5
 if(q.drift>.1)shaft=(wheels[0].omega+wheels[1].omega)*.5
 q.shift=max(0,q.shift-dt)
 const crank=shaft*finalDrive*30/PI
 const rpm=crank*ratios[q.gear<0?0:q.gear]
 if(!reverse&&!q.shift&&q.drift<.1){
  if(rpm>6750&&q.gear<6){q.gear++;q.shift=.135}
  else if(rpm<3140&&q.gear>1&&ratios[q.gear-1]*crank<6300){q.gear--;q.shift=.109}
 }
 const ratio=ratios[q.gear<0?0:q.gear]*finalDrive
 const target=max(900+throttle*1550,shaft*ratio*30/PI)
 q.revs=mix(q.revs,clamp(target,900,7300),1-exp(-dt*15))
 q.rpm=q.revs/7300
 const curve=.64+.36*Math.sin(PI*clamp((q.revs-800)/6800))
 const limiter=1-smooth((q.revs-6900)/400)
 const torque=c.torque*curve*limiter*throttle*(q.shift?.16:1)*(q.boost?1.44:1)
 const coast=throttle||abs(q.v)<2?0:26
 return {drive:(torque-coast)*ratio*.92,stop,throttle}
}
// Optional driver assistance predicts the bend from road samples. All corrections
// pass through the steering rack, engine and brakes, never the vehicle transform.
function driver(q,c,guide,limit,turn,hand,gas,brake){
 const speed=abs(q.v)
 const lock=c.steer/(1+.00245*speed*speed)
 let rack=turn*lock
 const backward=free&&guide.tr&&abs(delta(guide.a-q.a))>PI/2
 const pathSign=backward?-1:1
 const enabled=assist&&q.v>1&&guide.d<(free?limit+1:12)&&abs(delta(guide.a+(backward?PI:0)-q.a))<1.49
 if(enabled){
  const s=guide.s,tr=guide.tr
  const len=clamp(speed*.5,6,30),target=at(s+pathSign*len,0,tr)
  const heading=atan2(target.x-q.x,q.z-target.z)
  const beta=delta(q.dir-q.a)
  const desired=2*speed/len*sin(delta(heading-q.dir))
  const feed=desired*wheelbase/speed
  // Keep countersteer available even while a digital button is held.
  const driftDemand=turn*min(.37,speed*.019)
  const feedback=beta*1.32+(desired-q.yaw)*.31-clamp(q.yaw,-1,1)*smooth((abs(beta)-.09)/.17)*.13
  rack=feed*(1-.7*abs(turn))+feedback+(hand?driftDemand:rack*.89)
  if(abs(beta)>.13)gas*=1-.78*smooth((abs(beta)-.13)/.26)
  if(gas&&speed>10){
   let safe=90
   for(let i=0;i<=7;i++){
    const d=speed*i*.31,u=s+pathSign*d
    const a=at(u,0,tr),b=at(u+pathSign*12,0,tr)
    const k=abs(delta(b.a-a.a))/12
    safe=min(safe,sqrt(c.mu*gravity*.79/max(.0001,k)+2*7*d))
   }
   gas*=clamp((safe-speed)*.8+.19)
   brake=max(brake,clamp((speed-safe)*.21,0,.78))
  }
 }
 return {rack:clamp(rack,-c.steer,c.steer),gas,brake,enabled}
}
function integrateCar(q,c,dt,input){
 if(!q.wheels)initDynamics(q)
 const {guide,turn,hand,limit}=input
 let {gas,brake}=input
 const ctrl=input.pilot||driver(q,c,guide,limit,turn,hand,gas,brake)
 q.rack+=clamp((ctrl.rack-q.rack)*(1-exp(-dt*16)),-dt*3.9,dt*3.9)
 q.steer=mix(q.steer,turn,1-exp(-dt*9))
 const predicted=abs(delta(q.a-q.dir)+q.yaw*.17)
 const pressure=ctrl.enabled?1-smooth((predicted-.23)/.22):1
 q.drift=mix(q.drift,hand?pressure:0,1-exp(-dt*(hand&&pressure>.6?16:24)))
 q.braking=ctrl.brake>.04||hand
 const {drive,stop,throttle}=drivetrain(q,c,ctrl.gas,ctrl.brake,dt)
 const a=q.a,Fx=sin(a),Fz=-cos(a),Rx=-Fz,Rz=Fx
 const relative=delta(q.dir-a)
 const u=q.v*cos(relative),v=q.v*sin(relative)
 const speed=abs(q.v),weight=c.mass*gravity
 const aero=.5*1.225*speed*speed
 const front=clamp(c.front-q.ax*c.cg/(wheelbase*gravity),.15,.85)
 const transfer=clamp(q.ay*c.cg/(trackWidth*gravity),-.43,.43)
 let fwd=0,right=0,moment=0,scrub=0,gravel=0,grade=0
 for(let i=0;i<4;i++){
  const wheel=q.wheels[i],side=i%2?1:-1,fore=i<2
  const x=wheelbase*(fore?1-c.front:-c.front),y=side*trackWidth*.5
  const wx=q.x+Fx*x+Rx*y,wz=q.z+Fz*x+Rz*y
  const ground=near(wx,wz)
  wheel.road=ground.d<(ground.tr===main?7.35:5.85)
  if(!wheel.road)gravel+=.25
  grade+=terrain(wx,wz)*(fore?.5:-.5)/wheelbase
  const load=(weight*(fore?front:1-front)+.38*aero)*( .5-side*transfer)
  const capacity=load*c.mu*(wheel.road?1:.55)*clamp(1-.085*(4*load/weight-1),.83,1.09)
  const steer=fore?Math.atan(Math.tan(q.rack)/(1-y*Math.tan(q.rack)/wheelbase)):0
  const cs=cos(steer),sn=sin(steer)
  const along=u-y*q.yaw,across=v+x*q.yaw
  const long=along*cs+across*sn,lat=across*cs-along*sn
  const denom=max(abs(long),2.4)
  const alpha=atan2(lat,denom)
  // Wheel torque, rolling inertia and a semi-implicit slip stiffness.
  // Limit the impulse needed for no slip rather than flipping a slow wheel.
  const inertia=1.62
  const share=(fore?c.driveFront:1-c.driveFront)*.5
  const braking=stop*(fore?.63:.37)*weight*hzWheel*.78+(fore?0:q.drift*3100)
  const traction=ctrl.enabled?.91-.49*clamp(abs(q.ay)/10):.97
  const engine=clamp(drive*share*(fore?1:1-q.drift),-traction*capacity*hzWheel,traction*capacity*hzWheel)
  let omega=wheel.omega+engine*dt/inertia
  const absBrake=hand&&!fore?braking:min(braking,capacity*hzWheel*.98)
  omega-=clamp(omega,-absBrake*dt/inertia,absBrake*dt/inertia)
  let slip=omega*hzWheel-long
  const stiffness=capacity*16/denom
  const raw=slip*stiffness/(1+dt*stiffness*hzWheel*hzWheel/inertia)
  const lock=fore?0:q.drift
  const lateral=-capacity*Math.tanh(alpha*(fore?10.9:13.6))*(1-.92*lock)
  const peak=capacity*(1-.22*smooth((abs(alpha)-.14)/.62))
  const scale=min(1,peak/max(.01,hypot(raw,lateral)))
  let tx=raw*scale,ty=lateral*scale
  omega-=tx*hzWheel*dt/inertia
  if(lock>.25&&abs(omega)<braking*dt/inertia)omega=0
  const kappa=(omega*hzWheel-long)/denom
  scrub=max(scrub,clamp((abs(alpha)-.075)*2.6),clamp((abs(kappa)-.09)*1.75))
  const fx=tx*cs-ty*sn,fy=tx*sn+ty*cs
  fwd+=fx;right+=fy;moment+=x*fy-y*fx
  wheel.load=load;wheel.alpha=alpha;wheel.kappa=kappa;wheel.fx=tx;wheel.fy=ty
  wheel.omega=omega;wheel.spin=delta(wheel.spin-omega*dt);wheel.steer=steer
 }
 q.scrub=scrub*clamp(speed/8)
 const resistance=(.015+.105*gravel)*weight+aero*c.cdA
 const ax=(fwd-resistance*clamp(u,-1,1))/c.mass-gravity*grade
 const ay=(right-resistance*clamp(v,-1,1))/c.mass
 q.ax=mix(q.ax,ax,1-exp(-dt*10));q.ay=mix(q.ay,ay,1-exp(-dt*10))
 // Damped sprung mass about the roll and pitch axes.
 q.rollRate+=dt*(c.roll*c.roll*(q.ay*.0047-q.roll)-1.35*c.roll*q.rollRate)
 q.pitchRate+=dt*(158*(q.ax*.0034-q.pitch)-16*q.pitchRate)
 q.roll=clamp(q.roll+dt*q.rollRate,-.12,.12);q.pitch=clamp(q.pitch+dt*q.pitchRate,-.09,.09)
 q.yaw+=moment/c.inertia*dt
 q.a=delta(q.a+q.yaw*dt)
 let forward=u+ax*dt,lateral=v+ay*dt
 if(!throttle&&speed<.12&&abs(grade)<.15){forward=lateral=0;q.yaw=0}
 const sign=forward<0?-1:1
 q.v=sign*hypot(forward,lateral)
 q.dir=q.v?delta(a+atan2(sign*lateral,sign*forward)):q.a
 q.x+=(Fx*forward+Rx*lateral)*dt;q.z+=(Fz*forward+Rz*lateral)*dt
}
