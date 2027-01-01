// One rewind per event. Sample gameplay only. Never rewind rewards, UI,
// the player's settings or the exploration state.
const historyHz=30, historyFrames=3*historyHz
let tape=[],nextSample=0,rewindUsed=false,rewindClock=0,rewinding=false
function clearHistory(){
 tape.length=0;nextSample=0;rewindUsed=false;rewindClock=0;rewinding=false
}
function recordHistory(){
 if(!current||rewindUsed||time<nextSample||mode!=='drive')return
 nextSample=time+1/historyHz-.00001
 const positions=runners()?bots.map(b=>[b.s,b.v,b.lane,b.target,b.done,b.braking]):[]
 tape.push({car:{...p,wheels:p.wheels.map(w=>({...w}))},positions,time,rank,next,score,streak,driftClock,checkpointTime,resetBlock,combo,slideTime,segmentMax,lastSign,chain})
 if(tape.length>historyFrames)tape.shift()
}
function rewind(){
 if(rewinding||rewindUsed||mode!=='drive'||!current||countdown>0||tape.length<12)return
 rewindUsed=rewinding=true;rewindClock=0
 clearEffects();tipTimer=0;dragX=null;orbit=0
}
function spool(dt){
 rewindClock+=dt*historyHz*2.65
 while(rewindClock>=1&&tape.length){
  const q=tape.pop();rewindClock--
  p=q.car
  ;({time,rank,next,score,streak,driftClock,checkpointTime,resetBlock,combo,slideTime,segmentMax,lastSign,chain}=q)
  q.positions.forEach((v,i)=>{
   const b=bots[i]
   ;[b.s,b.v,b.lane,b.target,b.done,b.braking]=v
   placeBot(b,0)
  })
 }
 if(!tape.length){rewinding=false;flash('VAI!',.48)}
}
