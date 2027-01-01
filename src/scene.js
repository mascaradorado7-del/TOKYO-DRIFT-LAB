// Closed coast road and two intersecting mountain roads. Distances in metres.
const lakes=[[208,466,228,157],[-406,-310,196,162]]
const summits=[[-392,301,212,152,176],[393,-256,158,148,139],[165,-406,86,93,69],[-188,181,77,95,75]]
function valley(x,z){
 const r=hypot(x/940,z/802)
 let h=8+2.1*cos(z*.014)+1.8*sin(x*.013+z*.01)+1.1*cos(x*.017-z*.023)
 h+=19*smooth((-z-36)/500)+11*smooth((-x-127)/460)
 for(const [cx,cz,w,d,peak] of summits){
  const q=1-hypot((x-cx)/w,(z-cz)/d)
  if(q>0)h+=peak*q*q*(2-q)*(1+.116*sin(x*.09+z*.064)+.063*cos(z*.114-x*.04))
 }
 for(const [cx,cz,w,d] of lakes){
  const q=hypot((x-cx)/w,(z-cz)/d)
  if(q<1.33)h=mix(-5,h,smooth((q-.8)/.53))
 }
 const ridge=smooth((r-.96)/.45)
 h+=ridge*(85+25*cos(x*.022+z*.017)+23*sin(z*.039-x*.018)+18*sin(x*.084+z*.05)+9*cos(z*.133+x*.071)+6*sin(x*.277-z*.127))
 return h
}
function terrain(x,z){
 if(alpine)return valley(x,z)
 let r=hypot(x/463,z/395)+.025*sin(x*.024+z*.01)+.017*sin(z*.041)
 let h=5.9+1.25*sin(x*.022+z*.009)+.86*cos(z*.028-x*.01)
 h+=smooth((.88-r)/.41)*(14+9*sin(x*.017)*cos(z*.016)+5*cos(z*.03)+4*sin(x*.04+z*.014))
 h+=28*exp(-(((x+187)/68)**2+((z+130)/66)**2))+23*exp(-(((x-155)/75)**2+((z-129)/64)**2))
 return h-16*smooth((r-.926)/.145)
}
const tracks=[];
function route(points,loop){
 const curve=new T.CatmullRomCurve3(points.map(p=>new V(p[0],0,p[1])),loop,'centripetal')
 curve.arcLengthDivisions=2200
 const len=curve.getLength(),n=Math.ceil(len/2.1),step=len/n,pts=[]
 for(let i=0;i<=n;i++){
  let p=curve.getPointAt(i/n),v=curve.getTangentAt(i/n)
  pts.push({x:p.x,z:p.z,y:terrain(p.x,p.z),a:atan2(v.x,-v.z),s:i*step})
 }
 const tr={len,n,pts,step,loop};tracks.push(tr);return tr
}
const main=alpine?route([[0,680],[180,671],[355,642],[494,546],[525,401],[650,284],[758,76],[701,-71],[580,-197],[555,-419],[366,-566],[211,-549],[61,-602],[-136,-636],[-301,-578],[-488,-554],[-630,-427],[-665,-215],[-778,-68],[-780,96],[-661,236],[-630,379],[-495,507],[-260,607],[-110,669]],true):route([[0,341],[139,333],[235,280],[257,216],[348,159],[384,50],[365,-58],[293,-127],[267,-227],[156,-290],[48,-248],[-69,-318],[-185,-303],[-274,-226],[-277,-135],[-379,-65],[-390,48],[-318,117],[-295,211],[-207,288],[-111,329]],true)
const hills=alpine?route([[-780,96],[-674,76],[-563,123],[-438,74],[-343,-29],[-186,-66],[0,0],[142,-63],[267,47],[361,68],[505,14],[607,87],[758,76]],false):route([[-390,48],[-277,64],[-178,20],[-130,-42],[0,0],[115,-28],[207,12],[290,46],[384,50]],false)
const ridge=alpine?route([[-136,-636],[-57,-535],[-117,-395],[35,-286],[82,-166],[0,0],[-66,141],[-48,245],[-116,383],[-110,518],[0,680]],false):route([[-69,-318],[-49,-187],[20,-120],[0,0],[-47,88],[-22,162],[65,246],[139,333]],false)
const L=main.len, gates=14, spacing=L/gates
function at(s,off=0,tr=main){
 s=tr.loop?wrap(s,tr.len):clamp(s,0,tr.len)
 const t=s/tr.step,i=min(tr.n-1,floor(t)),u=t-i,p=tr.pts[i],q=tr.pts[i+1],a=p.a+delta(q.a-p.a)*u;
 let x=mix(p.x,q.x,u)+cos(a)*off,z=mix(p.z,q.z,u)+sin(a)*off;
 return {x,z,a,y:terrain(x,z),s,tr}
}
const bins=new Map(),solids=new Map(),cell=(i,j)=>i*10000+j;
function index(map,o,r){
 for(let i=floor((o.x-r)/32);i<=floor((o.x+r)/32);i++)for(let j=floor((o.z-r)/32);j<=floor((o.z+r)/32);j++){
 const k=cell(i,j);if(!map.has(k))map.set(k,[]);map.get(k).push(o)
 }}
