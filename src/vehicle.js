// Bake fixed trim by shader while allowing independent paint, lights and wheel transforms.
const solidTrim=mat(0xffffff,{vertexColors:true,side:T.DoubleSide}),litTrim=unlit(0xffffff,{vertexColors:true,side:T.DoubleSide})
function pack(parent,keep=[]){
 const groups=new Map()
 for(let mesh of parent.children.slice()){
  if(!mesh.isMesh||keep.includes(mesh)||mesh.material.map)continue
  let material=mesh.material
  let key=material.isMeshPhongMaterial||material===keep[0]?material:material.isMeshBasicMaterial?litTrim:solidTrim
  if(!groups.has(key))groups.set(key,{pos:[],col:[]})
  let {pos,col}=groups.get(key),geo=mesh.geometry,point=new V()
  mesh.updateMatrix()
  for(let i=0;i<(geo.index?geo.index.count:geo.attributes.position.count);i++){
   point.fromBufferAttribute(geo.attributes.position,geo.index?geo.index.getX(i):i).applyMatrix4(mesh.matrix)
   pos.push(point.x,point.y,point.z);col.push(material.color.r,material.color.g,material.color.b)
  }
  parent.remove(mesh)
 }
 for(let [key,d] of groups)add(geometry(d.pos,d.col),key,0,0,0,parent)
}
const paints=[0xff481d,0x13daca,0xfad131,0x9a5bff,0xeaf5ff,0x1458f2,0x52ff8d,0xffad29,0xff36aa]
const specs=[{name:'GT'},{name:'RS'},{name:'DX'}]
const finishTint={value:0}
// Multi-finish car shader. The part/axle indices let one draw animate all wheels.
// Surface normals are transferred to world space for a view-dependent clearcoat.
const metalVertex=`
 attribute vec2 part;
 varying vec2 gtUV;
 uniform vec4 pose;
 uniform vec2 attitude,rack;
 uniform vec4 wheels;
 uniform float wheelOffset;
 varying vec3 nrm,W,local;
 varying float matId;
 mat2 turn(float u){float c=cos(u),s=sin(u);return mat2(c,s,-s,c);}
 void main(){
  vec3 v=position,n=normal;
  gtUV=uv;matId=part.x;
  local=v;
  if(part.y>.5){
   vec3 hub=vec3(sign(v.x)*(.903+wheelOffset+step(0.,v.z)*.017),.367,sign(v.z)*1.38);
   v-=hub;
   local=v;
   if(part.y<2.5){
    vec2 axle=hub.z<0.?wheels.xy:wheels.zw;
    mat2 spin=turn(hub.x<0.?axle.x:axle.y);
    v.yz=spin*v.yz;n.yz=spin*n.yz;
   }
   if(part.y>1.5){v.xz=turn(hub.x<0.?rack.x:rack.y)*v.xz;n.xz=turn(hub.x<0.?rack.x:rack.y)*n.xz;}
   v+=hub;
  }else{
   v.y-=.39;
   v.xy=turn(attitude.x)*v.xy;n.xy=turn(attitude.x)*n.xy;
   v.yz=turn(attitude.y)*v.yz;n.yz=turn(attitude.y)*n.yz;
   v.y+=.39;
  }
  vec4 w=modelMatrix*vec4(v,1.);
  nrm=mat3(modelMatrix)*n;
  W=w.xyz;
  gl_Position=projectionMatrix*viewMatrix*w;
 }`
