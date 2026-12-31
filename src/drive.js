// Garage, local records and driving controls.
let assist=true,muted=false,ac,mixBus,eng,upper,air,filter,skid,brakeSrc;
let keys={},hero=heroes[0],p={},time=0,countdown=0,rank=6,next=1,collected=0;
let tip='',tipTimer=0,score=0,streak=0,driftClock=0,checkpointTime=0,resetBlock=0;
const detail=(id,t)=>{if($(id).textContent!==t)$(id).textContent=t}
const configs={cars:()=>model,modes:()=>choice,weather:()=>+night,paint:()=>paint};
const carColors=['Coral','Turquesa','Amarelo','Violeta','Branco','Azul','Jade','Solar','Aurora']
for(let i=0;i<paints.length;i++){
 const b=document.createElement('button');b.style.background='#'+new Color(paints[i]).getHexString()
 b.title=carColors[i];b.setAttribute('aria-label',carColors[i]);$('paint').appendChild(b)
}
for(let id of Object.keys(configs)){
 Array.from($(id).children).forEach((btn,i)=>btn.onclick=()=>{
 if(id==='paint'&&!unlocked(i)){detail('info',lockedHint[i-6]);return}
 if(id==='cars')model=i;if(id==='paint')paint=i;if(id==='weather')night=!!i;if(id==='modes')choice=i
 garage()
 })
}
const format=t=>{let m=round(t*100);return floor(m/6000)+':'+String(floor(m/100)%60).padStart(2,'0')+'.'+String(m%100).padStart(2,'0')}
function garage(){
 clearHistory();current=null;free=true;openReturn=null;nearbyEvent=null
 clearEffects();mode='garage';clearKeys();lighting();refreshPaint();finishTint.value=max(0,paint-5)
 $('medalRain').textContent=''
 for(let [id,f] of Object.entries(configs))Array.from($(id).children).forEach((b,i)=>b.classList.toggle('sel',i===f()))
 for(let h of heroes)h.root.visible=false
 hero=heroes[model];hero.paintMat.color.set(paints[paint]);hero.root.visible=true
 p={...at(34),road:true,v:0,steer:0};setPose(hero,p,0,true)
 bots.forEach(b=>b.mesh.root.visible=false);targets.forEach(o=>o.o.visible=false)
 gps(-1);assignGates()
 if(touch)document.querySelector('.hint').textContent='Arraste para olhar ao redor. Toque no mapa para escolher uma prova.'
 detail('info',['6 provas  /  7 cristais  /  direção livre', '5 rivais  /  '+(L/1000).toFixed(2).replace('.',',')+' km  /  14 portais','Maré alta  /  445 m  /  meta de 180 pontos'][choice])
 detail('enter',['ENTRAR NA ILHA','LARGAR','INICIAR DRIFT'][choice])
 detail('titleInfo','Festival Aurora GT   •   '+totalStars()+' / 18 estrelas')
 ui();sound()
}
function ui(){
 const garage=mode==='garage',active=mode==='drive'
 if(!liteMode&&garage!==wasGarage){wasGarage=garage;resize()}
 if(padScreen!==mode){padSlot=garage?4:0;padScreen=mode}
 $('measure').hidden=!garage;$('quality').hidden=!garage||liteMode
 $('turntable').hidden=liteMode
 $('renderMode').hidden=!garage;$('garage').hidden=!garage;$('hud').hidden=garage||mode==='map'
 detail('tipstrip',free?'M   MAPA       E   PROVA       ESPAÇO   DRIFT':'ESPAÇO   DRIFT       SHIFT   TURBO       Z   VOLTAR 3 S')
 for(let id of ['view','reset','pause','atlas'])$(id).hidden=!active
 $('rewind').hidden=!active||free;$('tools').hidden=mode==='map';$('atlas').hidden=!active||!free
 $('dialog').hidden=active||garage||mode==='map';$('touch').hidden=!active
 $('island').hidden=mode!=='map'
 $('assist').hidden=mode==='finish';$('restart').hidden=mode==='finish'||free;$('roam').hidden=free
 $('join').hidden=true
 detail('assist','ASSISTÊNCIA DE DIREÇÃO • '+(assist?'ON':'OFF'))
 detail('resume',mode==='finish'?'REPETIR PROVA':'CONTINUAR')
}
function flash(t,n=1.45){tip=t;tipTimer=n}
function launch(){
 if(choice===0){free=true;current=null;start()}
 else prepareRace(festivals[choice===1?0:1])
}
function start(worldPos=null,back=false){
 clearHistory();audio();clearKeys();mode='drive'
 if(!current)free=true
 time=score=streak=driftClock=checkpointTime=tipTimer=resetBlock=0
 combo=1;slideTime=0;segmentMax=0;lastSign=0;chain=0
 countdown=free?0:3;rank=6;next=1
 const spawn=free?(worldPos||mapStart()):course(-8)
 p={...spawn,road:true,v:0,steer:0,yaw:0,braking:false,boost:false,nitro:1,hit:0,drift:0,gear:1,rpm:.14,turn:0,progress:-8,slip:0}
 p.dir=p.a;nearbyEvent=null
 if(back&&openReturn){time=openReturn.time;p.nitro=openReturn.nitro}
 for(let b of bots){
  b.mesh.root.visible=runners()
  if(!runners())continue
  b.s=1+b.id*7.8;b.v=0;b.lane=(b.id%2===0?-1:1)*(2.15+(b.id%3)*.43);b.target=b.lane
  b.done=false;placeBot(b,0);setPose(b.mesh,b,0)
 }
 collected=0
 for(let [i,o] of targets.entries()){
  o.found=!!(gameSave.shards&(1<<i));o.o.visible=free&&!o.found;if(o.found)collected++
 }
 gps(free&&!back?1:-1)
 assignGates()
 if(free){invite();if(!back)flash('ILHA AURORA',1.6)}
 setPose(hero,p,0,true);snapCam();clearEffects();ui()
}
function pause(){
 if(mode==='map'){closeMap();return}
 if(mode==='drive'){
 mode='pause';dragX=null;clearKeys();detail('headline','Pausa')
 let text=free?'Explore a ilha. Toque em Mapa para escolher sua prova.':eventPoints()?'Faça drift entre os portais. Sustente a derrapagem para multiplicar seus pontos.':'Cruze os portais na ordem do mapa e ultrapasse os cinco rivais.'
 detail('result',text+'\n'+format(time)+'  /  '+(free?collected+' de 7 cristais':eventPoints()?floor(score+streak)+' pts':rank+'º lugar'))
 ui();sound()
 }else if(mode==='pause'){mode='drive';ui();audio()}
}
function finish(){
 mode='finish';clearKeys();dragX=null;commitDrift()
 const drift=eventPoints(),value=drift?floor(score):time
 const {medal,gained,isBest}=setRecord(current,value)
 celebrate(gained)
 const line=drift?value+' pts  /  '+format(time):format(value)+'  /  '+floor(score)+' pts de drift'
 detail('headline',drift?(medal?'Drift concluído':'Treino concluído'):rank===1?'Vitória!':rank+'º lugar')
 detail('result',current.name+'   '+medals(medal)+'\n'+line+'\n'+(isBest?'Novo recorde!':'Recorde • '+recordFor(current))+(gained?'   +'+gained+' ★':'')+(drift&&medal<3?'\nPróxima estrela • '+current.goals[medal]+' pts':'')+(canSave?'':'\nProgresso válido nesta sessão.'))
 ui();sound()
}
function respawn(penalty=true){
 if(mode!=='drive'||countdown>0||resetBlock>0||rewinding)return
 const a=free?near(p.x,p.z,null,true):null
 let progress=free?0:clamp(p.progress,(next-1)*stage()-8,next*stage()-14)
 let pos=free?at(a.s,0,a.tr):course(progress)
 if(free&&abs(delta(pos.a-p.a))>PI/2)pos.a=delta(pos.a+PI)
 Object.assign(p,pos,{v:0,dir:pos.a,yaw:0,steer:0,drift:0,road:true,hit:1,boost:false,progress})
 if(penalty){if(!free){time+=2;flash('RETORNO  +2 s')}else flash('DE VOLTA À PISTA')}
 resetBlock=.45;loseChain();setPose(hero,p,0,true);snapCam();clearEffects()
}
let combo=1,slideTime=0,segmentMax=0,lastSign=0,chain=0
function loseChain(){
 if(streak>=12)flash('COMBO PERDIDO',.86)
 streak=driftClock=slideTime=chain=lastSign=0;combo=1
}
function commitDrift(){
 if(streak>0)score+=streak
 streak=slideTime=driftClock=chain=lastSign=0;combo=1
}
function scoreDrift(dt,dirt){
 const slip=delta(p.a-p.dir),angle=abs(slip),zone=current&&eventPoints()
 p.slip=angle
 const activeZone=!zone||(p.progress>0&&p.progress>=segmentMax-1.2&&p.edge&&p.edge.d<=(current.tr===main?7.35:5.85)&&abs(delta(p.dir-p.edge.a))<1.25)
 if(zone)segmentMax=max(segmentMax,p.progress)
 if(dirt||p.hit>0||angle>1.49){loseChain();return}
 if(activeZone&&p.v>8&&angle>.158&&p.hit<=0){
  let dir=Math.sign(slip)
  if(dir!==lastSign&&lastSign!==0&&slideTime>.24)chain++
  lastSign=dir
  slideTime+=dt
  combo=min(4,1+.5*floor(slideTime/.8)+.5*chain)
  const speed=min(1.65,p.v/30)
  const form=clamp(angle/.79,.15,1.24)*clamp((1.5-angle)/.39)
  streak+=dt*530*speed*form*combo
  driftClock=1.05;p.nitro=clamp(p.nitro+dt*.13)
 }else if(streak>0&&(driftClock-=dt)<=0){
  if(streak>18&&tipTimer<=0)flash('+'+floor(streak)+' PTS',.8)
  commitDrift()
 }
}
function checkpoint(){
 let target=arches[next%current.checks].p,dx=p.x-target.x,dz=p.z-target.z
 let ahead=dx*sin(target.a)-dz*cos(target.a)
 if(hypot(dx,dz)<8.74&&ahead>-.6&&abs(delta(p.dir-target.a))<1.47&&p.v>0){
  next++;checkpointTime=time;if(!eventPoints())flash('PORTAL  '+(next-1)+' / '+current.checks,.66)
  p.nitro=clamp(p.nitro+.055)
 }
 if(runners())rank=1+bots.filter(b=>b.done||b.s>p.progress).length
 if(next>current.checks)finish()
}
function collect(){
 for(let [i,o] of targets.entries())if(!o.found&&hypot(o.p.x-p.x,o.p.z-p.z)<4.8){
  o.found=true;o.o.visible=false;collected++;p.nitro=1
  gameSave.shards|=1<<i;storeGame()
  flash(collected===7?'PINTURA JADE LIBERADA!':'CRISTAL  '+collected+' / 7',2)
 }
}
function clearKeys(){
 keys={};document.querySelectorAll('[data-k]').forEach(b=>b.classList.remove('held'))
}
const actions={rewind,play:launch,exit:garage,atlas:openMap,roam:returnWorld,join:()=>{if(nearbyEvent)prepareRace(nearbyEvent)},pause,reset:()=>respawn(),resume:()=>mode==='finish'?start():pause(),restart:()=>start(),
 view:()=>{farCam=(farCam+1)%3;flash(['PERSEGUIÇÃO','ABERTA','BAIXA'][farCam],.75)},
 assist:()=>{assist=!assist;ui()},sound:()=>{muted=!muted;detail('sound',muted?'SOM OFF':'SOM ON');if(!muted)audio();sound()}}
