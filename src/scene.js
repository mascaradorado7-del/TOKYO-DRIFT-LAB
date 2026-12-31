// Closed coast road and two intersecting mountain roads. Distances in metres.
function terrain(x,z){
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
const main=route([[0,341],[139,333],[235,280],[257,216],[348,159],[384,50],[365,-58],[293,-127],[267,-227],[156,-290],[48,-248],[-69,-318],[-185,-303],[-274,-226],[-277,-135],[-379,-65],[-390,48],[-318,117],[-295,211],[-207,288],[-111,329]],true)
const hills=route([[-390,48],[-277,64],[-178,20],[-130,-42],[0,0],[115,-28],[207,12],[290,46],[384,50]],false)
const ridge=route([[-69,-318],[-49,-187],[20,-120],[0,0],[-47,88],[-22,162],[65,246],[139,333]],false)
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
const batches=new Map(),dummy=new T.Object3D()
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
brush.translate(1024,1024);brush.scale(1.94,1.94)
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

