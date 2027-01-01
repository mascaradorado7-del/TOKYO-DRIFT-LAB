// A single indexed buffer for each surface. Bucket indices spatially once,
// then upload only when the set of visible tiles actually changes.
const chunks=[]
function spatialMesh(g,m,side,maxRange,skyline=false){
 const index=g.index.array,byTile=new Map(),pos=g.attributes.position
 const v=new V()
 for(let k=0;k<index.length;k+=3){
  const i=index[k],key=1024*floor(pos.getX(i)/side)+floor(pos.getZ(i)/side)
  if(!byTile.has(key))byTile.set(key,{box:new T.Box3(),idx:[],on:false})
  const t=byTile.get(key)
  for(let j=k;j<k+3;j++){t.idx.push(index[j]);t.box.expandByPoint(v.fromBufferAttribute(pos,index[j]))}
 }
 const tiles=[...byTile.values()]
 for(const t of tiles){
  t.box.expandByScalar(.64)
  t.idx=new index.constructor(t.idx)
 }
 g.index.setUsage(T.DynamicDrawUsage)
 const mesh=add(g,m);mesh.frustumCulled=false;g.setDrawRange(0,0)
 chunks.push((frustum,eye,limit)=>{
  let dirty=false
  for(let t of tiles){
   let inside=(skyline||t.box.distanceToPoint(eye)<min(limit,maxRange))&&frustum.intersectsBox(t.box)
   if(inside!==t.on){t.on=inside;dirty=true}
  }
  if(!dirty)return
  let offset=0
  for(let t of tiles)if(t.on){index.set(t.idx,offset);offset+=t.idx.length}
  g.setDrawRange(0,offset)
  g.index.clearUpdateRanges()
  if(offset)g.index.addUpdateRange(0,offset)
  g.index.needsUpdate=true
 })
 return mesh
}
const sceneFrustum=new T.Frustum(),projView=new T.Matrix4()
function streamGeometry(){
 if(liteMode)return
 camera.updateMatrixWorld(true)
 sceneFrustum.setFromProjectionMatrix(projView.multiplyMatrices(camera.projectionMatrix,camera.matrixWorldInverse))
 for(let update of chunks)update(sceneFrustum,camera.position,renderPlan().range)
}
function surfaceMaterial(isRoad){
 return new T.ShaderMaterial({
  defines:alpine?{SNOW:1}:{},uniforms:{...skyU,atlas,head},side:T.DoubleSide,
  vertexShader:`attribute vec4 road;varying vec4 params; varying vec3 P;varying vec3 N;
  void main(){
   params=road;P=position;N=normal;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);
  }`,
  fragmentShader:sharedGL+brdfGL+`
  uniform sampler2D atlas;
  uniform vec4 head;
  varying vec4 params;
  varying vec3 P,N;
  void main(){
   if(cameraPosition.y<0.&&P.y<0.)discard;
   vec3 ray=P-cameraPosition;float dist=length(ray);vec3 d=ray/dist;
   vec3 normal=normalize(N);if(normal.y<0.)normal=-normal;
   vec2 mask=texture2D(atlas,P.xz*(${alpine?'.91':'1.94'}/2048.)+.5).rg;
   vec2 diff=P.xz-head.xy;
   float f=dot(diff,head.zw),s=abs(dot(diff,vec2(head.w,-head.z)));
   float beam=(1.-smoothstep(.75+max(.0,f)*.12,1.5+max(.0,f)*.48,s))*smoothstep(1.7,5.,f)*(1.-smoothstep(6.,39.,f));
   float tail=exp(-abs(f+2.4)*1.6-abs(s-.72)*1.7);
   float ao=mix(mask.r,1.,smoothstep(111.,215.,dist));
   // Contact and long, soft cast shadow across both road and dirt.
   vec2 ground=diff+vec2(1.26,.63);
   vec2 q=vec2(dot(ground,head.zw),dot(ground,vec2(head.w,-head.z)));
   float penumbra=length(max(abs(q)-vec2(1.84,.86),0.));
   ao*=1.-.57*(1.-smoothstep(.04,.59,penumbra))*(1.-dark);
   float lighting=clamp(.61+.86*dot(normal,normalize(vec3(.85,.62,.43))),.37,1.1);
   vec3 base;
   `+(isRoad?`
    vec2 st=params.xy;
    float across=abs(st.x),edge=params.z-across;
    float markings=params.w;
    vec3 det=texture2D(noiseTex,st*vec2(.135,.124)).rgb;
    vec3 patches=texture2D(noiseTex,st*.031).rgb;
    float gran=det.r-.5+(patches.g-.5)*.44;
    float band=sin((across-.11)*3.276);
    float ruts=pow(abs(band),3.)*(1.-smoothstep(.0,1.,abs(across-3.)-1.8));
    float grooves=texture2D(noiseTex,st*vec2(.36,.014)).b;
    float wear=.95+gran*.53+(grooves-.5)*.27-.155*ruts;
    base=mix(vec3(.263,.269,.278),vec3(.33,.318,.296),patches.b)*wear;
    float feather=clamp(fwidth(st.x)*.65,.012,.3);
    float line=1.-smoothstep(.072-feather*.5,.102+feather,abs(edge-.34));
    float dash=1.-smoothstep(.063-feather,.091+feather,across);
    float period=abs(fract(st.y/7.4)-.5);
    dash*=1.-smoothstep(.18,.205+min(.16,fwidth(st.y)*.022),period);
    vec3 white=vec3(.855,.836,.757),amber=vec3(.98,.708,.244);
    float grit=clamp(.94+(det.r-.4)*.72-(patches.b-.5)*.43,.36,1.);
    base=mix(base,white,line*markings*grit);
    base=mix(base,amber,dash*markings*grit);
    float shoulder=(1.-smoothstep(-.03,.04,edge))*markings;
    float blocks=smoothstep(.46,.54,fract(st.y/3.8));
    vec3 curb=mix(vec3(.64,.201,.12),white,blocks);
    vec3 edgeMix=mix(curb,vec3(.37,.347,.3),smoothstep(.47,.54,-edge));
    base=mix(base,edgeMix*grit,shoulder*.94);
    base*=1.-.24*smoothstep(.6,.83,-edge)*markings;
    // Micro-normal and roughness use separate channels of the road texture.
    vec3 n=normalize(normal+vec3(det.b-.5,0.,grooves-.5)*.115);
    vec3 h=normalize(sunDir-d);
    float nv=max(.015,sat(dot(-d,n))),nl=sat(dot(n,sunDir));
    float rough=clamp(.73+.21*gran-.17*ruts+.15*shoulder,.36,.93);
    vec3 f0=vec3(.035);
    vec3 spec=schlick(f0,sat(dot(-d,h)));
    vec3 albedo=base*base;
    vec3 beamBRDF=(1.-spec)*albedo*.31831+spec*ggx(nv,nl,sat(dot(h,n)),rough);
    vec3 sunLight=beamBRDF*nl*vec3(3.52,2.65,1.89)*ao;
    vec3 skyLight=albedo*mix(vec3(.23,.29,.43),vec3(.66,.66,.69),ao);
    vec3 reflection=(f0+(1.-rough-f0)*fifth(1.-nv))*vec3(.18,.173,.174)*ao;
    base=displayRGB((sunLight+skyLight+reflection)*mix(vec3(1.),vec3(.09,.15,.3),dark));
    base+=dark*mask.g*vec3(.45,.326,.211)*(1.55+gran);
   `:`
    vec3 micro=texture2D(noiseTex,P.xz*.157).rgb;
    vec3 macro=texture2D(noiseTex,P.xz*.0136).rgb;
    float sand=1.-smoothstep(2.33,4.6,P.y+macro.g-.6);
    float slope=smoothstep(.08,.3,1.-normal.y+.15*(macro.g-.5));
    float stain=smoothstep(.22,.89,macro.g);
    vec3 grass=mix(vec3(.159,.228,.113),vec3(.557,.542,.246),stain);
    grass=mix(grass,vec3(.303,.287,.255),slope);
    base=mix(grass,vec3(.824,.712,.581),sand);
    base*=.61+micro.g*.63+macro.r*.12;
    #ifdef SNOW
    float drift=smoothstep(27.,47.,P.y+macro.b*19.-12.*slope);
    float crevice=texture2D(noiseTex,P.xz*.045+P.y*.008).g;
    float frost=smoothstep(.46,.79,macro.r*.65+stain*.35);
    vec3 stone=mix(vec3(.135,.181,.218),vec3(.42,.45,.47),macro.g)*(.47+.83*micro.g);
    vec3 snow=mix(vec3(.65,.78,.88),vec3(1.,.98,.97),lighting*macro.r+.25);
    base=mix(mix(base*vec3(.79,.98,1.14),stone,slope),snow,clamp(.16*frost+drift*(1.-slope*smoothstep(.2,.76,macro.g*.48+crevice*.52)),0.,1.));
    #endif
    base*=mix(.39,1.,ao)*lighting;
    base*=mix(vec3(1.),vec3(.195,.309,.524),dark);
    base+=dark*mask.g*vec3(.315,.218,.127);
   `)+`
   vec3 lit=vec3(.44,.47,.49)*beam*dark+vec3(.19,.014,.001)*tail*dark;
   base+=lit*(base*3.1+.54);
   gl_FragColor=vec4(haze(base,d,dist),1.);
  }`})
}
if(!liteMode){
 if(alpine)alpineLand(surfaceMaterial(false))
 else{
 const land=new T.PlaneGeometry(1040,930,200,180);land.rotateX(-PI/2)
 const xyz=land.attributes.position
 for(let i=0;i<xyz.count;i++){
  let x=xyz.getX(i),z=xyz.getZ(i)
  let depress=1.-smooth((near(x,z).d-7.45)/3.2)
  xyz.setY(i,terrain(x,z)-depress*.073)
 }
 land.computeVertexNormals()
 land.setAttribute('road',new T.BufferAttribute(new Float32Array(xyz.count*4),4))
 spatialMesh(land,surfaceMaterial(false),85,690).renderOrder=1
 }
 const positions=[],indices=[],road=[]
 for(let tr of tracks){
  let width=tr===main?7.2:5.7,offset=positions.length/3
  let n=8
  for(let i=0;i<=tr.n;i++){
   let p=tr.pts[i],junction=1
   for(let other of tracks)if(tr!==other)junction=min(junction,smooth((near(p.x,p.z,other).d-7.8)/4.8))
   for(let k=0;k<=n;k++){
    let side=(k*2/n-1)*(width+.83)
    const x=p.x+cos(p.a)*side,z=p.z+sin(p.a)*side
    const drop=smooth((abs(side)-width-.13)/.7)*.14* junction
    positions.push(x,terrain(x,z)+(tr===main?.153:tr===hills?.129:.107)-drop,z)
    road.push(side,p.s,width,junction)
    if(i&&k){
     let e=offset+i*(n+1)+k,b=e-n-1
     indices.push(b-1,b,e,e,e-1,b-1)
    }
   }
  }
 }
 let g=new T.BufferGeometry()
 g.setIndex(indices);g.setAttribute('position',new T.Float32BufferAttribute(positions,3))
 g.setAttribute('road',new T.Float32BufferAttribute(road,4))
 g.computeVertexNormals()
 spatialMesh(g,surfaceMaterial(true),62,580)
}
// Keep deterministic placements compatible with 3.1 and identical in both renderers.
for(let i=0;i<263*235;i++)rand()
