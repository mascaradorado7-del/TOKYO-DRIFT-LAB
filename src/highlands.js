// A distant, continuous height field plus finer streamed sectors. Fine sectors
// share a draw buffer. The coarse parent only draws outside the resident ring.
const landscape={side:128, radius:[2,3,4], resolution:32,active:0,loads:0}
function alpineLand(material){
 const {side,resolution:n}=landscape,span=11,base=new T.PlaneGeometry(2*span*side,2*span*side,span*16,span*16)
 base.rotateX(-PI/2)
 const pos=base.attributes.position,parts=[]
 for(let i=0;i<pos.count;i++){
  const x=pos.getX(i),z=pos.getZ(i)
  pos.setY(i,valley(x,z)-.46)
 }
 base.computeVertexNormals()
 base.setAttribute('road',new T.BufferAttribute(new Float32Array(pos.count*4),4))
 const low=add(base,material)
 low.frustumCulled=false
 const index=base.index.array.slice()
 for(let z=-span;z<span;z++)for(let x=-span;x<span;x++){
  const ids=[]
  for(let k=0;k<8;k++){
   const i=6*((8*(z+span)+k)*16*span+8*(x+span))
   ids.push(...index.subarray(i,i+48))
  }
  parts.push({x,z,ids,box:new T.Box3(new V(x*side,-12,z*side),new V((x+1)*side,385,(z+1)*side))})
 }
 const slots=(max(...landscape.radius)*2+1)**2,grid=n+1,stride=grid**2+grid*4
 const g=new T.BufferGeometry()
 const attr=name=>{
  const a=new T.BufferAttribute(new Float32Array(slots*stride*3),3)
  a.setUsage(T.DynamicDrawUsage);g.setAttribute(name,a);return a
 }
 const points=attr('position'),normals=attr('normal')
 g.setAttribute('road',new T.BufferAttribute(new Float32Array(slots*stride*4),4))
 const faces=[]
 for(let j=0;j<n;j++)for(let i=0;i<n;i++){
  const v=j*grid+i
  faces.push(v,v+grid,v+1,v+1,v+grid,v+grid+1)
 }
 // Vertical skirts cover height differences at the HLOD boundary.
 function edge(k,i){return [i,n*grid+i,i*grid,i*grid+n][k]}
 for(let k=0;k<4;k++)for(let i=0;i<n;i++){
  const a=edge(k,i),b=edge(k,i+1),c=grid*grid+k*grid+i
  faces.push(a,b,c,b,c,c+1)
 }
 g.setIndex(new T.BufferAttribute(new Uint32Array(slots*faces.length),1).setUsage(T.DynamicDrawUsage))
 const fine=add(g,material);fine.frustumCulled=false
 const freeSlots=Array.from({length:slots},(_,i)=>i)
 function load(t){
  landscape.loads++
  t.slot=freeSlots.pop()
  const first=t.slot*stride,step=side/n
  let lo=1e4,hi=-lo
  for(let j=0;j<=n;j++)for(let i=0;i<=n;i++){
   let x=t.x*side+i*step,z=t.z*side+j*step,y=terrain(x,z)
   const road=near(x,z)
   y-=(1-smooth((road.d-8)/4))*.20
   lo=min(lo,y);hi=max(hi,y)
   points.setXYZ(first+j*grid+i,x,y,z)
  }
  t.box.min.y=lo-12;t.box.max.y=hi+1
  for(let j=0;j<=n;j++)for(let i=0;i<=n;i++){
   const v=first+j*grid+i
   const a=(points.getY(i?v-1:v)-points.getY(i<n?v+1:v))/(i&&i<n?2:1)
   const b=(points.getY(j?v-grid:v)-points.getY(j<n?v+grid:v))/(j&&j<n?2:1)
   const r=1/hypot(a,b,step)
   normals.setXYZ(v,a*r,step*r,b*r)
  }
  for(let k=0;k<4;k++)for(let i=0;i<=n;i++){
   const v=first+grid*grid+k*grid+i,u=first+edge(k,i)
   points.setXYZ(v,points.getX(u),points.getY(u)-12,points.getZ(u))
   normals.copyAt(v,normals,u)
  }
  for(const a of [points,normals]){a.addUpdateRange(first*3,stride*3);a.needsUpdate=true}
 }
 let cx=Infinity,cz=Infinity,last=-1
 chunks.push((frustum,eye)=>{
  const r=landscape.radius[level],x=floor(eye.x/side),z=floor(eye.z/side)
  if(cx!==x||cz!==z||last!==r){
   cx=x;cz=z;last=r
   for(const t of parts)if(t.slot!=null&&max(abs(t.x-x),abs(t.z-z))>r){
    freeSlots.push(t.slot);t.slot=null;t.box.min.y=-12;t.box.max.y=385
   }
   for(const t of parts)if(t.slot==null&&max(abs(t.x-x),abs(t.z-z))<=r)load(t)
   landscape.active=slots-freeSlots.length
  }
  let changed=false
  for(const t of parts){
   const status=frustum.intersectsBox(t.box)?(t.slot??-1):-2
   if(status!==t.status){changed=true;t.status=status}
  }
  if(!changed)return
  let a=0,b=0
  for(const t of parts)if(t.status===-1){
   base.index.array.set(t.ids,b);b+=t.ids.length
  }else if(t.status>=0){
   const start=t.slot*stride
   for(const f of faces)g.index.array[a++]=start+f
  }
  for(const [mesh,count] of [[g,a],[base,b]]){
   mesh.setDrawRange(0,count)
   mesh.index.clearUpdateRanges()
   if(count)mesh.index.addUpdateRange(0,count)
   mesh.index.needsUpdate=true
  }
 })
}