function nearby(map,x,z){return map.get(cell(floor(x/32),floor(z/32)))||[]}
for(let tr of tracks)for(let p of tr.pts){p.tr=tr;index(bins,p,23)}
function near(x,z,tr=null,broad=false){
 let d=Infinity,q=null
 function scan(pts){for(let p of pts){
  if(tr&&p.tr!==tr)continue
  let a=p.x-x,b=p.z-z,k=a*a+b*b;if(k<d){d=k;q=p}
 }}
 scan(nearby(bins,x,z));if(broad&&(!q||d>22**2))for(let t of tracks)scan(t.pts)
 if(!q)return {d:Infinity}
 let dx=x-q.x,dz=z-q.z
 let off=dx*cos(q.a)+dz*sin(q.a),s=q.s+dx*sin(q.a)-dz*cos(q.a)
 return{d:sqrt(d),off,s:q.tr.loop?wrap(s,q.tr.len):clamp(s,0,q.tr.len),a:q.a,tr:q.tr}
}
function obstacle(x,z,r,w=0,d=0){index(solids,{x,z,r,w,d},r+1.7)}
// Indexed scenery batches.
const cube=new T.BoxGeometry(),cone=new T.ConeGeometry(1,1,8),cyl=new T.CylinderGeometry(1,1,1,12),rock=new T.IcosahedronGeometry(1,0),leaf=new T.SphereGeometry(1,7,5);
const flat=mat(0xffffff,{flatShading:true}),bright=unlit(0xffffff),windowMat=unlit(0xffffff),shadowMat=unlit(0x121529,{transparent:true,opacity:.26,depthWrite:false});
const roofParts=[],batches=new Map(),dummy=new T.Object3D()
function inst(geo,color,x,y,z,w,h,d,ry=0,rx=0,rz=0,material=flat){
 if(liteMode)return
 let id=geo.uuid+material.uuid

 if(!batches.has(id))batches.set(id,{geo,material,data:[]})
 dummy.position.set(x,y,z);dummy.rotation.set(rx,ry,rz,'YXZ');dummy.scale.set(w,h,d);dummy.updateMatrix()
 batches.get(id).data.push([dummy.matrix.clone(),new Color(color)])
}
const block=(...a)=>inst(cube,...a)
function flush(){
 for(let {geo,material,data} of batches.values()){
 scatter(geo,material,data,geo===pebble?[77,158,210]:geo===stem?[138,222,310]:[196,317,478])
 }
 batches.clear()
}
// Bake static island shadows and light pools into two channels of one atlas.
// World-space coordinates also keep the road and dirt aligned at crossings.
const lightAtlas=document.createElement('canvas');lightAtlas.width=lightAtlas.height=liteMode?1:2048
const brush=lightAtlas.getContext('2d',{alpha:false})
brush.fillStyle='#ff0000';brush.fillRect(0,0,2048,2048)
brush.translate(1024,1024);brush.scale(alpine?.91:1.94,alpine?.91:1.94)
brush.lineCap='round'
function line(x,z,a,b,w,color='rgba(0,0,0,0.33)'){
 if(liteMode)return
 brush.beginPath();brush.moveTo(x,z);brush.lineTo(a,b);brush.lineWidth=w;brush.strokeStyle=color;brush.stroke()
}
function shade(x,z,h,r,kind){
 if(liteMode)return
 let dx=x-h*1.72,dz=z-h*.84
 line(x,z,dx,dz,r)
 if(kind==='palm')for(let i=0;i<15;i++){
  let f=i*2.4,ax=cos(f),az=sin(f),s=4.2-.076*i
  line(dx,dz,dx+s*ax,dz+s*az,.42)
  for(let j=0;j<5;j++)for(let k of [-1,1]){
   let x1=dx+ax*s*j/6,z1=dz+az*s*j/6
   line(x1,z1,x1+ax-.49*k*az,z1+az+.49*k*ax,.32)
  }
 }
 if(kind==='tree'){
 brush.fillStyle='rgba(0,0,0,.32)';brush.beginPath();brush.moveTo(dx,dz);brush.lineTo(x-h*.22+2,z-h*.12-2);brush.lineTo(x-h*.22-2,z-h*.12+2);brush.fill()
 }
}
const head={value:new T.Vector4()},atlas={value:new T.CanvasTexture(lightAtlas)}
atlas.value.flipY=false
function geometry(a,c){let g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(a,3));g.setAttribute('color',new T.Float32BufferAttribute(c,3));g.computeVertexNormals();return g}

