// Coastal landmarks, city blocks, pine forests and roadside furniture.
// Preserve the original seeded layout while replacing the old silhouettes.
for(let i=0;i<74*7;i++)rand()
if(!liteMode)mountains()
const stem=palmStem(),bark=mat(0xffffff,{vertexColors:true})
function palm(x,z,f=1){
 if(alpine)return cherry(x,z,f)
 let y=terrain(x,z),h=f*rand(5,8),lean=rand(-.14,.14)
 obstacle(x,z,.28);shade(x,z,h,.48,"palm")
 inst(stem,0x735040,x,y+h/2-.12,z,.144*f,h+.4,.144*f,0,0,lean,bark)
 let tx=x-h*sin(lean)
 if(!liteMode)placement(palms,tx,y+h-.08,z,f,f,f,sample(0,TAU))
 for(let j=0;j<40;j++)rand()
}
function pine(x,z){
 let y=terrain(x,z),h=rand(5,15)
 obstacle(x,z,.48);shade(x,z,h,.71,"tree")
 inst(cyl,0x42333a,x,y+h*.11,z,.19,h*.32,.19)
 if(!liteMode)placement(firs,x,y-.16,z,h*.61,h,h*.61,sample(0,PI))
 rand();rand();rand()
}
function tower(x,z,w,h,d){
 let y=terrain(x,z)-1
 obstacle(x,z,hypot(w,d)*.5,w*.5,d*.5);shade(x,z,h,w)
 let c=pick([0x7087a0,0xeca479,0x516e8d,0x998b94,0xe8c8a5,0x9087a8])
 if(h>22)blockers.push({x,z,w:w*.5,d:d*.5,bottom:y-3,top:y+h-1})
 if(!liteMode)placement(towers,x,y+h*.5-2,z,w,h+4,d,0,0,0,c)
 if(!liteMode){
  placement(roofParts,x,y+h,z,w+1,.64,d+1,0,0,0,0xfbe2c8)
  placement(roofParts,x,y+h+.9,z,w*.46,2,d*.5,0,0,0,0x57708a)
 }
 for(let j=3;j<h-1;j+=3.7){
 // Preserve the draw sequence of the v3.1 city layout.
 rand()
 for(let s of [-1,1]){
  if(rand()<.57){rand();rand()}
  if(rand()<.45)rand()
 }}
 if(h>34)block(pick([0xff4971,0x80efff,0xffb550]),x,y+h-1,z,w+.35,.48,d+.35,0,0,0,windowMat)
}
for(let i=0;i<11;i++)for(let j=0;j<8;j++){
 let x=-364+i*23,z=-113+j*23
 if((!alpine||z>15)&&near(x,z).d>21&&terrain(x,z)>4&&rand()<.85)tower(x,z,rand(11,18),rand(13,74),rand(11,18))
}
for(let j=0;j<72;j++){
 let x=rand(114,337),z=rand(-211,7)
 if((!alpine||terrain(x,z)<36)&&near(x,z).d>19&&terrain(x,z)>4&&!nearby(solids,x,z).some(o=>hypot(o.x-x,o.z-z)<19))tower(x,z,rand(8,16),rand(6,14),rand(9,15))
}
const pebble=new T.IcosahedronGeometry(1,1)
if(!liteMode){
 const a=pebble.attributes.position
 for(let i=0;i<a.count;i++){
 let x=a.getX(i),y=a.getY(i),z=a.getZ(i),k=1+.11*cos(13*x+8*z)*cos(y*6)
 a.setXYZ(i,x*k,min(.66,y)*k,z*k)
 }
 pebble.computeVertexNormals()
}
for(let j=0;j<(alpine?4000:1250);j++){
 let x=rand(-440,440)*(alpine?2:1),z=rand(-386,386)*(alpine?2:1),y=terrain(x,z)
 if(y<.86||near(x,z).d<13||nearby(solids,x,z).some(o=>hypot(o.x-x,o.z-z)<o.r+3))continue
 if(y<3.2){inst(pebble,0xc38469,x,y-.5,z,rand(1,4),rand(1,3),rand(1,3),rand());obstacle(x,z,1.4)}
 else if(alpine?y<83&&rand()<.88:y>10||z< -150)pine(x,z)
 else if(y<42&&rand()<.29)palm(x,z,rand(.7,1.6))
 else if(!liteMode)placement(bushes,x,y-.34,z,4,2.4,4,sample(0,PI))
}
for(let s=0;s<L;s+=22){
 let p=at(s,rand(11.7,14.5))
 if(p.y>1.5&&near(p.x,p.z).d>10&&(p.z>145||p.x>330))palm(p.x,p.z,rand(.8,1.36))
}
const hull=new T.SphereGeometry(1,10,6)
const hullP=hull.attributes.position
for(let j=0;j<hullP.count;j++)hullP.setY(j,min(.33,hullP.getY(j)))
hull.computeVertexNormals()
const cloth=new T.PlaneGeometry(1,1,4,6)
const sailP=cloth.attributes.position
for(let j=0;j<sailP.count;j++){
 const x=sailP.getX(j)+.5,y=sailP.getY(j)+.5
 sailP.setXYZ(j,(1-y)*x,y,sin(PI*x)*.32*(1-y))
}
cloth.computeVertexNormals()
const sailCloth=mat(0xffffff,{side:T.DoubleSide})
if(alpine){
 for(let t of tracks)for(let s=4;s<t.len;s+=17){
  const p=at(s,rand(11,15)*(rand()<.5?-1:1),t)
  if(p.y<47&&sin(s*.014)>-.41)cherry(p.x,p.z,rand(.74,1.31))
 }
 drawOrchard()
}
for(let j=0;j<46;j++){
 let a=rand(0,TAU),x=520*cos(a),z=475*sin(a),r=rand(.65,1.66)
 if(alpine){x=208+rand(-96,96);z=466+rand(-60,60);if(j>6)continue}
 inst(hull,0x403343,x,.28,z,4.3*r,.85*r,1.6*r)
 block(0x534446,x,4*r,z,.1,9*r,.1)
 const sail=pick([0xfff0d2,0xfcb25e,0xff7851])
 inst(cloth,sail,x+.12*r,1.17*r,z,3.32*r,7.19*r,1,0,0,0,sailCloth)
 inst(cloth,0xffeed8,x-.18*r,1.1*r,z,-2.95*r,5.76*r,1,0,0,-.077,sailCloth)
 block(0xeee5c4,x,.28+.29*r,z,6.1*r,.29*r,1.62*r)
}
function lighthouse(x,z){
 let y=terrain(x,z)
 obstacle(x,z,4)
 for(let i=0;i<7;i++)inst(cyl,i%2?0xe84143:0xfff4ce,x,y+1.9+i*3.8,z,4.2-i*.28,3.86,4.2-i*.28)
 for(let k=0;k<16;k++){
  let a=k*TAU/16,dx=cos(a),dz=sin(a)
  block(0x2a2832,x+3.55*dx,y+27.8,z+3.55*dz,.075,1.22,.075)
  block(0x2a2832,x+3.55*dx,y+28.42,z+3.55*dz,.082,.065,1.47,-a)
  if(k%2===0)block(0x212132,x+2.02*dx,y+29,z+2.02*dz,.18,3.65,.18)
 }
 for(let k=0;k<6;k++)block(0x202132,x,y+2.1+k*3.81,z+4.22-.28*k,.6,1.24,.15)
 inst(cyl,0x272238,x,y+27,z,3.8,.7,3.8)
 inst(cyl,0xfff69a,x,y+29,z,2,3.6,2,0,0,0,bright)
 inst(cone,0xdb3746,x,y+32,z,3.8,3,3.8)
}
if(!alpine){lighthouse(332,220);lighthouse(-163,-346)}
for(let j=0;j<8;j++){
 let x=-170+j*42,z=-218+28*cos(j),y=terrain(x,z)
 if(near(x,z).d<17)continue
 inst(cyl,0xffeee1,x,y+15,z,.68,31,.68);obstacle(x,z,.8)
 for(let i=0;i<3;i++){
 let a=i*TAU/3+j
 block(0xe2f2ff,x+6*sin(a),y+30+6*cos(a),z+.8,1.4,13,.38,0,0,-a)
 }}
