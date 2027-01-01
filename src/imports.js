// Binary data embedded in the offline HTML. Only selected detail levels expand.
function binary(id){
 const bytes=atob($(id).textContent.trim()),out=new Uint8Array(bytes.length)
 for(let i=0;i<bytes.length;i++)out[i]=bytes.charCodeAt(i)
 return out.buffer
}
const gtCache=[]
function gtGeometry(lod){
 if(gtCache[lod])return gtCache[lod]
 const b=binary('gt'+lod),n=new DataView(b).getUint32(0,true),g=new T.BufferGeometry()
 const normals=new Int8Array(b,4+12*n,4*n),part=new Uint8Array(n*2),normal=new Int8Array(3*n)
 for(let i=0;i<n;i++){
  for(let k=0;k<3;k++)normal[3*i+k]=normals[i*4+k]
  part[2*i+1]=normals[i*4+3]
 }
 g.setAttribute('position',new T.BufferAttribute(new Float32Array(b,4,n*3),3))
 g.setAttribute('normal',new T.BufferAttribute(normal,3,true))
 g.setAttribute('uv',new T.BufferAttribute(new Uint16Array(b,4+16*n,n*2),2,true))
 g.setAttribute('part',new T.BufferAttribute(part,2))
 g.setIndex(new T.BufferAttribute(new Uint32Array(b,4+20*n),1))
 g.computeBoundingSphere()
 return gtCache[lod]=g
}
function gtMaps(){
 const maps={}
 for(let id of ['paint','orm','normal']){
  const tex=baked('gt-'+id)
  tex.flipY=false
  maps['gt_'+id]={value:tex}
 }
 return maps
}
// Evaluate tangent space from UV gradients after wheel and chassis transforms.
const gtSurface=`
 uniform sampler2D gt_paint,gt_normal,gt_orm;
 varying vec2 gtUV;
 vec3 gtFinish(vec3 n,vec3 eye){
  vec3 dx=dFdx(W),dy=dFdy(W);
  vec2 s=dFdx(gtUV),t=dFdy(gtUV);
  vec3 a=cross(dy,n),b=cross(n,dx);
  vec3 u=a*s.x+b*t.x,v=a*s.y+b*t.y;
  float k=inversesqrt(max(1e-18,max(dot(u,u),dot(v,v))));
  vec3 normalMap=texture2D(gt_normal,gtUV).rgb*2.-1.;
  n=normalize(n*max(.12,normalMap.z)+.67*k*(u*normalMap.x+v*normalMap.y));
  vec3 orm=texture2D(gt_orm,gtUV).rgb;
  vec3 tex=texture2D(gt_paint,gtUV).rgb;
  float enamel=smoothstep(.42,.83,min(tex.r,min(tex.g,tex.b)));
  vec3 base=pow(tex,vec3(2.2))*mix(vec3(1.),pigment*1.24,enamel);
  float rough=mix(clamp(orm.g,.19,.92),.265,enamel);
  vec3 c=material(n,eye,base,mix(orm.b,.17,enamel),rough,enamel,orm.r*.74+.26);
  float tail=smoothstep(2.,2.21,local.z)*smoothstep(.12,.36,tex.r-tex.g);
  c+=tail*vec3(.68,.022,.012)*(.24+.65*dark+pose.z);
  return c;
 }`
