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
const specs=[
 {name:'GT',limit:80,power:13.8,grip:8.4,turn:1,shape:0},
 {name:'RS',limit:73,power:14.7,grip:11.8,turn:1.16,shape:1},
 {name:'DX',limit:76,power:14,grip:6.6,turn:1.13,shape:2}
]
const finishTint={value:0}
// Multi-finish car shader. The part/axle indices let one draw animate all wheels.
// Surface normals are transferred to world space for a view-dependent clearcoat.
const metalVertex=`
 attribute vec2 part;
 uniform vec4 pose;
 uniform vec2 attitude;
 uniform float wheelOffset;
 varying vec3 nrm,W,local;
 varying float matId;
 mat2 turn(float u){float c=cos(u),s=sin(u);return mat2(c,s,-s,c);}
 void main(){
  vec3 v=position,n=normal;
  matId=part.x;
  local=v;
  if(part.y>.5){
   vec3 hub=vec3(sign(v.x)*(.903+wheelOffset+step(0.,v.z)*.017),.367,sign(v.z)*1.38);
   v-=hub;
   local=v;
   if(part.y<2.5){v.yz=turn(pose.x)*v.yz;n.yz=turn(pose.x)*n.yz;}
   if(part.y>1.5){v.xz=turn(pose.y)*v.xz;n.xz=turn(pose.y)*n.xz;}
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
const metalFragment=sharedGL+`
 uniform vec3 pigment;
 uniform vec4 pose;
 uniform float special;
 varying vec3 nrm,W,local;
 varying float matId;
 vec3 coating(vec3 R,vec3 paint,float edge){
  // Contrast at the horizon and broad reflected sky. The distant treeline
  // shifts in parallax as the panel travels along the road.
  float a=atan(R.z,R.x);
  vec2 uv=vec2(a*.15915494+.5,sat(R.y*.86));
  vec3 mapCol=texture2D(vault,uv).rgb;
  float theta=a*43.+(W.x+W.z)*.15;
  float treeline=.055+.034*sin(theta)+.021*sin(theta*2.8)+.016*sin(theta*5.);
  float mask=smoothstep(treeline-.015,treeline+.035,R.y);
  vec3 ground=vec3(.12,.13,.15)+.082*(1.-smoothstep(.31,.61,-R.y));
  ground*=.38+.58*smoothstep(.05,.46,-R.y);
  vec3 sheen=mix(ground,mapCol,mask);
  float skyline=exp(-abs(R.y-.11)*12.)*(.48+.43*sin(theta*.46));
  sheen+=skyline*vec3(.35,.32,.29);
  vec3 nightTint=vec3(.085,.171,.325)+vec3(.78,.54,.29)*skyline;
  return mix(sheen,sheen*nightTint,dark);
 }
 void main(){
  vec3 eye=cameraPosition-W;float range=length(eye);eye/=range;
  vec3 n=normalize(nrm+vec3(0.,1.e-7,0.));
  if(dot(n,eye)<0.)n=-n;
  vec3 R=reflect(-eye,n);
  float edge=pow(1.-sat(dot(n,eye)),3.3);
  float sunLit=sat(dot(n,sunDir));
  float highlight=sat(dot(R,sunDir));
  float diffuse=.26+.27*sat(n.y+.43)+.48*sunLit;
  vec3 skyTint=mix(vec3(1.,.948,.902),vec3(.63,.73,1.),dark);
  vec3 reflection=coating(R,pigment,edge);
  vec3 shine=vec3(1.,.85,.64)*(pow(highlight,25.)*.28+pow(highlight,510.)*1.65);
  shine*=1.-.69*dark;
  vec3 c;
  float ambient=1.-dark*.36;
  float occ=.47+.53*smoothstep(.075,.83,local.y);
  int kind=int(matId+.5);
  if(kind==0){
   vec3 base=sqrt(pigment);
   if(special>.5){
    vec3 secondary=special<1.5?vec3(.03,.41,.83):special<2.5?vec3(1.,.15,.02):vec3(.012,.78,.95);
    base=mix(base,secondary,.65*edge+.26*smoothstep(.05,.69,R.y));
   }
   float belt=.95+.055*sin(local.y*9.);
   vec3 layer=base*(.38+diffuse*.67)*skyTint*ambient*belt*occ;
   float fleck=texture2D(noiseTex,(local.zy+local.x*.4)*2.).r-.5;
   layer+=fleck*.019;
   float rear=exp(-16.*abs(local.y-.76)-7.*abs(abs(local.x)-.65))*smoothstep(1.78,2.3,local.z);
   layer+=vec3(.74,.013,.002)*rear*(.24+dark+pose.z);
   vec3 spec=reflection*(.52+.48*base);
   c=layer*(.78+.24*sat(R.y))+(spec*(.41+.55*edge)+shine)*occ;
   c+=vec3(.085,.092,.11)*smoothstep(.1,.14,R.y)*(1.-smoothstep(.15,.3,R.y))*occ;
  }else if(kind==1){
   c=vec3(.023,.037,.064)+reflection*(.33+.51*edge)*vec3(.8,.92,1.)+shine*.71;
   c*=.74+.37*smoothstep(.9,1.4,local.y);
   c+=vec3(.048,.065,.093)*smoothstep(.879,1.3,local.y)*(1.-dark*.82);
   if(local.z>.88 && abs(local.x)<.625 && local.y>.976)
    c*=.96+.04*sin(local.z*69.);
  }else if(kind==2)c=vec3(.036,.043,.059)*(.5+.65*diffuse)+.057*reflection;
  else if(kind==3||kind==14)c=vec3(.18,.182,.195)*diffuse+reflection*.78+shine;
  else if(kind==4){
   vec2 p=local.xy*vec2(80.,116.);
   p.x+=.5*floor(mod(p.y,2.));
   c=vec3(.026,.032,.042)+.064*smoothstep(.29,.46,length(fract(p)-.5));
  }else if(kind==5){
   c=mix(vec3(1.,.024,.084),vec3(1.,.38,.174),pose.z);
   c+=vec3(.07,.16,.071)*pow(sat(n.z),3.);
  }else if(kind==6)c=vec3(.88,.958,1.);
  else if(kind==7)c=vec3(.825,.063,.011)*(.44+.37*diffuse);
  else if(kind==8){
   float u=atan(local.y,local.z);
   float a=abs(local.x);
   float grooves=step(.012,abs(mod(a*3.+.035,.13)-.065));
   float sidewall=smoothstep(.10,.13,a);
   float tread=step(.42,sin(u*66.+a*132.));
   float rim=length(local.yz);
   float letters=step(.1,sin(u*92.))*step(.48,sin(u*7.))*step(.307,rim)*step(rim,.326);
   c=vec3(.115,.12,.129)*(.44+.47*diffuse)*mix(.56+grooves*.4+tread*.1,1.+.42*letters,sidewall);
   c+=reflection*.04;
  }else if(kind==9)c=(.19+.22*reflection)*diffuse+.33*reflection+shine;
  else if(kind==10){
   float rad=length(local.yz);
   float rings=sin(rad*380.);
   float holes=step(.76,sin(atan(local.z,local.y)*28.+rad*39.))*step(.55,sin(rad*208.));
   c=vec3(.26,.258,.249)*(.8+.12*rings-.44*holes)*smoothstep(.05,.13,rad);
  }else if(kind==11)c=vec3(.06,.067,.074)*diffuse+.129*reflection;
  else if(kind==12)c=vec3(.266,.005,.018)+vec3(.22,.044,.05)*reflection+vec3(.34,.0,.01)*pose.z;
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
 const uniforms={...skyU,pose:{value:new T.Vector4()},attitude:{value:new T.Vector2()},
   pigment:{value:paintMat.color},special:hero?finishTint:{value:0},wheelOffset:{value:type===1?.015:0}}
 const mat=new T.ShaderMaterial({uniforms,vertexShader:metalVertex,fragmentShader:metalFragment,side:T.DoubleSide})
 const body=add(new T.BufferGeometry(),mat,0,0,0,root)
 const plateMesh=add(tagMesh,numberMat,0,.524,2.319,root)
 const sh=add(shadePlane,blob,0,.041,0,root);sh.rotation.x=-PI/2
 return {root,body,uniforms,type,paintMat,plateMesh,sh,level:-1}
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
 const lod=hero?(mode==='garage'?0:level?1:2):vehicleLOD(range,car.level)
 if(lod!==car.level){
  body.geometry=sculpt(type,lod);car.level=lod
  car.plateMesh.visible=lod<=2
 }
 car.sh.visible=lod<=2||lod===3&&level>0
 let spin=uniforms.pose.value.x-v*dt/hzWheel
 uniforms.pose.value.set(delta(spin),hero?.42*p.steer:0,p.braking?1:0,p.boost?1:0)
 uniforms.attitude.value.set(hero?p.steer*.034*clamp(abs(v)/24):0,hero?(keys.s?-.024:keys.w?.01:0)*clamp(abs(v)/8):0)
}
const hzWheel=.367
if(!liteMode)for(let a of arches)pack(a.o,[a.bar])
const heroes=specs.map((s,i)=>buildCar(i,paints[i],true))
const bots=[0xffcb39,0x41c6fa,0xffffff,0x914bff,0xed2869].map((c,i)=>({mesh:buildCar((i+1)%3,c),id:i}))