const lamps=[]
for(let s=9;s<L;s+=39){
 let p=at(s,-9.35),a=p.a
 if(near(p.x,p.z).d<8)continue
 obstacle(p.x,p.z,.14);shade(p.x,p.z,7.5,.31)
 inst(cyl,0x222a43,p.x,p.y+3.7,p.z,.107,7.7,.107)
 block(0x253757,p.x+1.3*cos(a),p.y+7.45,p.z+1.3*sin(a),3,.17,.26,-a)
 let x=p.x+2.35*cos(a),z=p.z+2.35*sin(a)
 block(0xfff6c2,x,p.y+7.32,z,1.1,.165,.46,-a,0,0,bright)
 lamps.push({x,z,y:p.y+7.28})
}
for(let s=2;s<L;s+=7){
 let a=at(s),b=at(s+9),bend=delta(b.a-a.a),side=-Math.sign(bend)
 if(abs(bend)>.089){
 let p=at(s,side*8.85)
 if(near(p.x,p.z).d<8)continue
 const y=p.y+1.86
 block(0x181c38,p.x,y,p.z,1.63,1.47,.17,-p.a)
 block(0x323240,p.x,p.y+.48,p.z,.11,1.66,.15,-p.a)
 for(let k of [-1,1])block(0xe4ff4d,p.x-.11*sin(p.a),y+k*.3,p.z+.11*cos(p.a),1.05,.37,.14,-p.a,0,k*side*.68,bright)
 }
}
brush.globalCompositeOperation='lighter'
if(!liteMode)for(let o of lamps){
 let a=brush.createRadialGradient(o.x,o.z,.5,o.x,o.z,11)
 a.addColorStop(0,'#00cf00');a.addColorStop(.45,'#004300');a.addColorStop(1,'#000000')
 brush.fillStyle=a;brush.fillRect(o.x-11,o.z-11,22,22)
}
atlas.value.needsUpdate=true
flush()
if(!liteMode){crown();grove();facades();scatter(cube,flat,roofParts,[136,214,306])}
function canvasTex(w,h,fn){
 if(liteMode)return new T.Texture()
 let c=document.createElement('canvas');c.width=w;c.height=h;fn(c.getContext('2d'),w,h)
 let tex=new T.CanvasTexture(c);tex.colorSpace=T.SRGBColorSpace;return tex
}
const halo=canvasTex(128,128,(g,w,h)=>{let a=g.createRadialGradient(64,64,0,64,64,64);a.addColorStop(0,'#fff');a.addColorStop(.14,'#ffffff97');a.addColorStop(.4,'#ffffff32');a.addColorStop(1,'#fff0');g.fillStyle=a;g.fillRect(0,0,128,128)})
const lampGeo=new T.BufferGeometry().setFromPoints(lamps.map(p=>new V(p.x,p.y,p.z)))
const halos=new T.Points(lampGeo,new T.PointsMaterial({size:6,color:0xffdd81,map:halo,transparent:true,depthWrite:false,blending:T.AdditiveBlending}));world.add(halos)
function lighting(){
 skyU.dark.value=night?1:0;hemi.color.set(night?0x9aabff:0xfff1fa);hemi.intensity=night?1.1:1.68;sun.intensity=night?.72:2.05;sun.color.set(night?0xa2b6ff:0xffdda6)
 world.fog.color.set(night?0x463669:0xf4ad95);world.fog.density=night?.00325:.0023;windowMat.color.set(night?0xffffff:0x86746e)
 halos.material.opacity=night?.98:.24
}
const archMap=canvasTex(1024,128,(g,w,h)=>{
 g.fillStyle='#151932';g.fillRect(0,0,w,h);g.fillStyle='#e4ff53';g.font='italic 1000 85px Arial';g.textAlign='center';g.fillText('SERRA III',512,95)
 for(let s of [0,744])for(let j=0;j<3;j++)for(let i=0;i<6;i++)if((i+j)%2===0)g.fillRect(s+i*47,j*43,47,43)
})
function mergeGate(o,bar){
 let glow=[]
 for(let m of o.children.slice()){
 if(m.material!==bar)continue
 m.updateMatrix()
 const v=new V()
 for(let n of m.geometry.index.array){
  v.fromBufferAttribute(m.geometry.attributes.position,n).applyMatrix4(m.matrix)
  glow.push(v.x,v.y,v.z)
 }
 o.remove(m)
 }
 let g=new T.BufferGeometry()
 g.setAttribute('position',new T.Float32BufferAttribute(glow,3))
 add(g,bar,0,0,0,o)
}
function gate(s,i){
 let p=at(s),o=new T.Group();o.position.set(p.x,p.y,p.z);o.rotation.y=-p.a;world.add(o)
 const bar=unlit(0xe5ff4f),steel=mat(0x26303e)
 if(liteMode)return {o,bar,p}
 for(let side of [-1,1]){
  add(cube,steel,side*8.82,.34,0,o).scale.set(1.18,3.45,1.36)
  add(cube,bar,side*8.82,1.83,0,o).scale.set(1.204,.127,1.383)
  for(let x of [8.47,9.17]){
   add(cube,steel,side*x,4.7,0,o).scale.set(.151,5.42,.52)
  }
  for(let k=0;k<7;k++){
   const beam=add(cube,steel,side*8.82,2.27+.74*k,0,o)
   beam.scale.set(.113,1.06,.328);beam.rotation.z=(k%2?1:-1)*.757*side
  }
  add(cube,bar,side*8.33,3.1,0,o).scale.set(.161,8.3,.47)
  for(let k of [-1,1])add(cube,bar,side*8.84,1.16+.37*k,.699,o).scale.set(.82,.126,.03)
 }
 if(i===0)add(cube,unlit(0xffffff,{map:archMap}),0,7,0,o).scale.set(18.63,2.15,.74)
 else{
  for(let k of [-1,1])add(cube,steel,0,7.1+.36*k,0,o).scale.set(18.58,.12,.65)
  for(let k=0;k<26;k++){
   const b=add(cube,steel,(k-12.5)*.7,7.1,0,o)
   b.scale.set(.103,1.004,.33);b.rotation.z=k%2?.776:-.776
  }
 }
 add(cube,bar,0,i===0?5.85:6.6,0,o).scale.set(17.5,.134,.66)
 if(i===0){
 const finish=[unlit(0xffffff),unlit(0x181831)]
 for(let j=0;j<20;j++)for(let k=0;k<2;k++){
 let x=-6.65+j*.7,h=at(s,x).y-p.y+.208;
 add(cube,finish[(j+k)%2],x,h,k*.7,o).scale.set(.71,.045,.7)}
 for(let m of finish)mergeGate(o,m)
 }
 // Single beam mesh for all glowing pieces, one for the frame.
 mergeGate(o,bar);mergeGate(o,steel)
 return {o,bar,p}
}
const arches=Array.from({length:gates},(_,i)=>gate(i*spacing,i))
const targets=[[0,.15],[0,.48],[0,.76],[1,.31],[1,.76],[2,.24],[2,.74]].map(([i,f])=>{
 let p=at(tracks[i].len*f,0,tracks[i]),o=new T.Group();o.position.set(p.x,p.y+2.8,p.z);world.add(o)
 add(new T.TorusGeometry(2.35,.13,6,32),unlit(0x54ffed),0,0,0,o)
 add(new T.OctahedronGeometry(1.14),unlit(0xffec53,{wireframe:true}),0,0,0,o)
 return {p,o,found:false}
})
// Aerostats above the bay.
const balloons=[]
for(let i=0;i<6;i++){
 let envelope=new T.SphereGeometry(1,32,15),col=[],attr=envelope.attributes.position
 for(let j=0;j<attr.count;j++){
 let y=attr.getY(j),x=attr.getX(j),z=attr.getZ(j),f=(1+.33*y)*(j%2===0?.979:1.02)
 attr.setXYZ(j,x*f,1.22*y,z*f)
 let c=new Color((floor(j/33)===7||floor(j/33)===8)?0xffedc4:([0xff5f48,0x11b5bd,0xf58b34,0xb148bd,0x2e8aef,0xffcf45][i]))
 if(j%2===0)c.multiplyScalar(.57)
 col.push(c.r,c.g,c.b)
 }
 envelope.computeVertexNormals();envelope.setAttribute('color',new T.Float32BufferAttribute(col,3))
 const balloon=new T.Group();world.add(balloon)
 add(envelope,mat(0xffffff,{vertexColors:true,flatShading:false}),0,0,0,balloon)
 add(cyl,mat(0x452839),0,-1.36,0,balloon).scale.set(.15,.25,.15)
 add(cyl,unlit(0xffb654),0,-1.19,0,balloon).scale.set(.08,.17,.08)
 const [x,y,z,s]=[[258,52,402,10],[325,84,438,13],[79,46,528,8],[-281,72,328,10],[-405,63,-128,11],[320,67,-241,10]][i]
 const lift=alpine?max(y,terrain(x,z)+65):y;balloon.scale.setScalar(s);balloon.position.set(x,lift,z);balloons.push({balloon,y:lift})
}
// Direction signs help distinguish streets from the circuit.
const districts=alpine?['LAGO DE VIDRO','PORTAL LESTE','SERRA AZUL','NORDESTE','LAGO NORTE','VILA DA NEVE','PICO BRANCO']:['PRAIA DO SOL','FAROL LESTE','PORTO AZUL','VENTANIA','ALTO DA SERRA','VILA AURORA','ENSEADA']
function area(s){return districts[floor(wrap(s,L)/L*districts.length)]}
for(let i=0;i<7;i++){
 let q=at(73+i*L/7,-10)
 if(near(q.x,q.z).d<8)continue
 let tex=canvasTex(512,128,(g,w,h)=>{
 g.fillStyle='#113a4b';g.fillRect(0,0,w,h)
 g.strokeStyle='#f4f7df';g.lineWidth=6;g.strokeRect(5,5,w-10,h-10)
 g.font='bold 25px Arial';g.fillStyle='#89fadd';g.fillText(region+'  /  0'+(i+1),21,40)
 g.fillStyle='#ffffff';g.font='bold 46px Arial';g.fillText(districts[i],20,100,434)
 })
 let sign=add(cube,unlit(0xffffff,{map:tex}),q.x,q.y+3.45,q.z);sign.scale.set(5.68,1.42,.12);sign.rotation.y=-q.a+.21
 let post=add(cyl,detailPole(),q.x,q.y+1.35,q.z);post.scale.set(.09,3.12,.09)
}
function detailPole(){return mat(0x34424e)}
