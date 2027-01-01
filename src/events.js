// Canvas atlas and minimap share the centreline, markers and GPS.
function drawMap(m,big){
 const k=big?3:1
 m.setTransform(k,0,0,k,0,0)
 m.clearRect(0,0,360,310)
 m.lineCap='round';m.lineJoin='round'
 const mark=(x,z,r,c)=>{m.fillStyle=c;m.beginPath();m.arc(mx(x),my(z),r,0,TAU);m.fill()}
 const path=(points,c,w)=>{
  m.beginPath();for(let q of points)m.lineTo(mx(q.x),my(q.z))
  m.strokeStyle=c;m.lineWidth=w;m.stroke()
 }
 if(big){
  m.save();m.strokeStyle='#5fbdda29';m.lineWidth=.4
  for(let i=0;i<360;i+=22){m.beginPath();m.moveTo(i,0);m.lineTo(i,310);m.moveTo(0,i);m.lineTo(360,i);m.stroke()}
  m.restore()
 }
 m.beginPath()
 for(let j=0;j<=150;j++){
  let a=TAU*j/150,r=alpine?890:408
  if(!alpine)for(let test of [64,32,16,8,4,2,1])r+=terrain(r*cos(a),r*sin(a))>0?test:-test
  m.lineTo(mx(r*cos(a)),my(r*sin(a)))
 }
 m.closePath();m.fillStyle=big?'#234860':'#24405a';m.strokeStyle='#3f778b';m.lineWidth=1;m.fill();m.stroke()
 if(alpine)for(let [x,z,w,h] of lakes){
  m.beginPath();m.ellipse(mx(x),my(z),w*mapScale,h*mapScale,0,0,TAU)
  m.fillStyle='#367f99';m.fill()
 }
 for(let j=0;j<lines.length;j++){
  let line=lines[j]
  path(line,'#0a1a34',big?6:8)
  path(line,j?'#87acbc':'#e0eaff',big?3:4)
 }
 if(big){
  m.textAlign='center';m.fillStyle='#93bed1';m.font='bold 6px Arial'
  for(let [x,z,t] of alpine?[[208,466,'LAGO DE VIDRO'],[-406,-310,'LAGO NORTE'],[-393,301,'PICO BRANCO'],[411,-256,'SERRA AZUL']]:[[-166,-146,'ALTO DA SERRA'],[169,139,'FAROL LESTE'],[-199,151,'VILA AURORA'],[133,-125,'VENTANIA'],[0,382,'COSTA SUL']])m.fillText(t,mx(x),my(z))
 }
 const e=big?festivals[selected]:current
 if(e){
  let samples=[]
  for(let i=0;i<=90;i++)samples.push(course(e.len*i/90,0,e))
  path(samples,e.tone,big?4:5)
 }
 if(big||free){
  let guide=big?pathTo(p,festivals[selected].p):roadGuide
  if(guide){
   m.setLineDash([4,3]);path(guide.nodes,'#ff972f',big?3:4);m.setLineDash([])
  }
  for(let t of targets)if(!t.found){
   m.save();m.translate(mx(t.p.x),my(t.p.z));m.rotate(PI/4)
   m.fillStyle='#55ffe0';m.fillRect(-3.4,-3.4,6.8,6.8);m.restore()
  }
  for(let f of festivals){
   let q=f.p,r=big?10:8
   if(f.id===(big?selected:navId))mark(q.x,q.z,r+2.6,'#ffffff')
   mark(q.x,q.z,r,'#11223c');mark(q.x,q.z,r-1.3,f.tone)
   if(big){m.fillStyle='#101729';m.font='900 9px Arial';m.textAlign='center';m.fillText(f.id+1,mx(q.x),my(q.z)+3)}
  }
 }else{
  if(runners())for(let b of bots)mark(b.x,b.z,4.3,'#ff7097')
  let q=arches[next%current.checks].p;mark(q.x,q.z,8,'#fff');mark(q.x,q.z,6,current.tone)
 }
 m.save();m.translate(mx(p.x),my(p.z));m.rotate(p.a)
 m.beginPath();m.moveTo(0,-11);m.lineTo(-8,9);m.lineTo(0,5);m.lineTo(8,9);m.closePath()
 m.strokeStyle='#11142a';m.lineWidth=3;m.stroke();m.fillStyle='#eeff6b';m.fill();m.restore()
}
const mapCanvas=$('islandMap')
for(let f of festivals){
 let btn=document.createElement('button')
 btn.onclick=()=>selectEvent(f.id)
 $('eventList').appendChild(btn)
}
function selectEvent(id){
 selected=id
 const e=festivals[id],travel=pathTo(p,e.p)
 document.documentElement.style.setProperty('--tone',e.tone)
 detail('modeName',kinds[e.type]+'  /  '+round(e.len)+' m')
 detail('stars',totalStars()+' / 18 ★')
 detail('eventTitle',e.name)
 detail('trip',round(travel.distance)+' m até a largada   •   '+specs[model].name+'   /   '+recordFor(e))
 detail('directions',eventPoints(e)?'Derrape no asfalto entre os portais. Metas de '+e.goals.join(' / ')+' pts.':'Enfrente 5 rivais. Complete a prova para ganhar uma estrela, chegue ao pódio para duas e vença para três.')
 detail('navigate',navId===id?'REMOVER ROTA':'MARCAR ROTA')
 for(let f of festivals){
  let btn=$('eventList').children[f.id]
  btn.classList.toggle('selected',f.id===id)
  btn.style.setProperty('--tone',f.tone)
  btn.innerHTML='<span>0'+(f.id+1)+'  /  '+kinds[f.type]+'　<em>'+medals(gameSave.stars[f.id]||0)+'</em></span><b>'+f.name+'</b>'
 }
 drawMap(mapCanvas.getContext('2d'),true)
}
function openMap(){
 if(!free||mode!=='drive')return
 clearKeys();dragX=null;mode='map';ui();sound()
 selectEvent(nearbyEvent?nearbyEvent.id:(navId>=0?navId:selected))
}
function closeMap(){mode='drive';ui();audio()}
function startSelected(){prepareRace(festivals[selected])}
$('instant').onclick=startSelected
$('closeMap').onclick=closeMap
$('navigate').onclick=()=>{gps(navId===selected?-1:selected);closeMap();flash(navId<0?'ROTA REMOVIDA':'SIGA A LINHA LARANJA',1.5)}
$('map').onclick=()=>openMap()
mapCanvas.onclick=e=>{
 let r=mapCanvas.getBoundingClientRect(),x=(e.clientX-r.left)*360/r.width,y=(e.clientY-r.top)*310/r.height
 let closest=28,id=-1
 for(let f of festivals){
  let d=hypot(x-mx(f.p.x),y-my(f.p.z))
  if(d<closest){closest=d;id=f.id}
 }
 if(id>=0)selectEvent(id)
}
