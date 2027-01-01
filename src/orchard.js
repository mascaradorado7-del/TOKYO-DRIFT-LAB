// The uploaded Tripo tree has a single grey material and no UV set.
const blossoms=[],blockers=[]
function cherry(x,z,f=1){
 const h=8.1*f,y=terrain(x,z)
 if(y<1||near(x,z).d<9.9||nearby(solids,x,z).some(o=>hypot(o.x-x,o.z-z)<o.r+3))return
 obstacle(x,z,.49)
 if(liteMode)return
 placement(blossoms,x,y-.27,z,h,h,h,sample(0,TAU),0,0,sample()<.5?0xffeeee:0xffffff)
 shade(x,z,h*.61,.55,'tree')
 const cx=x-h*.83,cz=z-h*.42
 const pen=brush.createRadialGradient(cx,cz,.01,cx,cz,h*.55)
 pen.addColorStop(0,'#23112b91');pen.addColorStop(.7,'#23112b62');pen.addColorStop(1,'#23112b00')
 brush.fillStyle=pen;brush.fillRect(cx-h,cz-h,2*h,2*h)
}
function drawOrchard(){
 if(!blossoms.length)return
 const b=binary('sakura'),g=new T.BufferGeometry()
 g.setAttribute('position',new T.BufferAttribute(new Float32Array(b,0,6290*3),3))
 g.setAttribute('normal',new T.BufferAttribute(new Float32Array(b,75480,6290*3),3))
 g.setIndex(new T.BufferAttribute(new Uint16Array(b,150960),1))
 const m=new T.ShaderMaterial({uniforms:skyU,side:T.DoubleSide,
 vertexShader:`varying vec3 P,N,C,Q;
 void main(){
 Q=position;P=(instanceMatrix*vec4(position,1.)).xyz;
 N=normalize(mat3(instanceMatrix)*normal);C=instanceColor;
 gl_Position=projectionMatrix*viewMatrix*vec4(P,1.);
 }`,
 fragmentShader:sharedGL+`
 varying vec3 P,N,C,Q;
 void main(){
 vec3 ray=P-cameraPosition,n=normalize(N);
 vec3 a=texture2D(noiseTex,(P.xy+P.z*.51)*.68).rgb;
 float wood=smoothstep(.205,.287,Q.y+a.r*.05);
 vec3 petal=mix(vec3(.74,.17,.32),vec3(1.,.87,.91),clamp(a.g*.8+Q.y*.67-.22,0.,1.));
 vec3 c=mix(vec3(.29,.15,.134)*(.53+a.r),petal,wood);
 c*=C*(.62+.34*abs(dot(n,sunDir))+.22*Q.y+.2*(a.b-.5));
 c*=mix(vec3(1.,.97,.99),vec3(.38,.29,.51),dark);
 gl_FragColor=vec4(haze(c,normalize(ray),length(ray)),1.);
 }`})
 const proxy=baked('blossom-card',true)
 proxy.colorSpace=T.SRGBColorSpace
 const active=new Uint8Array(blossoms.length)
 chunks.push((frustum,eye)=>{
  const limit=[30,49,75][level]
  blossoms.forEach(([matrix],i)=>{
   const e=matrix.elements
   active[i]=+(hypot(e[12]-eye.x,e[14]-eye.z)<limit+(active[i]?6:0))
  })
 })
 scatter(g,m,blossoms,[55,82,112],i=>active[i])
 scatter(billboardGeo(3),foliage(proxy,.31),blossoms,[155,255,385],i=>!active[i])
}
// Fully hidden bounds only. Project a bounding sphere's enclosing box onto
// an interior plane of an opaque tower. Partial overlaps stay visible.
function occluded(b,eye){
 const c=b.center,r=b.radius
 if(!blockers.length||r>16||eye.distanceToSquared(c)<65**2)return false
 const dx=c.x-eye.x,dz=c.z-eye.z
 const alongX=abs(dx)>abs(dz),len=alongX?dx:dz
 if(abs(len)<r+1)return false
 for(const o of blockers){
  const u=(alongX?o.x-eye.x:o.z-eye.z)/len
  if(u<.02||u>1-(r+1)/abs(len))continue
  const margin=r*u/(1-r/abs(len))
  const lateral=alongX?abs(eye.z+u*dz-o.z):abs(eye.x+u*dx-o.x)
  if(lateral+2*margin>(alongX?o.d:o.w))continue
  const y=eye.y+u*(c.y-eye.y),e=margin*(1+abs(c.y-eye.y)/abs(len))
  if(y-e>o.bottom&&y+e<o.top)return true
 }
 return false
}
// One GPU draw for petals and fine snow, with a fixed number of particles.
function alpineParticles(){
 const positions=new Float32Array(780*3)
 for(let i=0;i<positions.length;i++)positions[i]=sample()
 const g=new T.BufferGeometry()
 g.setAttribute('position',new T.BufferAttribute(positions,3))
 const center=new V(),amount={value:0}
 const m=new T.ShaderMaterial({uniforms:{...skyU,center:{value:center},amount},transparent:true,depthWrite:false,
 vertexShader:`uniform float time,amount;uniform vec3 center;varying float fade;
 void main(){
  vec3 local=position*vec3(48.,15.,48.);
  local+=vec3(time*.43+sin(time+position.x*32.)*.6,-time*(1.+position.y*.41),time*.69);
  vec3 extent=vec3(48.,15.,48.);
  vec3 v=mod(local-center+extent*.5,extent)-extent*.5;
  v.y+=4.;
  vec4 view=viewMatrix*vec4(center+v,1.);
  fade=amount*(1.-smoothstep(12.,23.,length(v)))*smoothstep(.8,4.,-view.z);
  gl_Position=projectionMatrix*view;
  gl_PointSize=clamp((24.+position.x*19.)/max(1.,-view.z),1.,7.);
 }`,
 fragmentShader:`uniform float dark;varying float fade;
 void main(){
  vec2 a=gl_PointCoord-.5;
  gl_FragColor=vec4(vec3(1.,.88,.93)*(1.-.5*dark),fade*(1.-smoothstep(.03,.25,dot(a,a))));
 }`})
 const motes=new T.Points(g,m);motes.frustumCulled=false;world.add(motes)
 chunks.push((_frustum,eye)=>{
  center.copy(eye)
  amount.value=.24+.42*smooth((eye.y-17)/18)
  motes.visible=level>0
  g.setDrawRange(0,level===2?780:340)
 })
}
if(alpine&&!liteMode)alpineParticles()
