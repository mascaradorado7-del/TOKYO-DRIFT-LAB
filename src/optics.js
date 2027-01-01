// Render budgets are deliberately independent of the fixed physics substeps.
const optics={mirrorSize:384,mirrorRadius:200,occlusion:.24,shutter:.34,scatter:.21}
const filmSize=new T.Vector2(),sunScreen=new V(),mirrorCamera=new T.PerspectiveCamera()
let lens=null,lakeTarget=null,postReady=false,lastMirror=-1
const lastEye=new V(),lastDirection=new V()
if(!liteMode){
 renderer.info.autoReset=false
 // Built-in materials and the game's custom shaders share a display RGB pass.
 T.ShaderChunk.colorspace_fragment='gl_FragColor=sRGBTransferOETF(gl_FragColor);'
}
function renderLake(){
 mirrorMix.value=0
 if(!alpine||level<2||camera.position.y<.25)return
 let distance=Infinity
 for(const [x,z,w,d] of lakes){
  const a=camera.position.x-x,b=camera.position.z-z
  if(sceneFrustum.intersectsBox(new T.Box3(new V(x-w,0,z-d),new V(x+w,1,z+d))))
   distance=min(distance,(hypot(a/w,b/d)-1)*min(w,d))
 }
 if(distance>optics.mirrorRadius)return
 const dir=camera.getWorldDirection(new V())
 const mixAmount=1-smooth((distance-optics.mirrorRadius*.65)/(optics.mirrorRadius*.35))
 // Reuse the projected frame for small movements between reflection updates.
 if(lakeTarget&&lastMirror>=0&&elapsed>=lastMirror&&elapsed-lastMirror<.07&&
   lastEye.distanceToSquared(camera.position)<4&&dir.dot(lastDirection)>.999){
  mirrorMix.value=mixAmount
  return
 }
 lastMirror=elapsed;lastEye.copy(camera.position);lastDirection.copy(dir)
 if(!lakeTarget)lakeTarget=new T.WebGLRenderTarget(optics.mirrorSize,Math.round(optics.mirrorSize*.5625))
 const c=mirrorCamera
 c.copy(camera);c.position.y*=-1
 c.up.set(0,-1,0)
 const direction=camera.getWorldDirection(new V());direction.y*=-1
 c.lookAt(direction.add(c.position));c.updateMatrixWorld(true)
 lakeMatrix.value.multiplyMatrices(c.projectionMatrix,c.matrixWorldInverse)
 // The GT is on the road, above the near bank. Skip it in the distant water pass.
 const visible=hero.root.visible
 hero.root.visible=false
 sea.visible=false
 renderer.setRenderTarget(lakeTarget)
 renderer.render(world,c)
 renderer.setRenderTarget(null)
 hero.root.visible=visible
 sea.visible=true
 lakeView.value=lakeTarget.texture
 mirrorMix.value=mixAmount
}
function makeLens(){
 const target=new T.WebGLRenderTarget(1,1)
 target.depthTexture=new T.DepthTexture(1,1,T.UnsignedIntType)
 const scene=new T.Scene(),quadCamera=new T.Camera()
 const uniforms={colorFrame:{value:target.texture},depthFrame:{value:target.depthTexture},
  previous:{value:new T.Matrix4()},inverseVP:{value:new T.Matrix4()},sun:{value:sunScreen},
  dimensions:{value:filmSize},shutter:{value:0},strength:{value:optics.occlusion},rays:{value:optics.scatter},dark:skyU.dark}
 const shader=new T.ShaderMaterial({uniforms,depthWrite:false,depthTest:false,
 vertexShader:`varying vec2 st;
 void main(){st=uv;gl_Position=vec4(position.xy,0.,1.);}`,
 fragmentShader:`
 varying vec2 st;
 uniform sampler2D colorFrame,depthFrame;
 uniform mat4 inverseVP,previous;
 uniform vec3 sun;
 uniform vec2 dimensions;
 uniform float dark,strength,shutter,rays;
 float linearDepth(float z){return .12/(1.-z*(1.-.12/3400.));}
 float depth(vec2 xy){return linearDepth(texture2D(depthFrame,xy).r);}
 void main(){
  vec3 col=texture2D(colorFrame,st).rgb;
  float z=texture2D(depthFrame,st).r,dist=linearDepth(z);
  vec2 px=1./dimensions;
  if(dist<55.){
   // Opposite depth pairs reject flat slopes and sky discontinuities.
   vec2 stepUV=px*clamp(dimensions.y*.20/dist,2.,19.);
   float ao=0.;
   for(int i=0;i<4;i++){
    float angle=float(i)*.785398;
    vec2 offset=stepUV*vec2(cos(angle),sin(angle));
    vec2 dz=dist-vec2(depth(st+offset),depth(st-offset));
    vec2 nearby=smoothstep(vec2(.035),vec2(.29),dz)*(1.-smoothstep(vec2(.46),vec2(1.25),dz));
    ao+=max(nearby.x,nearby.y)*smoothstep(.018,.15,dz.x+dz.y);
   }
   col*=1.-ao*strength*.25;
  }
  // Sample behind the current pixel according to camera motion. Exclude the
  // chase car and reject foreground samples in the background blur.
  if(shutter>0.&&dist>11.){
   vec4 old=previous*inverseVP*vec4(st*2.-1.,z*2.-1.,1.);
   vec2 velocity=clamp((old.xy/old.w*.5+.5-st)*shutter,vec2(-.035),vec2(.035));
   float weight=1.;
   for(int i=1;i<=4;i++){
    vec2 uv=st+velocity*(float(i)*.25);
    float valid=step(10.,depth(uv));
    col+=texture2D(colorFrame,uv).rgb*valid;weight+=valid;
   }
   col/=weight;
  }
  if(sun.z>0.&&dark<.5){
   vec2 dir=sun.xy-st;
   float light=0.;
   for(int i=0;i<8;i++){
    vec2 uv=st+dir*(.115*float(i)+.08);
    light+=smoothstep(1150.,1540.,depth(uv));
   }
   col+=vec3(1.,.73,.45)*light*.125*rays*exp(-length(dir)*3.5);
  }
  // Cool shadows, warm highlights and a small highlight diffusion kernel.
  vec3 glow=vec3(0.);
  for(int i=0;i<4;i++){
   vec2 uv=st+px*vec2(i<2?-3.:3.,mod(float(i),2.)*6.-3.);
   glow+=max(texture2D(colorFrame,uv).rgb-.79,0.);
  }
  col+=glow*mix(.073,.19,dark);
  col=(col-.42)*1.046+.42;
  col+=vec3(-.012,.009,.026)*(1.-col);
  col*=1.-.26*dot(st-.5,st-.5);
  gl_FragColor=vec4(col,1.);
 }`})
 const quad=new T.Mesh(new T.PlaneGeometry(2,2),shader)
 quad.frustumCulled=false;scene.add(quad)
 return {target,uniforms,scene,quadCamera}
}
function renderScene(dt){
 if(liteMode){renderer.render(world,camera);return}
 renderer.info.reset()
 if(showStats){
  let count=0
  world.traverseVisible(o=>{
   if(!o.geometry||o.geometry.drawRange.count===0)return
   if(o.frustumCulled&&!sceneFrustum.intersectsObject(o))return
   count+=o.isInstancedMesh?o.count:1
  })
  renderer.info.render.visible=count
 }
 renderLake()
 if(level!==2||!renderer.capabilities.isWebGL2){
  if(lens){lens.target.dispose();lens.scene.children[0].material.dispose();lens.scene.children[0].geometry.dispose();lens=null}
  if(lakeTarget&&level!==2){lakeTarget.dispose();lakeTarget=null;lakeView.value=null}
  postReady=false
  renderer.render(world,camera);return
 }
 if(!lens)lens=makeLens()
 const {target,scene,quadCamera,uniforms:u}=lens
 renderer.getDrawingBufferSize(filmSize)
 target.setSize(filmSize.x,filmSize.y)
 u.inverseVP.value.copy(projView).invert()
 const active=mode==='drive'&&!rewinding&&dt>0
 u.shutter.value=active&&postReady?optics.shutter*smooth((abs(p.v)-20)/29)*min(1,.024/dt):0
 postReady=active
 sunScreen.copy(skyU.sunDir.value).multiplyScalar(900).add(camera.position).project(camera)
 sunScreen.x=.5+.5*sunScreen.x;sunScreen.y=.5+.5*sunScreen.y
 sunScreen.z=sunScreen.z<1&&sunScreen.x>0&&sunScreen.x<1&&sunScreen.y>0&&sunScreen.y<1?1:0
 renderer.setRenderTarget(target)
 renderer.render(world,camera)
 renderer.setRenderTarget(null)
 renderer.render(scene,quadCamera)
 u.previous.value.copy(projView)
}