for(let [id,fn] of Object.entries(actions))$(id).onclick=fn
for(let b of document.querySelectorAll('[data-k]')){
 b.onpointerdown=e=>{e.preventDefault();b.setPointerCapture(e.pointerId);keys[b.dataset.k]=true;b.classList.add('held')}
 b.onlostpointercapture=()=>{keys[b.dataset.k]=false;b.classList.remove('held')}
}
oncontextmenu=e=>e.preventDefault()
function code(e){return ({ArrowUp:'w',ArrowDown:'s',ArrowLeft:'a',ArrowRight:'d'})[e.key]||e.key.toLowerCase()}
onkeydown=e=>{
 let k=code(e)
 if(!['a','d','w','s',' ','shift','c','r','z','p','escape','enter','m','e','tab','v'].includes(k))return
 e.preventDefault();if(e.repeat)return
 if(k==='p'||k==='escape')pause()
 else if(k==='tab'||k==='m'){if(mode==='map')closeMap();else if(mode==='drive'&&free)openMap()}
 else if(k==='e'&&mode==='drive'&&free)actions.join()
 else if(k==='v')actions.sound()
 else if(k==='enter'){if(mode==='garage')launch();else if(mode==='finish')start();else if(mode==='pause')pause();else if(mode==='map')startSelected();else if(mode==='drive'&&free)actions.join()}
 else if(mode==='drive'){if(k==='z')rewind();else if(k==='c')actions.view();else if(k==='r')respawn();else keys[k]=true}
}
onkeyup=e=>keys[code(e)]=false
onblur=()=>{clearKeys();if(mode==='drive')pause()}
document.onvisibilitychange=()=>{if(document.hidden)onblur()}
function placeBot(b,dt){
 let progress=b.s;Object.assign(b,course(b.s,b.lane));b.s=progress;b.road=true
}
function botsStep(dt){
 for(let b of bots){
 let ahead=course(b.s+14),far=course(b.s+46),curve=abs(delta(far.a-ahead.a))/32
 let limit=min(43+b.id*2.32,sqrt(19.4/max(.001,curve)))+sin(b.s*.024+b.id)*1.6
 if(b.done)limit=32
 let follower=false
 function avoid(gap,lane,speed){
  if(gap<0||gap>22||abs(lane-b.lane)>2.45)return
  if(!follower){
   let space=[-4,0,4].filter(v=>abs(v-lane)>2.4&&!bots.some(o=>o!==b&&abs(o.s-b.s)<10&&abs(o.lane-v)<2.15))
   if(space.length)b.target=space.sort((u,v)=>abs(u-b.lane)-abs(v-b.lane))[0]
  }
  follower=true
  if(gap<7)limit=min(limit,max(speed-2,0))
 }
 for(let o of bots)if(o!==b)avoid(o.s-b.s,o.lane,o.v)
 if(p.edge&&p.edge.d<7)avoid(p.progress-b.s,p.edge.off,p.v)
 b.lane+=clamp(b.target-b.lane,-dt*3.65,dt*3.65)
 b.braking=limit<b.v-2
 b.v+=clamp(limit-b.v,-dt*21,dt*(8.1+b.id*.56));b.s+=b.v*dt
 if(b.s>=current.len)b.done=true
 placeBot(b,dt)
 }
}
function contact(o,r,restitution){
 let dx=p.x-o.x,dz=p.z-o.z
 if(o.w){
  dx-=clamp(dx,-o.w,o.w);dz-=clamp(dz,-o.d,o.d)
  r=1.35
 }
 let d=hypot(dx,dz)
 if(d>=r||d<.001)return
 let nx=dx/d,nz=dz/d
 p.x+=nx*(r-d);p.z+=nz*(r-d)
 let dot=sin(p.dir)*nx-cos(p.dir)*nz
 if(dot*p.v<0){
  if(abs(dot*p.v)>3&&p.hit<=0){p.hit=.36;thump();loseChain()}
  p.v*=1-abs(dot)*restitution
  if(!o.mesh&&abs(dot)>.8)p.v=0
 }
}
function tick(dt){
 elapsed+=dt;tipTimer-=dt;resetBlock-=dt
 if(countdown>0){countdown-=dt;if(countdown<=0)flash('VAI!',.7);return}
 time+=dt;p.hit=max(0,p.hit-dt)
 let cfg=specs[model],edge=near(p.x,p.z),mainEdge=!free?near(p.x,p.z,current.tr):edge
 let limit=edge.tr===main?7.35:5.85
 let dirt=edge.d>limit;p.road=!dirt
 let brake=keys.s?1:padState.stop,gas=brake?0:keys.w?1:padState.go
 let turn=keys.d?1:keys.a?-1:padState.steer,boostButton=keys.shift||padState.turbo
 let clutch=!!(keys[' ']||padState.drift)&&p.v>7
 p.drift=mix(p.drift,clutch?1:0,1-exp(-dt*5.5))
 p.boost=!!(gas&&boostButton&&p.nitro>.015&&p.v>5&&!brake)
 p.nitro=clamp(p.nitro+dt*(p.boost?-.262:boostButton?0:.029))
 p.braking=brake||clutch
 let av=abs(p.v),drive=gas?(p.v< -1?24:cfg.power)*gas:brake?(p.v>1?-29:-9)*brake:0
 // Preview the curvature before the front axle reaches the corner.
 let guide=(!free&&mainEdge.d<12)?mainEdge:edge
 let reverseLine=free&&guide.tr&&abs(delta(guide.a-p.a))>PI/2
 if(reverseLine)guide={...guide,a:delta(guide.a+PI)}
 let pathSign=reverseLine?-1:1
 let aid=assist&&p.v>1&&!clutch&&guide.d<(free?limit+1:12)&&abs(delta(guide.a-p.a))<1.38
 let drag=1.4+cfg.power*(av/cfg.limit)**2+(dirt?.46*av:0)+p.drift*5.2
 if(aid&&gas&&!p.boost&&av>18){
  let maxSpeed=85
  for(let i=0;i<5;i++){
   let d=av*i*.32, aa=at(guide.s+pathSign*d,0,guide.tr), bb=at(guide.s+pathSign*(d+18),0,guide.tr)
   let curve=abs(delta(bb.a-aa.a))/18
   let lateral=(turn?30:19)*(model===1?1.1:model===2?.89:1)
   maxSpeed=min(maxSpeed,sqrt(lateral/max(.001,curve)+2*14*d))
  }
  drive=min(drive,drag+clamp((maxSpeed-av)*4,-25,15))
 }
 if(!drive)p.v=Math.sign(p.v)*max(0,av-drag*dt)
 else p.v=clamp(p.v+(drive+(p.boost?17:0)-Math.sign(p.v)*drag)*dt,-13,cfg.limit+14)
 p.steer=mix(p.steer,turn,1-exp(-dt*(turn?6.8:10)))
 let active=clamp(av/8),rate=cfg.turn*min(1.48,1.78-av*.0155)
 let yaw=p.steer*rate*(1+.67*p.drift)
 // Steer assist helps follow the bend but never writes the player position.
 if(aid){
  let len=clamp(av*.48,9,35),look=at(guide.s+pathSign*len,0,guide.tr)
  let heading=atan2(look.x-p.x,p.z-look.z),pull=delta(heading-p.a)
  let aim=clamp(pull*min(4.25,av*2/len+1.35)+.22*p.yaw,-1.62,1.62)
  yaw+=aim*(1-.68*abs(p.steer))
 }
 let capYaw=(dirt?.78:1)*(1+p.drift*.5)*min(1.65,52/max(1,av))
 p.yaw=mix(p.yaw,clamp(yaw,-capYaw,capYaw)*active*Math.sign(p.v),1-exp(-dt*8))
 p.a=delta(p.a+p.yaw*dt)
 let slide=delta(p.a-p.dir),grip=cfg.grip*(dirt?.57:1)*(1-p.drift*.83)*(model===2?.96:1)
 p.dir=delta(p.dir+slide*(1-exp(-dt*grip)))
 p.v*=exp(-dt*abs(slide)*.72)
 p.x+=sin(p.dir)*p.v*dt;p.z-=cos(p.dir)*p.v*dt
 p.gear=clamp(1+floor((abs(p.v)+.2)/13),1,6);p.rpm=mix(p.rpm,clamp((abs(p.v)-(p.gear-1)*10)/24+.17+(gas?.12:0)+p.drift*.19),1-exp(-dt*12))
 for(let o of nearby(solids,p.x,p.z))contact(o,o.r+1.14,.7)
 if(terrain(p.x,p.z)<.45){respawn();return}
 if(free){
  collect();invite();scoreDrift(dt,dirt)
 }else{
  p.edge=near(p.x,p.z,current.tr)
  if(p.edge.d<22){
   let s=raceDist(current,p.edge.s)
   p.progress=clamp(s,(next-1)*stage()-65,next*stage()+12)
  }
  scoreDrift(dt,dirt)
  if(runners()){
   botsStep(dt)
  for(let b of bots){
   let dx=p.x-b.x,dz=p.z-b.z
   if(abs(dx)+abs(dz)>7)continue
   let along=dx*sin(b.a)-dz*cos(b.a),across=dx*cos(b.a)+dz*sin(b.a)
   if(abs(along)<4.15&&abs(across)<2.03){
    if(abs(across)>.75){
     let n=Math.sign(across)*(2.05-abs(across));p.x+=cos(b.a)*n;p.z+=sin(b.a)*n;p.v*=.998
    }else if(along<0){
     p.x-=sin(b.a)*(4.16+along);p.z+=cos(b.a)*(4.16+along)
     if(p.v>b.v+3&&p.hit<=0){p.hit=.36;thump()}
     p.v=min(p.v,b.v*.97)
    }else b.v=min(b.v,max(p.v*.94,0))
   }
  }
  }
  checkpoint();recordHistory()
 }
}
// Web Audio: no samples, music or network.
function audio(){
 if(muted)return
 try{
 if(!ac){
  ac=new (window.AudioContext||window.webkitAudioContext)()
  mixBus=ac.createGain();mixBus.gain.value=0;mixBus.connect(ac.destination)
  filter=ac.createBiquadFilter();filter.frequency.value=260;filter.Q.value=.5;filter.connect(mixBus)
  eng=ac.createOscillator();eng.type='sawtooth';eng.connect(filter);eng.start()
  upper=ac.createOscillator();upper.type='triangle';upper.connect(filter);upper.start()
  let white=ac.createBuffer(1,ac.sampleRate*2,ac.sampleRate),data=white.getChannelData(0)
  for(let j=0;j<data.length;j++)data[j]=Math.random()*2-1
  let source=ac.createBufferSource();source.buffer=white;source.loop=true;source.start()
  function noise(freq){
   let f=ac.createBiquadFilter(),gain=ac.createGain()
   f.type='bandpass';f.frequency.value=freq;f.Q.value=.8;source.connect(f);f.connect(gain);gain.gain.value=0;gain.connect(mixBus);return gain
  }
  air=noise(420);skid=noise(1110);brakeSrc=noise(186)
 }
 ac.resume().catch(()=>{})
 }catch{muted=true;detail('sound','SOM OFF')}
}
function thump(){
 if(!brakeSrc||muted)return
 let t=ac.currentTime;brakeSrc.gain.cancelScheduledValues(t);brakeSrc.gain.setValueAtTime(4,t);brakeSrc.gain.exponentialRampToValueAtTime(.001,t+.28)
}
function sound(){
 if(!mixBus)return
 const t=ac.currentTime,playing=mode==='drive'&&!muted
 mixBus.gain.setTargetAtTime(playing?(rewinding?.027:.079):0,t,.046)
 if(!playing)return
 let hz=(30+(p.rpm||.1)*108)*[.95,1.07,.82][model]+sin(elapsed*22)*.9
 eng.frequency.setTargetAtTime(hz,t,.032);upper.frequency.setTargetAtTime(hz*2.014,t,.045)
 filter.frequency.setTargetAtTime(p.boost?900:keys.w?470:225+padState.go*245,t,.05)
 air.gain.setTargetAtTime(abs(p.v)/113+(p.road?0:.4)*clamp(abs(p.v)/10),t,.09)
 skid.gain.setTargetAtTime(clamp(abs(delta(p.a-p.dir))*2-.17)*clamp(p.v/14)*.45,t,.06)
}
const marksN=260,marks=new T.InstancedMesh(cube,unlit(0x1e1d2a,{transparent:true,opacity:.63,depthWrite:false}),marksN)
marks.frustumCulled=false;world.add(marks)
const smokeN=48,smokeData=new Float32Array(smokeN*3),smokeG=new T.BufferGeometry()
smokeG.setAttribute('position',new T.BufferAttribute(smokeData,3))
const smokeLife=new Float32Array(smokeN)
smokeG.setAttribute('life',new T.BufferAttribute(smokeLife,1))
const smokeScale={value:1}
const smoke=new T.Points(smokeG,new T.ShaderMaterial({
 uniforms:{...skyU,scale:smokeScale},depthWrite:false,transparent:true,
 vertexShader:`attribute float life;
 varying float age;uniform float scale;
 void main(){
   vec4 eye=modelViewMatrix*vec4(position,1.);
   age=1.-clamp(life/.72,0.,1.);
   gl_Position=life>0.?projectionMatrix*eye:vec4(2.,2.,2.,1.);
   gl_PointSize=min(260.,scale*(1.13+age*2.56)/max(.5,-eye.z));
 }`,
 fragmentShader:sharedGL+`varying float age;
 void main(){
   vec2 p=gl_PointCoord-.5;
   float n=texture2D(noiseTex,p*.27+age*.079).b;
   float opacity=(1.-smoothstep(.01,.459,length(p)+.16*(n-.5)))*(1.-age);
   vec3 c=mix(vec3(.95,.913,.855),vec3(.46,.543,.675),dark);
   gl_FragColor=vec4(c,.61*opacity);
 }`
}))
smoke.frustumCulled=false;world.add(smoke)
let mI=0,sI=0,prevTires=[]
function clearEffects(){smoke.visible=false;marks.visible=false;marks.count=mI=sI=0;smokeData.fill(-100);smokeLife.fill(0);smoke.geometry.attributes.position.needsUpdate=true;prevTires=[]}
clearEffects()
function effects(dt){
 const slipping=(abs(delta(p.dir-p.a))>.14||p.braking&&p.v>32)&&p.v>8
 for(let i=0;i<smokeN;i++){
 if(smokeLife[i]>0){smokeLife[i]-=dt;smokeData[i*3+1]+=dt*1.33;if(smokeLife[i]<=0)smokeData[i*3+1]=-100}
 }
 for(let i=0;i<2;i++){
 let x=p.x-1.42*sin(p.a)+(i-.5)*1.82*cos(p.a),z=p.z+1.42*cos(p.a)+(i-.5)*1.82*sin(p.a),y=terrain(x,z)+.23
 let pt=new V(x,y,z)
 if(slipping&&p.road){
  const old=prevTires[i]
  if(old&&old.distanceTo(pt)<8&&old.distanceTo(pt)>.025){
   dummy.position.copy(pt).lerp(old,.5);dummy.lookAt(old);dummy.scale.set(.23,.009,old.distanceTo(pt)+.06);dummy.updateMatrix()
   marks.setMatrixAt(mI++%marksN,dummy.matrix);marks.count=min(mI,marksN);marks.instanceMatrix.needsUpdate=true
  }
  prevTires[i]=pt
 }else prevTires[i]=null
 if((slipping||(!p.road&&p.v>11))&&Math.random()<dt*30){
  let k=sI++%smokeN;smokeLife[k]=.72
  smokeData[k*3]=x+rand(-.32,.32);smokeData[k*3+1]=y+.2;smokeData[k*3+2]=z+rand(-.22,.22)
 }
 }
 smoke.visible=smokeLife.some(n=>n>0)
 marks.visible=marks.count>0
 if(smoke.visible){
  smokeScale.value=$('world').height*.77
  smokeG.attributes.position.needsUpdate=true;smokeG.attributes.life.needsUpdate=true
 }
}
let camAngle=0,camHeight=0,camRange=0,orbit=0,studio=0,dragX=null
function snapCam(){camAngle=p.a;camHeight=hero.root.position.y+3;camRange=7.8;orbit=0}
$('world').onpointerdown=e=>{if(mode==='drive'||mode==='garage'){dragX=e.clientX;$('world').setPointerCapture(e.pointerId)}}
$('world').onpointermove=e=>{if(dragX!==null){const shift=(e.clientX-dragX)*5/W;if(mode==='garage')studio+=shift;else orbit+=shift;dragX=e.clientX}}
$('world').onlostpointercapture=()=>dragX=null
function follow(dt){
 const portrait=W/H<.94
 let o=hero.root.position
 if(mode==='garage'){
  let a=p.a+.71+studio+.155*sin(elapsed*.36),r=portrait?max(7.5,4.85*H/W):max(5.95,11.25/(W/H))
  camera.fov=portrait?64:48
  camera.position.set(o.x-r*sin(a),o.y+1.25+.21*sin(elapsed*.3),o.z+r*cos(a))
  camera.lookAt(o.x,o.y+.84,o.z)
  camera.setViewOffset(W,H,portrait?0:-W*.18,portrait?H*.215:0,W,H)
 }else{
  if(camera.view)camera.clearViewOffset()
  if(dragX===null)orbit*=exp(-dt*5.2)
  let speed=clamp(abs(p.v)/84),targetFov=(portrait?75:60)+speed*11+(p.boost?7:0)
  camera.fov=mix(camera.fov,targetFov,1-exp(-dt*6))
  camAngle+=delta(p.dir+delta(p.a-p.dir)*.33-camAngle)*(1-exp(-dt*8))
  let a=camAngle+orbit,dx=sin(a),dz=-cos(a)
  let radius=[7.25,10.4,5.85][farCam]+speed*1.84+(portrait?1.25:0)
  camRange=mix(camRange,radius,1-exp(-dt*5))
  let height=[2.9,4.95,1.89][farCam]+speed*.34,dist=camRange
  for(let r=2;r<camRange;r+=.55){
   let x=p.x-dx*r,z=p.z-dz*r
   if(nearby(solids,x,z).some(q=>hypot(q.x-x,q.z-z)<q.r+.4)){dist=max(2.9,r-.5);break}
  }
  let x=o.x-dx*dist,z=o.z-dz*dist
  camHeight=mix(camHeight,o.y+height*(.35+.65*dist/camRange),1-exp(-dt*10))
  camera.position.set(x,max(camHeight,terrain(x,z)+.72),z)
  let pitch=clamp((terrain(o.x+dx*9,o.z+dz*9)-o.y)*.54,-1,1)
  camera.lookAt(o.x+dx*5,o.y+1.08+pitch,o.z+dz*5)
  camera.rotateZ(-p.yaw*.017)
  if(portrait)camera.setViewOffset(W,H,0,-H*.033,W,H)
 }
 camera.updateProjectionMatrix();sky.position.copy(camera.position)
}
const mini=$('map').getContext('2d'),mx=x=>180+x*.38,my=z=>155+z*.38
function minimap(){drawMap(mini,false)}
function display(){
 let c=overlay;c.clearRect(0,0,W,H)
 if(mode==='garage'||mode==='map')return
 let target=null, gap=0, prefix=''
 if(free){
  updateRoute()
  if(roadGuide){
   let n=roadGuide.nodes
   target=n[min(3,n.length-1)];gap=roadGuide.distance;prefix=festivals[navId].name.toUpperCase()
  }else{
   let closest=targets.filter(o=>!o.found).sort((a,b)=>hypot(a.p.x-p.x,a.p.z-p.z)-hypot(b.p.x-p.x,b.p.z-p.z))[0]
   if(closest){target=closest.p;gap=hypot(p.x-target.x,p.z-target.z);prefix='CRISTAL'}
  }
 }else{
  target=arches[next%current.checks].p;gap=hypot(p.x-target.x,p.z-target.z);prefix=next===current.checks?'CHEGADA':'PORTAL '+min(next,current.checks)+'/'+current.checks
 }
 let angle=target?delta(atan2(target.x-p.x,p.z-target.z)-p.a):0
 if(target&&mode==='drive'&&countdown<=0&&!(free&&nearbyEvent)){
 let a=clamp(angle,-1.22,1.22),x=W*.5+sin(a)*min(W*.37,320),y=H*(W<H?.292:.265)
 c.save();c.translate(x,y);c.rotate(angle)
 c.beginPath();c.moveTo(0,-15);c.lineTo(12,9);c.lineTo(0,4);c.lineTo(-12,9);c.closePath()
 c.fillStyle=free?'#6bffe9':'#e4ff53';c.strokeStyle='#151735';c.lineWidth=3;c.stroke();c.fill();c.restore()
 }
 if(p.boost){
 c.strokeStyle='#e8fdff7a';c.lineWidth=1.65;c.beginPath()
 for(let i=0;i<36;i++){
 let a=2.41*i,r=.42+wrap(i*.31+elapsed*1.85,.28)
 c.moveTo(W*(.5+cos(a)*r),H*(.5+sin(a)*r));c.lineTo(W*(.5+cos(a)*(r+.13)),H*(.5+sin(a)*(r+.13)))
 }c.stroke()
 }
 if(p.hit>0){c.fillStyle='rgba(255,91,51,'+min(.16,p.hit*.46)+')';c.fillRect(0,0,W,H)}
 let driftMode=!free&&eventPoints()
 detail('category',free?'CRISTAIS':driftMode?'DRIFT':'POSIÇÃO')
 detail('pos',free?collected+' / 7':driftMode?floor(score+streak)+' pts':rank+'º / 6')
 detail('where',free?'ILHA LIVRE':driftMode?medals(current.goals.filter(v=>score+streak>=v).length):kinds[current.type])
 detail('clock',format(time))
 detail('vel',String(round(abs(p.v)*3.6)).padStart(3,'0'));detail('gear',p.v<-.05?'R':specs[model].name+'   /   '+p.gear+'ª')
 $('rpm').firstChild.style.width=p.rpm*100+'%';$('nitro').firstChild.style.width=p.nitro*100+'%'
 $('progress').style.width=(free?collected/7:clamp(p.progress/current.len))*100+'%'
 $('banner').classList.toggle('scoring',streak>4&&tipTimer<=0)
 $('banner').classList.toggle('count',countdown>0)
 $('rewind').disabled=tape.length<12||rewindUsed
 if(rewinding){c.fillStyle='#56baff2b';c.fillRect(0,0,W,H)}
 let msg=rewinding?'↶  '+(tape.length/historyHz).toFixed(1)+' s':countdown>0?String(min(3,Math.ceil(countdown))):tipTimer>0?tip:streak>4?'×'+combo.toFixed(1)+'  +'+floor(streak):!free&&abs(angle)>2.26&&gap<130?'VOLTE AO PORTAL':''
 let location=near(p.x,p.z,main)
 detail('district',location.d<20?area(location.s):'SERRA CENTRAL')
 detail('drift',streak>1?round(abs(p.slip||0)*180/PI)+'°  /  '+floor(score+streak)+' PTS':driftMode?'META  '+(current.goals.find(n=>score<n)||'★★★'):score>1?'DRIFT • '+floor(score):'')
 $('join').hidden=!(free&&mode==='drive'&&nearbyEvent)
 if(!$('join').hidden){detail('join',(touch?'':'E  •  ')+nearbyEvent.name.toUpperCase()+'  ↗');$('join').style.background=nearbyEvent.tone}
 detail('banner',msg);detail('sub',countdown>0?eventPoints()?(touch?'VIRE E TOQUE EM DRIFT':'VIRE E TOQUE EM ESPAÇO'):current.name.toUpperCase()+'  /  ACELERE':free&&nearbyEvent?'':target?prefix+'　'+round(gap)+' m':'ILHA LIVRE')
 minimap()
}
function frame(dt){
 if(mode==='drive'){
  let n=Math.ceil(dt*120)
  if(rewinding)spool(dt)
  else for(let i=0;i<n&&mode==='drive';i++)tick(dt/n)
  const direction=rewinding?-2.65:1
  setPose(hero,p,dt*direction,true);if(!rewinding)effects(dt);if(runners())for(let b of bots){b.mesh.root.visible=hypot(p.x-b.x,p.z-b.z)<min(295,renderPlan().range*.62);if(b.mesh.root.visible)setPose(b.mesh,b,dt*direction)}
 }else if(mode==='garage')elapsed+=dt
 if(mode==='drive'||mode==='garage'){
 balloons.forEach(({balloon,y},j)=>{balloon.visible=balloon.position.distanceToSquared(camera.position)<(renderPlan().range+125)**2;balloon.position.y=y+sin(elapsed*.36+j)*2.36;balloon.rotation.y=elapsed*.043})
 for(let i=0;i<arches.length;i++){
  const gate=arches[i]
  gate.bar.color.set(!free&&i===next%current.checks?current.tone:0x448aab)
  if(!liteMode)gate.o.visible=gate.enabled&&gate.o.position.distanceToSquared(camera.position)<min(335,renderPlan().range*.72)**2
 }
 if(free&&mode!=='garage')flags.forEach((f,i)=>{
  f.o.visible=f.o.position.distanceToSquared(camera.position)<min(335,renderPlan().range*.78)**2
  f.banner.quaternion.copy(f.o.quaternion).invert().multiply(camera.quaternion);f.marker.material.opacity=.105+.045*sin(elapsed*4);f.marker.visible=navId===i})
 if(free&&mode!=='garage')for(let t of targets){t.o.visible=!t.found&&t.o.position.distanceToSquared(camera.position)<295**2;t.o.rotation.y=elapsed*1.4;t.o.position.y=t.p.y+2.3+sin(elapsed*2)*.29}
 skyU.time.value=elapsed
 }
 head.value.set(p.x,p.z,sin(p.a),-cos(p.a));follow(dt);streamGeometry();carLights();display();arrows();sound();renderer.render(world,camera)
}
let wasGarage=true
let last=performance.now(),avg=16,samples=0,reportAt=0
function controlsGraphics(){
 detail('quality',renderPlan().label)
 $('debug').hidden=!showStats
 $('measure').setAttribute('aria-pressed',String(showStats))
}
$('quality').onclick=()=>{
 level=(level+1)%profiles.length;quality=1;samples=0
 try{localStorage.setItem('aurora.graphics.2',level)}catch{}
 resize();controlsGraphics()
}
$('measure').onclick=()=>{
 showStats=!showStats;controlsGraphics()
 try{localStorage.setItem('aurora.stats',+showStats)}catch{}
}
controlsGraphics()
function loop(now){
 let raw=now-last;last=now
 if(!document.hidden){
  readPad()
  if(raw>0&&raw<650)avg=.94*avg+.06*raw
  if(++samples>80){
   const prev=quality
   if(avg>34)quality=max(.48,quality*.8)
   else if(avg<21)quality=min(1,quality*1.12)
   if(quality!==prev)resize()
   samples=0
  }
  frame(clamp(raw*.001,.001,.125))
  if(showStats&&now-reportAt>360){
   reportAt=now
   const r=liteMode?null:renderer.info.render
   detail('debug',round(1000/avg)+' FPS  '+(r?r.calls+' draws  '+round(r.triangles/1000)+'k tri  ':'2D  ')+$('world').width+'×'+$('world').height)
  }
 }
 requestAnimationFrame(loop)
}
