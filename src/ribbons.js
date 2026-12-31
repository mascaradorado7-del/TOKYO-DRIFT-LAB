// Short, pooled route markers. Road direction comes from the GPS graph,
// so branches and reverse navigation use the same triangles.
const navMesh=new T.InstancedMesh(cube,unlit(0xffad3b,{transparent:true,opacity:.86,depthWrite:false}),40)
navMesh.count=0;navMesh.frustumCulled=false
world.add(navMesh)
const ribbonSpacer=new T.Object3D()
let lastRibbon=null
function arrows(){
 const nodes=free&&mode!=='garage'&&roadGuide?roadGuide.nodes:null
 if(nodes===lastRibbon)return
 lastRibbon=nodes;navMesh.count=0
 if(liteMode||!nodes)return
 for(let i=1;i<min(nodes.length-1,21);i++){
  const q=nodes[i],r=nodes[i+1],dx=r.x-q.x,dz=r.z-q.z
  if(hypot(dx,dz)<1)continue
  const a=atan2(dx,-dz)
  for(let side of [-1,1]){
   const x=q.x+cos(a)*side*.57,z=q.z+sin(a)*side*.57,heading=a+side*.84
   const xx=cos(heading)*.8,zz=sin(heading)*.8
   const y1=terrain(x-xx,z-zz),y2=terrain(x+xx,z+zz)
   ribbonSpacer.position.set(x,(y1+y2)*.5+.238,z)
   ribbonSpacer.rotation.set(0,-heading,Math.atan2(y2-y1,1.6),'YXZ')
   ribbonSpacer.scale.set(1.69,.026,.31);ribbonSpacer.updateMatrix()
   navMesh.setMatrixAt(navMesh.count++,ribbonSpacer.matrix)
  }
 }
 navMesh.instanceMatrix.needsUpdate=true
}
// Save paint rewards separately from race times. Existing records migrate in place.
const lockedHint=['Obtenha os 7 cristais para liberar a pintura Jade.','Ganhe 9 estrelas para liberar a pintura Solar.','Ganhe 18 estrelas para liberar a pintura Aurora.']
function unlocked(i){
 if(i===6)return gameSave.shards===127
 if(i>=7)return totalStars()>=(i===7?9:18)
 return true
}
function refreshPaint(){
 Array.from($('paint').children).forEach((b,i)=>{
  b.setAttribute('aria-label',unlocked(i)?carColors[i]:lockedHint[i-6])
  b.title=unlocked(i)?carColors[i]:lockedHint[i-6];b.textContent=unlocked(i)?'':'◆'
  b.classList.toggle('locked',!unlocked(i))
 })
}
function celebrate(n){
 if(n<=0)return
 const particles=$('medalRain')
 particles.textContent=''
 for(let k=0;k<44;k++){
  const part=document.createElement('i')
  part.style.cssText='left:'+((k*37)%100)+'%;background:'+['#e4ff53','#ff69c8','#65ffe5','#fff'][k%4]+';animation-delay:'+((k*31)%53)*.016+'s;animation-duration:'+(1.14+(k%9)*.102)+'s'
  particles.append(part)
 }
}