const metalFragment=sharedGL+brdfGL+`
 uniform vec3 pigment;
 uniform vec4 pose;
 uniform float special;
 varying vec3 nrm,W,local;
 varying float matId;
 // A roughness-biased panorama plus an analytic skyline. This is an
 // approximation to filtered environment lighting on a mobile GPU.
 vec3 incident(vec3 r,float roughness){
  float u=atan(r.z,r.x);
  vec2 uv=vec2(.5+u*.15915494,asin(clamp(r.y,0.,1.))*.63661977);
  vec3 skyColor=envLight(uv,roughness*roughness*7.);
  float theta=u*43.+(W.x+W.z)*.15;
  float skyline=.055+(.034*sin(theta)+.021*sin(theta*2.8)+.016*sin(theta*5.))*(1.-roughness);
  float width=.013+.33*sq(roughness);
  float mask=smoothstep(skyline-width,skyline+width,r.y);
  vec3 below=mix(vec3(.054,.058,.066),vec3(.008,.014,.025),smoothstep(-.32,.01,r.y));
  float strip=exp(-abs(r.y-.105)*(19.-11.*roughness))*(.45+.4*sin(theta*.46));
  vec3 day=mix(below,skyColor,mask)+strip*vec3(.59,.45,.31);
  vec3 nightSky=day*vec3(.066,.138,.31)+vec3(1.,.58,.23)*strip*strip;
  return mix(day,nightSky,dark);
 }
 vec3 material(vec3 n,vec3 eye,vec3 base,float metal,float rough,float coat,float ao){
  vec3 h=normalize(eye+sunDir);
  float nv=max(.015,sat(dot(n,eye))),nl=sat(dot(n,sunDir));
  float nh=sat(dot(n,h)),vh=sat(dot(eye,h));
  vec3 f0=mix(vec3(.04),base,metal),F=schlick(f0,vh);
  vec3 diffuse=base*(1.-metal);
  vec3 layer=(1.-F)*diffuse*.31830989+ggx(nv,nl,nh,rough)*F;
  float varnish=coat*(.04+.96*fifth(1.-vh));
  layer=layer*(1.-varnish)+varnish*ggx(nv,nl,nh,.165);
  vec3 direct=layer*nl*mix(vec3(3.9,2.92,1.82),vec3(.31,.44,.83),dark);
  vec3 hemi=mix(vec3(.255,.209,.172),vec3(.84,.89,1.02),sat(.61+.63*n.y));
  hemi*=mix(vec3(1.),vec3(.125,.179,.335),dark);
  vec3 r=reflect(-eye,n);
  vec3 spec=f0+(max(vec3(1.-rough),f0)-f0)*fifth(1.-nv);
  vec3 env=incident(r,rough);
  vec3 ambient=(1.-spec)*diffuse*hemi+env*spec*(1.-.47*rough);
  if(coat>0.){
    float clear=coat*(.04+.96*fifth(1.-nv));
    ambient=ambient*(1.-clear)+incident(r,.13)*clear;
  }
  return displayRGB((ambient+direct)*ao);
 }
 #ifdef IMPORT_GT
 ${gtSurface}
 #endif
 void main(){
  vec3 eye=cameraPosition-W;float range=length(eye);eye/=range;
  vec3 n=normalize(nrm+vec3(0.,1.e-7,0.));
  if(dot(n,eye)<0.)n=-n;
  #ifdef IMPORT_GT
   gl_FragColor=vec4(haze(gtFinish(n,eye),-eye,range),1.);
   return;
  #endif
  float occ=.52+.48*smoothstep(.06,.84,local.y);
  int kind=int(matId+.5);
  vec3 c;
  if(kind==0){
   vec3 albedo=pigment;
   if(special>.5){
    vec3 flake=special<1.5?vec3(.002,.14,.75):special<2.5?vec3(1.,.02,.003):vec3(.001,.58,.955);
    albedo=mix(albedo,flake,.82*sq(1.-sat(dot(n,eye)))+.16*sat(n.y));
   }
   float grain=texture2D(noiseTex,(local.zy+local.x*.4)*2.).r-.5;
   c=material(n,eye,albedo*(1.+grain*.08),.32,.31+grain*.09,1.,occ);
   float rear=exp(-16.*abs(local.y-.76)-7.*abs(abs(local.x)-.65))*smoothstep(1.78,2.3,local.z);
   c+=vec3(.47,.013,.002)*rear*(.24+dark+pose.z);
  }else if(kind==1){
   c=material(n,eye,vec3(.006,.013,.028),0.,.145,.45,.84);
   if(local.z>.88&&abs(local.x)<.625&&local.y>.976)c*=.96+.04*sin(local.z*69.);
  }else if(kind==2)c=material(n,eye,vec3(.004,.005,.007),0.,.63,0.,occ);
  else if(kind==3||kind==14)c=material(n,eye,vec3(.81,.825,.85),.98,.205,0.,.9);
  else if(kind==4){
   vec2 p=local.xy*vec2(80.,116.);
   p.x+=.5*floor(mod(p.y,2.));
   c=vec3(.026,.032,.042)+.064*smoothstep(.29,.46,length(fract(p)-.5));
  }else if(kind==5)c=vec3(1.,.055,.093)+vec3(.09,.26,.105)*pose.z;
  else if(kind==6)c=vec3(.88,.958,1.);
  else if(kind==7)c=material(n,eye,vec3(.68,.038,.001),.19,.42,.33,.78);
  else if(kind==8){
   float u=atan(local.y,local.z),a=abs(local.x);
   float grooves=step(.012,abs(mod(a*3.+.035,.13)-.065));
   float sidewall=smoothstep(.10,.13,a);
   float tread=step(.42,sin(u*66.+a*132.));
   float rim=length(local.yz);
   float letters=step(.1,sin(u*92.))*step(.48,sin(u*7.))*step(.307,rim)*step(rim,.326);
   float rubber=mix(.56+grooves*.4+tread*.1,1.+.42*letters,sidewall);
   c=material(n,eye,vec3(.016,.017,.019)*rubber,0.,.88-.18*sidewall,0.,.68);
  }else if(kind==9)c=material(n,eye,vec3(.44,.47,.53),.89,.34,0.,.88);
  else if(kind==10){
   float rad=length(local.yz);
   float rings=sin(rad*380.);
   float holes=step(.76,sin(atan(local.z,local.y)*28.+rad*39.))*step(.55,sin(rad*208.));
   c=material(n,eye,vec3(.37,.34,.33),.84,.47+.08*rings,0.,.75-.55*holes);
  }else if(kind==11)c=material(n,eye,vec3(.011,.013,.016),.12,.45,.19,occ);
  else if(kind==12)c=material(n,eye,vec3(.097,.001,.002),0.,.22,.78,.63)+vec3(.34,.0,.01)*pose.z;
  else if(kind==13)c=vec3(.996,.462,.058);
  else {
   if(pose.w<.5)discard;
   c=mix(vec3(.36,.73,1.),vec3(.97,.96,1.),sat((2.81-local.z)*1.95));
  }
  gl_FragColor=vec4(haze(c,-eye,range),1.);
 }`
