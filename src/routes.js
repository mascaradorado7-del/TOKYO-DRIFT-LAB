// Festival. A single physical island, with six events and suspended free-roam progress.
const circuit=0,sprint=1,drifting=2, prColors=['#e4ff53','#63eaff','#ff69c8'], kinds=['CIRCUITO','SPRINT','DRIFT']
const festivals=[
 [alpine?'Volta dos lagos':'Volta da ilha',circuit,main,0,L,14],
 [alpine?'Lago de vidro':'Maré alta',drifting,main,106,alpine?562:445,5,[180,460,850]],
 ['Dois vales',sprint,hills,38,hills.len-86,7],
 ['Linha do céu',drifting,ridge,68,ridge.len-129,7,[250,650,1150]],
 ['Serra Express',sprint,ridge,27,ridge.len-58,7],
 ['Curvas do oeste',drifting,main,L*.60,525,6,[210,520,960]]
].map(([name,type,tr,begin,len,checks,goals],id)=>({id,name,type,tr,begin,len,checks,goals,tone:prColors[type],p:at(begin,0,tr)}))
// Separate the two event entrances at the north junction.
festivals[3].begin=126;festivals[3].len=ridge.len-157;festivals[3].p=at(126,0,ridge)
let selected=0,current=null,choice=0,navId=-1,nearbyEvent=null,openReturn=null,roadGuide=null
let gameSave={records:{},stars:{},shards:0},canSave=true
try{
 let state=JSON.parse(localStorage.getItem(saveKey)||'null')
 if(state&&state.records&&state.stars&&Number.isInteger(state.shards))gameSave=state
}catch{canSave=false}
function storeGame(){
 try{localStorage.setItem(saveKey,JSON.stringify(gameSave))}catch{canSave=false}
}
const totalStars=()=>festivals.reduce((acc,e)=>acc+(gameSave.stars[e.id]||0),0)
const medals=n=>'★'.repeat(n)+'☆'.repeat(3-n)
function eventPoints(e=current){return e.type===drifting}
const course=(s,offset=0,e=current)=>at(e.begin+s,offset,e.tr)
function raceDist(e,s){
 let d=s-e.begin
 return e.tr.loop?d+L*round((p.progress-d)/L):d
}
function assignGates(){
 for(let j=0;j<arches.length;j++){
  let gate=arches[j],i=j===0?(current?current.checks:0):j
  gate.enabled=gate.o.visible=current?i<=current.checks&&j<current.checks:j===0
  let pt=current?course(i*current.len/current.checks):at(0)
  gate.p=pt;gate.o.position.set(pt.x,pt.y,pt.z);gate.o.rotation.y=-pt.a
  gate.bar.color.set(current?current.tone:prColors[0])
 }
}
function buildFlag(e){
 let o=new T.Group();world.add(o)
 o.position.set(e.p.x,e.p.y,e.p.z);o.rotation.y=-e.p.a
 let sheet=canvasTex(768,192,(g,w,h)=>{
  g.fillStyle='#111831';g.fillRect(0,0,w,h);g.fillStyle=e.tone;g.fillRect(0,0,15,h)
  g.font='bold 42px Arial';g.fillText('0'+(e.id+1)+'    /    '+kinds[e.type],46,65)
  g.fillStyle='white';g.font='italic 900 76px Arial';g.fillText(e.name.toUpperCase(),42,151,690)
 })
 const tint=unlit(e.tone)
 for(let s of [-1,1]){
  add(cube,tint,s*7.9,2.2,0,o).scale.set(.28,6,.28)
  add(cube,tint,s*7.9,4.8,0,o).scale.set(.85,1.25,.14)
 }
 mergeGate(o,tint)
 const banner=add(new T.PlaneGeometry(10,2.5),unlit(0xffffff,{map:sheet}),0,7.75,0,o);banner.renderOrder=2
 const ring=add(new T.RingGeometry(6.75,7.14,52),unlit(e.tone,{side:T.DoubleSide,transparent:true,opacity:.94,depthWrite:false}),0,.265,0,o)
 ring.rotation.x=-PI/2
 const marker=add(new T.CylinderGeometry(1.25,6.95,14,28,1,true),unlit(e.tone,{transparent:true,opacity:.12,depthWrite:false,side:T.DoubleSide}),0,7,0,o)
 return {o,banner,marker}
}
const flags=festivals.map(buildFlag)
function setFlags(){
 flags.forEach((f,i)=>{f.o.visible=free&&mode!=='garage';f.marker.visible=navId===i})
}
function invite(){
 let e=null,d=24
 for(let f of festivals){let gap=hypot(p.x-f.p.x,p.z-f.p.z);if(gap<d){d=gap;e=f}}
 nearbyEvent=e
}
function setRecord(e,value){
 const key=e.id+'.'+model,last=gameSave.records[key]
 let isBest=value>0&&(!last||(eventPoints(e)?value>last:value<last))
 if(isBest)gameSave.records[key]=value
 let medal=eventPoints(e)?e.goals.filter(n=>n<=value).length:rank===1?3:rank<=3?2:1
 let gained=max(0,medal-(gameSave.stars[e.id]||0))
 gameSave.stars[e.id]=max(gameSave.stars[e.id]||0,medal);storeGame()
 return {medal,gained,isBest,best:gameSave.records[key]}
}
function recordFor(e){
 let v=gameSave.records[e.id+'.'+model]
 return v?(eventPoints(e)?v+' pts':format(v)):'—'
}
// The map graph samples the road centre lines, joining only real intersections.
const network=[],lines=[]
for(let tr of tracks){
 let line=[]
 for(let i=0;i<=tr.n;i+=4)line.push(tr.pts[i])
 if(line[line.length-1]!==tr.pts[tr.n])line.push(tr.pts[tr.n])
 lines.push(line)
 for(let node of line){node.idx=network.length;node.links=[];network.push(node)}
}
function join(a,b){
 let w=hypot(a.x-b.x,a.z-b.z)
 a.links.push([b.idx,w]);b.links.push([a.idx,w])
}
for(let [i,line] of lines.entries()){
 for(let j=1;j<line.length;j++)join(line[j-1],line[j])
 if(tracks[i].loop)join(line[0],line[line.length-1])
}
for(let [x,z,i,j] of alpine?[[-780,96,0,1],[758,76,0,1],[-136,-636,0,2],[0,680,0,2],[0,0,1,2]]:[[-390,48,0,1],[384,50,0,1],[-69,-318,0,2],[139,333,0,2],[0,0,1,2]]){
 join(closestNode({x,z},lines[i]),closestNode({x,z},lines[j]))
}
function closestNode(pos,list=network){
 let q,d=Infinity
 for(let n of list){let a=(n.x-pos.x)**2+(n.z-pos.z)**2;if(a<d){d=a;q=n}}
 return q
}
function pathTo(from,to){
 let first=closestNode(from),last=closestNode(to),dist=Array(network.length).fill(Infinity),prev=[],queue=[[first.idx,0]]
 dist[first.idx]=0
 while(queue.length){
  queue.sort((a,b)=>b[1]-a[1])
  let [id,d]=queue.pop()
  if(id===last.idx)break
  if(d>dist[id])continue
  for(let [j,w] of network[id].links)if(d+w<dist[j]){
   dist[j]=d+w;prev[j]=id;queue.push([j,d+w])
  }
 }
 let nodes=[to]
 for(let n=last.idx;n!==undefined;n=prev[n])nodes.push(network[n])
 nodes.reverse()
 return {nodes,first,distance:dist[last.idx]+hypot(from.x-first.x,from.z-first.z)+hypot(to.x-last.x,to.z-last.z)}
}
function updateRoute(){
 if(!free||navId<0){roadGuide=null;return}
 if(!roadGuide||roadGuide.first!==closestNode(p))roadGuide=pathTo(p,festivals[navId].p)
}
function gps(id){
 navId=id;roadGuide=null;updateRoute();setFlags()
}
function mapStart(){return at(46)}
function prepareRace(e){
 if(free&&mode!=='garage')openReturn={time,nitro:p.nitro}
 current=e;selected=e.id;free=false;start()
}
function returnWorld(){
 let point=current?(mode==='finish'?course(current.len):current.p):null
 current=null;free=true;start(point,true)
}
const runners=()=>!!current&&!eventPoints()
const stage=()=>current?current.len/current.checks:0
