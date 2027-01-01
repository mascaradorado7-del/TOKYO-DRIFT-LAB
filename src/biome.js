// Geometry and atlas generation have their own seed. Visual changes never shift
// an obstacle, road, checkpoint or opponent in the driving simulation.
let floraSeed=58945
function sample(lo=0,hi=1){floraSeed=(Math.imul(floraSeed,1664525)+1013904223)>>>0;return mix(lo,hi,floraSeed/4294967296)}
const palms=[],firs=[],bushes=[],towers=[],verge=[]
function placement(list,x,y,z,w,h,d,ry=0,rx=0,rz=0,tint=0xffffff){
 dummy.position.set(x,y,z);dummy.rotation.set(rx,ry,rz,'YXZ');dummy.scale.set(w,h,d);dummy.updateMatrix()
 list.push([dummy.matrix.clone(),new Color(tint)])
}
// Compact the visible instance stream, keeping geometry and its attribute
// buffers resident. Don’t re-upload matrices when the selection is unchanged.
function scatter(geo,material,items,ranges,include=null){
 if(!items.length)return
 const m=new T.InstancedMesh(geo,material,items.length)
 geo.computeBoundingSphere()
 const bounds=items.map(([mat])=>geo.boundingSphere.clone().applyMatrix4(mat))
 const mask=new Uint8Array(items.length)
 // A coarse pass avoids scanning thousands of remote shrubs on every frame.
 // Keep a compact draw per species, even across cell boundaries.
 const groups=new Map(),size=96
 bounds.forEach((b,i)=>{
  const key=cell(floor(b.center.x/size),floor(b.center.z/size))
  if(!groups.has(key))groups.set(key,{box:new T.Box3(),ids:[],active:false})
  const group=groups.get(key)
  group.ids.push(i);group.box.union(b.getBoundingBox(new T.Box3()))
 })
 m.frustumCulled=false;m.instanceMatrix.setUsage(T.DynamicDrawUsage)
 m.setColorAt(0,items[0][1]);m.visible=false;world.add(m);m.count=0
 chunks.push((frustum,eye,limit)=>{
  let dirty=false,dist=min(limit,ranges[level])
  for(const group of groups.values()){
   const inside=group.box.distanceToPoint(eye)<dist+6&&frustum.intersectsBox(group.box)
   if(!inside&&!group.active)continue
   group.active=inside
   for(const i of group.ids){
    const b=bounds[i]
    const on=+(inside&&(!include||include(i))&&b.center.distanceToSquared(eye)<(dist+b.radius+mask[i]*6)**2&&frustum.intersectsSphere(b)&&!occluded(b,eye))
    if(mask[i]!==on){mask[i]=on;dirty=true}
   }
  }
  if(!dirty)return
  let k=0
  for(const group of groups.values())if(group.active)for(const i of group.ids)if(mask[i]){
   m.setMatrixAt(k,items[i][0]);m.setColorAt(k++,items[i][1])
  }
  m.count=k;m.visible=k>0
  if(!k)return
  for(let a of [m.instanceMatrix,m.instanceColor]){
   a.clearUpdateRanges();a.addUpdateRange(0,k*a.itemSize);a.needsUpdate=true
  }
 })
}
function mountains(){
 const points=[],colors=[],idx=[],n=alpine?1180:624,rows=alpine?13:7
 for(let layer=0;layer<2;layer++){
  const start=points.length/3
  for(let j=0;j<=rows;j++)for(let i=0;i<=n;i++){
   let a=i/n*TAU,t=j/rows,v=a+layer*.8
   let q=sin(v*5+.85)+.6*cos(v*9+2)+.27*sin(v*21)+.22*sin(v*37)+.1*cos(v*64)
   let ridge=.22*cos(115*v+.35*t)+.14*cos(213*v)+cos(43*v+.6*cos(t*6))+cos(v*27+t*3)+sin(65*v+cos(t*5))
   let gap=1-.77*smooth((sin(a+.19)-.28)/.63)
   let peak=(1.28+q*.5+ridge*.042)*gap
   let r=(alpine?1240:738)+layer*258+60*cos(3*a+layer)+t*167+18*ridge
   let h=-8+t*(layer?137:68)*peak+9*sin(t*PI)*ridge+sample(-4,4)*t
   if(alpine){
    // Angular ridges converge toward the summits and fork down the scree.
    const phi=a+layer*1.7+.011*ridge*(1-t)
    const spur=abs(sin(phi*36+2*cos(phi*13)))+.58*abs(sin(phi*87+cos(phi*35)))+.24*abs(cos(phi*194))
    const tooth=abs(sin(phi*12+2*cos(phi*7)))
    const summit=(layer?279:195)+q*49-64*tooth-37*spur+10*sin(phi*131)+4*cos(phi*319)
    h=t*summit+sin(t*PI)*(28-33*spur)+sample(-2.7,2.7)
    r+=54*(spur-1)+40*sin(phi*9)+23*t
   }
   if(!j)h=-22
   points.push(r*cos(a),h,r*sin(a))
   colors.push(t,layer,(ridge*.08+.53)*t)
   let k=start+j*(n+1)+i
   if(i&&j)idx.push(k-n-2,k-1,k,k,k-n-1,k-n-2)
  }
 }
 let g=new T.BufferGeometry()
 g.setAttribute('position',new T.Float32BufferAttribute(points,3))
 g.setAttribute('color',new T.Float32BufferAttribute(colors,3))
 g.setIndex(idx);g.computeVertexNormals()
 let m=new T.ShaderMaterial({defines:alpine?{SNOW:1}:{},uniforms:skyU,side:T.DoubleSide,vertexColors:true,
 vertexShader:`varying vec3 P,N,C;
 void main(){P=position;N=normal;C=color;gl_Position=projectionMatrix*viewMatrix*vec4(P,1.);}`,
 fragmentShader:sharedGL+`varying vec3 P,N,C;
 void main(){
 vec3 d=normalize(P-cameraPosition);vec3 n=normalize(N);if(n.y<0.)n=-n;
 vec3 detail=texture2D(noiseTex,P.xz*.003+P.y*.0035).rgb;
 float high=sat(P.y*.011);
 float lit=sat(dot(n,vec3(.83,.4,.37)));
 vec3 fog=hazeColor(d);
 vec3 rock=mix(vec3(.105,.171,.185),vec3(.31,.247,.284),.3+.61*high);
 rock+=vec3(.34,.204,.125)*lit*lit*(detail.g+.4);
 vec3 fine=texture2D(noiseTex,P.xz*.018+P.y*.001).rgb;
 rock*=.57+detail.g*.46+C.z*.27+fine.g*.25;
 rock=mix(vec3(.06,.144,.129)*(.74+.45*detail.g),rock,smoothstep(.01,.64,high+detail.g*.35));
 #ifdef SNOW
 vec2 facet=vec2(P.x*.012+P.z*.009,P.y*.005+P.x*.003);
 vec3 fissures=texture2D(noiseTex,facet+detail.rg*.04).rgb;
 float relief=.56*n.y+.83*(fissures.g-.5)+.59*(detail.r-.5)+.62*(fine.g-.5);
 float blanket=smoothstep(.28,.55,relief+.36*smoothstep(90.,310.,P.y));
 vec3 snowLight=mix(vec3(.47,.58,.76),vec3(1.,.94,.86),lit);
 rock=mix(rock*.79,snowLight*(.84+.22*fissures.r),blanket);
 fog=mix(fog,vec3(.50,.66,.81),.52*(1.-dark));
 #endif
 rock*=mix(vec3(1.),vec3(.22,.27,.38),dark);
 float amount=sat(.29+.25*C.y+.21*(1.-high)+.12*dot(d,sunDir)+.07*detail.b);
 #ifdef SNOW
 amount=sat(amount*.68+.12*(1.-C.x));
 #endif
 gl_FragColor=vec4(mix(rock,fog,amount),1.);}`})
 spatialMesh(g,m,240,Infinity,true).renderOrder=2
}
function billboardGeo(count){
 const pos=[],uv=[],index=[]
 for(let i=0;i<count;i++){
  let a=PI*i/count,x=.5*cos(a),z=.5*sin(a),k=i*4
  pos.push(-x,0,-z,x,0,z,x,1,z,-x,1,-z)
  uv.push(0,0,1,0,1,1,0,1)
  index.push(k,k+1,k+2,k,k+2,k+3)
 }
 let g=new T.BufferGeometry();g.setIndex(index)
 g.setAttribute('position',new T.Float32BufferAttribute(pos,3))
 g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.computeVertexNormals()
 return g
}
function foliage(tex,cutoff=.38){
 return new T.ShaderMaterial({uniforms:{...skyU,map:{value:tex},cutoff:{value:cutoff}},side:T.DoubleSide,
 vertexShader:`varying vec2 st;varying vec3 P,C;
 void main(){
  P=(instanceMatrix*vec4(position,1.)).xyz;st=uv;
  C=instanceColor;gl_Position=projectionMatrix*viewMatrix*vec4(P,1.);
 }`,
 fragmentShader:sharedGL+`
 uniform sampler2D map;uniform float cutoff; varying vec2 st;varying vec3 P,C;
 void main(){
  vec4 c=texture2D(map,st);
  float dither=fract(52.982*fract(dot(gl_FragCoord.xy,vec2(.06711,.005837))));
  if(c.a<cutoff+.21*(dither-.5))discard;
  vec3 d=P-cameraPosition;
  float r=length(d);
  vec3 base=sqrt(c.rgb*C);
  base*=mix(vec3(1.,.924,.78),vec3(.22,.31,.47),dark);
  base+=vec3(.24,.115,.046)*pow(max(0.,dot(d/r,sunDir)),6.)*(1.-dark);
  gl_FragColor=vec4(haze(base,d/r,r),1.);
 }`})
}
function crown(){
 let map=canvasTex(384,768,(g,w,h)=>{
  for(let j of [-1,1])for(let i=0;i<94;i++){
   let k=sample(.15,.99),y=(1-k)*h,wid=j*(.23+.74*sin(k*PI))*sample(139,194),bend=sample(48,120)
   g.beginPath();g.moveTo(192,y);g.quadraticCurveTo(192+wid*.64,y+7,192+wid,y-bend)
   g.quadraticCurveTo(192+wid*.65,y-7,192,y-14)
   let l=sample(18,37)+k*5
   g.fillStyle='hsl('+sample(78,119)+',46%,'+l+'%)';g.fill()
  }
  g.fillStyle='#939648';g.beginPath();g.moveTo(182,h);g.lineTo(202,h);g.lineTo(192,0);g.fill()
 })
 const points=[],uv=[],idx=[]
 for(let j=0;j<18;j++){
  let a=j*2.4,h=j/17,len=sample(4.1,5.)*(1-h*.43),k0=points.length/3
  for(let i=0;i<=5;i++){
   let t=i/5,r=len*t,y=t*(3.3+2.5*h)-t*t*(6.2-3.0*h)
   for(let s=-1;s<=1;s++){
    let w=s*(.32+.42*sin(PI*t))
    points.push(cos(a)*r-sin(a)*w,y-abs(w)*.48,sin(a)*r+cos(a)*w)
    uv.push((s+1)/2,t)
    if(i&&s>-1){let k=k0+i*3+s+1;idx.push(k-4,k-1,k,k,k-3,k-4)}
   }
  }
 }
 let g=new T.BufferGeometry();g.setIndex(idx);g.setAttribute('position',new T.Float32BufferAttribute(points,3))
 g.setAttribute('uv',new T.Float32BufferAttribute(uv,2))
 scatter(g,foliage(map,.22),palms,[138,222,310])
}
function grove(){
 const pineMap=canvasTex(512,1024,(g,w,h)=>{
  g.fillStyle='#503a2e';g.beginPath();g.moveTo(240,h);g.lineTo(256,0);g.lineTo(272,h);g.fill()
  for(let i=0;i<152;i++){
   let t=1-i/152,x=256,y=20+t*812,j=i%2?1:-1
   let length=sample(110,241)*t**.8+6,b=sample(-23,87)
   for(let k=0;k<=38;k++){
    let z=k/38,v=x+length*j*z,m=y+(b+165*(1-z))*z
    g.fillStyle='hsl('+sample(105,157)+',31%,'+(sample(9,20)+z*7+8*(1-t))+ '%)'
    for(let q=0;q<3;q++){
     let f=sample(-12,12)
     g.beginPath();g.moveTo(v-9,m+f+4);g.lineTo(v+8,m+f+5)
     g.lineTo(v+sample(-17,18),m+f-sample(13,51));g.fill()
    }
   }
  }
 })
 scatter(billboardGeo(3),foliage(pineMap,.34),firs,[170,278,367])
 const shrub=canvasTex(384,256,(g,w,h)=>{
  for(let i=0;i<120;i++){
   let a=sample(-1,1),x=192+153*a,y=198-sqrt(1-a*a)*sample(14,156)
   for(let j=0;j<54;j++){
    let k=sample(-34,34)
    g.fillStyle='hsl('+sample(69,128)+',38%,'+(sample(13,31)-k*.24+9-y*.035)+'%)'
    g.beginPath();g.ellipse(x+sample(-36,36),y+k,4,9,sample(-2,2),0,TAU);g.fill()
   }
  }
 })
 scatter(billboardGeo(3),foliage(shrub),bushes,[98,180,244])
 const grass=canvasTex(512,128,(g,w,h)=>{
  for(let i=0;i<630;i++){
   let x=sample(0,w),y=127-(.42+.45*sin(x*.027)**2)*sample(14,134)
   let u=x+sample(-19,36)
   g.beginPath();g.moveTo(x-4,128);g.quadraticCurveTo(x,93,u,y)
   g.lineTo(x+4,128);g.fillStyle='hsl('+sample(56,103)+',38%,'+sample(17,43)+'%)';g.fill()
   if(i%23===1){g.fillStyle='#faed9c';g.fillRect(u,y,5,7)}
  }
 })
 for(let t of tracks)for(let s=0;s<t.len;s+=sample(1,3.3))for(let sign of [-1,1]){
  let p=at(s,sign*((t===main?8.43:6.96)+sample(.19,5.2)),t)
  if(p.y>2&&near(p.x,p.z).d>(t===main?8.27:6.8))
   placement(verge,p.x,p.y-.19,p.z,sample(1.4,3.8),sample(.43,.84),1,sample(-.53,.53)-p.a+PI/2)
 }
 scatter(billboardGeo(2),foliage(grass,.24),verge,[27,55,76])
}
// Instanced glass, frame, sunshades, roof parapets and room lights.
function facades(){
 const material=new T.ShaderMaterial({uniforms:skyU,
 vertexShader:`varying vec3 P,N,C;varying vec2 st;varying float seed;
 void main(){
  P=(instanceMatrix*vec4(position,1.)).xyz;
  N=normal;C=sqrt(instanceColor);
  st=uv*vec2(floor(mix(length(instanceMatrix[0].xyz),length(instanceMatrix[2].xyz),abs(normal.x))/2.35),floor(length(instanceMatrix[1].xyz)/3.5+.5));
  seed=instanceMatrix[3].x;
  gl_Position=projectionMatrix*viewMatrix*vec4(P,1.);
 }`,
 fragmentShader:sharedGL+`varying vec3 P,N,C;varying vec2 st;varying float seed;
 void main(){
  vec3 ray=P-cameraPosition;float dist=length(ray);vec3 d=ray/dist;
  vec2 p=fract(st),q=min(p,1.-p);
  float room=fract(sin(dot(floor(st),vec2(29.44,43.12))+seed)*1403.);
  float trim=step(.053,q.x)*step(.136,q.y)*(1.-step(.485,q.x));
  float tint=fract(sin(seed)*21.);
  float sun=sat(dot(N,sunDir));
  vec3 wall=C*(.55+.42*sun);
  wall*=.69+.32*step(.14,p.y);
  wall*=mix(vec3(1.),vec3(.29,.34,.5),dark);
  vec3 pane=mix(vec3(.061,.096,.145),vec3(.19,.269,.32),room)+clouds(reflect(d,N))*(.35+.24*sun);
  pane*=.72+.28*step(p.y,.71);
  pane+=vec3(1.,.6,.32)*(.09+dark*.93)*step(.59,room)*(.78+room*.26);
  vec3 c=mix(wall,pane,trim*(1.-abs(N.y)));
  c+=mix(vec3(.42,.12,.08),vec3(.02,.32,.52),tint)*step(.983,p.y)*dark;
  gl_FragColor=vec4(haze(c,d,dist),1.);
 }`})
 // The far facade replaces each block of towers with its skyline envelope.
 const blocks=new Map()
 towers.forEach(([m,c],i)=>{
  const a=m.elements,key=cell(floor(a[12]/47),floor(a[14]/47))
  if(!blocks.has(key))blocks.set(key,{box:new T.Box3(),color:new Color(0),ids:[],close:false})
  const block=blocks.get(key)
  block.ids.push(i);block.color.add(c)
  block.box.union(new T.Box3(new V(-.5,-.5,-.5),new V(.5,.5,.5)).applyMatrix4(m))
 })
 const skyline=[],close=new Uint8Array(towers.length),cells=[...blocks.values()]
 for(const {box,color,ids} of cells){
  const c=box.getCenter(new V()),s=box.getSize(new V())
  placement(skyline,c.x,c.y,c.z,s.x,s.y,s.z,0,0,0,color.multiplyScalar(1/ids.length))
 }
 chunks.push((_frustum,eye)=>{
  for(const block of cells){
   block.close=block.box.distanceToPoint(eye)<[167,252,361][level]+(block.close?14:0)
   for(const i of block.ids)close[i]=+block.close
  }
 })
 scatter(cube,material,towers,[237,365,495],i=>close[i])
 scatter(cube,material,skyline,[278,402,540],i=>!cells[i].close)
}

// Flared base and ridged bark. The same stem is reused across the beach.
function palmStem(){
 const g=new T.CylinderGeometry(.81,1.13,1,7,10,false)
 let v=g.attributes.position,colors=[]
 for(let i=0;i<v.count;i++){
  const t=v.getY(i)+.5,ratio=1+.8*exp(-t*16)+.28*sin(t*4.9)+.8*exp((t-1)*18)
  v.setX(i,v.getX(i)*ratio)
  v.setZ(i,v.getZ(i)*ratio+.86*t*(t-1))
  const k=.71+.25*cos(PI*10*t)
  colors.push(k,k,k)
 }
 g.setAttribute('color',new T.Float32BufferAttribute(colors,3))
 g.computeVertexNormals()
 return g
}