const lightCloud=new T.BufferGeometry(),lightPos=new Float32Array(36),lightRGB=new Float32Array(36)
lightCloud.setAttribute('position',new T.BufferAttribute(lightPos,3))
lightCloud.setAttribute('color',new T.BufferAttribute(lightRGB,3))
const lightBatch=new T.Points(lightCloud,new T.PointsMaterial({map:halo,size:1.46,vertexColors:true,transparent:true,blending:T.AdditiveBlending,depthWrite:false}))
world.add(lightBatch);lightBatch.frustumCulled=false
const lampV=new V()
function carLights(){
 let count=0
 function pair(car){
  let root=car.root
  if(!root.visible||root.position.distanceToSquared(camera.position)>145**2)return
  let angle=root.rotation.y
  let dot=lampV.subVectors(camera.position,root.position).normalize().dot(lampV2.set(sin(angle),0,cos(angle)))
  let front=dot<0,brake=car.uniforms.pose.value.z
  let intensity=smooth((abs(dot)-.2)/.58)*(front?(night?1.1:.20):.14+(night?.55:0)+brake*.58)
  if(intensity<.01)return
  for(let s of [-1,1]){
   lampV.set(s*(front?.61:.67),front?.59:.76,front?-2.33:2.35).applyQuaternion(root.quaternion).add(root.position)
   lampV.toArray(lightPos,count*3)
   lightRGB[count*3]=intensity*(front?.72:1)
   lightRGB[count*3+1]=intensity*(front?.87:.017)
   lightRGB[count*3+2]=intensity*(front?1:.011)
   count++
  }
 }
 if(!liteMode&&level>0){pair(hero);if(runners())for(let b of bots)pair(b.mesh)}
 lightBatch.visible=count>0
 lightCloud.setDrawRange(0,count)
 if(count)for(let a of Object.values(lightCloud.attributes))a.needsUpdate=true
}
const lampV2=new V()
const shadow=canvasTex(128,256,(c,w,h)=>{
 c.fillStyle='#000';c.filter='blur(8px)';c.fillRect(13,18,102,221)
 c.filter='blur(2px)';c.fillRect(22,28,84,199)
})
const blob=unlit(0x0c0e13,{map:shadow,transparent:true,opacity:.86,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-3})
const plate=canvasTex(512,156,(g,w,h)=>{
 g.fillStyle='#181b22';g.fillRect(0,0,w,h)
 g.fillStyle='#efebe5';g.fillRect(8,8,w-16,h-16);g.fillStyle='#19406d';g.fillRect(8,8,w-16,32)
 g.fillStyle='white';g.font='bold 23px Arial';g.textAlign='center';g.fillText('B R A S I L',256,32)
 g.fillStyle='#101826';g.font='bold 106px Arial';g.fillText('AUR3G71',256,132,459)
})
const numberMat=unlit(0xffffff,{map:plate}),tagMesh=new T.PlaneGeometry(.462,.14)
const shadePlane=new T.PlaneGeometry(3.05,5.92)
function buildCar(type,color,hero=false){
 const root=new T.Group(),paintMat={color:new Color(color)}
 if(liteMode)return {root,paintMat,type}
 world.add(root)
 const uniforms={...skyU,wheels:{value:new T.Vector4()},rack:{value:new T.Vector2()},pose:{value:new T.Vector4()},attitude:{value:new T.Vector2()},
   pigment:{value:paintMat.color},special:hero?finishTint:{value:0},wheelOffset:{value:type===1?.015:0}}
 const imported=type===0
 if(imported)Object.assign(uniforms,sharedGTMaps)
 const mat=new T.ShaderMaterial({defines:imported?{IMPORT_GT:1}:{},uniforms,vertexShader:metalVertex,fragmentShader:metalFragment,side:T.DoubleSide})
 const body=add(new T.BufferGeometry(),mat,0,0,0,root)
 const plateMesh=add(tagMesh,numberMat,0,.524,2.319,root)
 const sh=add(shadePlane,blob,0,.041,0,root);sh.rotation.x=-PI/2
 return {root,body,imported,uniforms,type,paintMat,plateMesh,sh,level:-1}
}
const carBands=[{near:0,far:53},{near:28,far:65},{near:34,far:85}]
function vehicleLOD(range,previous){
 const {near,far}=carBands[level]
 if(range>far+(previous===4?-6:6))return 4
 if(near&&range<near+(previous===2?4:-3))return 2
 return 3
}
function setPose(car,p,dt,hero=false){
 const {root,body,uniforms,type}=car,{x,z,a,v}=p
 let f=sin(a),d=-cos(a)
 let h=terrain(x,z),pitch=Math.atan((terrain(x+f*1.38,z+d*1.38)-terrain(x-f*1.38,z-d*1.38))/2.76)
 let roll=Math.atan((terrain(x-d,z+f)-terrain(x+d,z-f))*.5)
 root.position.set(x,h+(p.road?.172:.04),z);root.rotation.set(pitch,-a,roll,'YXZ')
 if(liteMode)return
 const range=root.position.distanceTo(camera.position)
 const lod=hero?(mode==='garage'?(car.imported&&!level?1:0):level?1:2):vehicleLOD(range,car.level)
 if(lod!==car.level){
  body.geometry=car.imported?gtGeometry(lod):sculpt(type,lod);car.level=lod
  car.plateMesh.visible=!car.imported&&lod<=2
 }
 car.sh.visible=lod<=2||lod===3&&level>0
 let spin=uniforms.pose.value.x-v*dt/hzWheel
 uniforms.pose.value.set(delta(spin),hero?p.rack||0:0,p.braking?1:0,p.boost?1:0)
 const w=p.wheels
 if(w){
  uniforms.wheels.value.set(w[0].spin,w[1].spin,w[2].spin,w[3].spin)
  uniforms.rack.value.set(w[0].steer,w[1].steer)
 }else{
  uniforms.wheels.value.setScalar(delta(spin))
  uniforms.rack.value.set(0,0)
 }
 const bank=w?p.roll:0,nod=w?p.pitch:0
 uniforms.attitude.value.set(bank,nod)
 car.plateMesh.rotation.set(nod,0,bank,'XYZ')
 car.plateMesh.position.set(0,.134,2.319).applyEuler(car.plateMesh.rotation)
 car.plateMesh.position.y+=.39
}
const hzWheel=.367
if(!liteMode)for(let a of arches)pack(a.o,[a.bar])
const sharedGTMaps=liteMode?null:gtMaps()
const heroes=specs.map((s,i)=>buildCar(i,paints[i],true))
const bots=[0xffcb39,0x41c6fa,0xffffff,0x914bff,0xed2869].map((c,i)=>({mesh:buildCar((i+1)%3,c),id:i}))
