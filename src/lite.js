// Low-power overhead camera. Gameplay, physical roads, gates and opponents
// stay identical. Only the rendering backend is replaced.
function makeLite(canvas){
 const g=canvas.getContext('2d',{alpha:false})
 let ratio=1,objects,coast,lanes
 function bake(){
  objects=[...new Set([].concat(...solids.values()))]
  coast=new Path2D()
  for(let i=0;i<=480;i++){
   const a=TAU*i/480
   let r=alpine?1100:410
   if(!alpine)for(let step=64;step>.08;step/=2)r+=terrain(r*cos(a),r*sin(a))>.45?step:-step
   coast.lineTo(r*cos(a),r*sin(a))
  }
  coast.closePath()
  lanes=tracks.map(t=>{
   let path=new Path2D()
   for(let q of t.pts)path.lineTo(q.x,q.z)
   return path
  })
 }
 function box(x,y,w,h,c){g.fillStyle=c;g.fillRect(x,y,w,h)}
 function disc(x,y,r,c){g.fillStyle=c;g.beginPath();g.arc(x,y,r,0,TAU);g.fill()}
 function line(path,w,c){g.strokeStyle=c;g.lineWidth=w;g.stroke(path)}
 function car(o,color,type){
  const c='#'+new T.Color(color).getHexString()
  g.save();g.translate(o.x,o.z);g.rotate(o.a)
  box(-1,-2.08,2.32,4.7,'#0e112580')
  if(night){
   const beam=g.createLinearGradient(0,-2,0,-19)
   beam.addColorStop(0,'#ffffb54f');beam.addColorStop(1,'#ffffc500')
   g.beginPath();g.moveTo(-1,-2);g.lineTo(-6,-19);g.lineTo(6,-19);g.lineTo(1,-2);g.fillStyle=beam;g.fill()
  }
  for(let s of [-1,1]){
   for(let i of [-1.57,1.18])box(.99*s-.13,i,.26,.7,'#0e1429')
   box(1.12*s-.15,-.59,.3,.17,c)
   if(o.boost)box(.65*s-.1,2,.2,2,'#65fdff')
  }
  box(-.93,-2.21,1.86,4.42,c);box(-1,-1.88,2,3.68,c)
  box(-.87,-1.13,1.74,2.55,'#142135');box(-.8,-1.08,1.6,.22,'#415478')
  box(-.73,-.4,1.46,1.19,c)
  box(-.66,-.38,1.32,.13,'#ffffff65')
  if(type===1)box(-.17,-2.2,.34,1.03,'#182239')
  if(type===2)box(-1.1,1.75,2.2,.22,'#131c31')
  for(let s of [-1,1]){
   box(s*.65-.26,-2.19,.52,.17,'#fffada')
   box(s*.61-.29,2.04,.58,.2,o.braking?'#ff757e':'#a40c42')
  }
  box(-.2,2.09,.4,.11,'white')
  g.restore()
 }
 function render(){
  if(!coast)bake()
  const garage=mode==='garage',scale=garage?min(W*.099,H*.16):H/([52,76,38][farCam]+abs(p.v)*.48)
  const range=hypot(W,H)/scale,nearby=o=>abs(o.x-p.x)<range&&abs(o.z-p.z)<range
  g.setTransform(ratio,0,0,ratio,0,0)
  box(0,0,W,H,night?'#132547':'#1b98ae')
  g.translate(garage&&W>H?W*.71:W*.5,garage?(W>H?H*.49:H*.26):H*.69)
  g.scale(scale,scale);g.rotate(garage?-p.a+.58+studio+sin(elapsed*.4)*.1:-camAngle-orbit);g.translate(-p.x,-p.z)
  g.lineJoin='round'
  line(coast,8,night?'#284a68':'#66dfdf')
  g.fillStyle=night?'#1c3c42':'#7fbc72';g.fill(coast)
  line(coast,3,night?'#575270':'#f8c688')
  if(alpine)for(let [x,z,w,h] of lakes){g.beginPath();g.ellipse(x,z,w,h,0,0,TAU);g.fillStyle='#317b9f';g.fill()}
  lanes.forEach((l,i)=>line(l,i?12.7:15.7,night?'#b06e89':'#fff6d7'))
  lanes.forEach((l,i)=>line(l,i?11.7:14.7,night?'#242437':'#45475c'))
  g.setLineDash([5,6]);for(let l of lanes)line(l,.16,'#ffdd7e');g.setLineDash([])
  if(!garage&&free&&roadGuide){
   const l=new Path2D()
   for(const n of roadGuide.nodes.slice(0,30))l.lineTo(n.x,n.z)
   g.setLineDash([2.8,2.1]);line(l,.52,'#ffac39');g.setLineDash([])
  }
  for(let o of objects)if(nearby(o)){
   if(o.w){
    box(o.x-o.w+.9,o.z-o.d+1,o.w*2,o.d*2,'#10132164')
    box(o.x-o.w,o.z-o.d,o.w*2,o.d*2,night?'#414075':'#e1a57a')
    box(o.x-o.w+.4,o.z-o.d+.4,o.w*2-.8,o.d*2-.8,night?'#313055':'#f3d7ac')
    box(o.x-.9,o.z-1,1.8,2,'#797997')
   }else if(o.r<.55){
    disc(o.x+.5,o.z+.8,1.81,'#10142943')
    disc(o.x,o.z,1.73,night?'#0c2831':'#155949')
    disc(o.x-.24,o.z-.26,1.24,night?'#165055':'#28956a')
    disc(o.x-.52,o.z-.68,.55,night?'#267370':'#7fce66')
   }else disc(o.x,o.z,o.r,'#6d7380')
  }
  if(!garage){
   if(free)for(let t of targets)if(!t.found&&nearby(t.p)){
    disc(t.p.x,t.p.z,1.55,'#60fdf969');disc(t.p.x,t.p.z,.87,'#78ffff')
   }
   for(let e of free?festivals:[{p:arches[next%current.checks].p,tone:current.tone}]){
    const q=e.p;if(!nearby(q))continue
    g.save();g.translate(q.x,q.z);g.rotate(q.a)
    box(-8,-.26,16,.52,e.tone);for(let s of [-8,8])disc(s,0,.95,e.tone)
    g.restore()
   }
   if(runners())for(let b of bots)if(!b.done&&nearby(b))car(b,b.mesh.paintMat.color,(b.id+1)%3)
   for(let j=0;j<smokeN;j++)if(smokeLife[j]>0)disc(smokeData[3*j],smokeData[3*j+2],.82,'#e1ebff57')
  }
  car(p,paints[paint],model)
 }
 return {render,setPixelRatio(v){ratio=min(v,1.4)},setSize(w,h){canvas.width=w*ratio;canvas.height=h*ratio}}
}
detail('renderMode',liteMode?'USAR 3D':'MODO LEVE')
$('renderMode').onclick=()=>location.replace(location.pathname+(liteMode?'?3d':'?lite'))
function initialFrame(){garage();frame(0);$('load').hidden=true;console.log('Aurora pronta '+(liteMode?'2D':'3D'));requestAnimationFrame(loop)}
if(liteMode)initialFrame();else Promise.all(resident).then(initialFrame)
