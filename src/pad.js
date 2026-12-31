// Standard-mapped controllers. Keep the analogue state separate from
// keyboard and touch so disconnecting never leaves the throttle held.
let padState={go:0,stop:0,steer:0,drift:false,turbo:false},padButtons=[],padSeen=false,padSlot=0,padScreen=null
function readPad(){
 let device=null
 try{device=Array.from(navigator.getGamepads&&navigator.getGamepads()||[]).find(v=>v&&v.mapping==='standard')}catch{}
 if(!device){
  if(padSeen){
   padState={go:0,stop:0,steer:0,drift:false,turbo:false}
   padButtons=[];padSeen=false
   if(mode==='drive')pause()
   document.querySelectorAll('.padFocus').forEach(b=>b.classList.remove('padFocus'))
  }
  return
 }
 padSeen=true
 const btn=device.buttons,pressed=i=>!!(btn[i]&&btn[i].pressed),click=i=>pressed(i)&&!padButtons[i]
 let a=device.axes[0]||0
 padState.steer=pressed(14)?-1:pressed(15)?1:Math.sign(a)*clamp((abs(a)-.12)/.88)
 padState.go=clamp((((btn[7]||{}).value||0)-.045)/.955)
 padState.stop=clamp((((btn[6]||{}).value||0)-.045)/.955)
 padState.drift=pressed(2);padState.turbo=pressed(5)
 if(mode==='drive'){
  if(click(9))pause()
  else if(click(8))openMap()
  else if(click(4))rewind()
  else if(click(0)&&free)actions.join()
  else if(click(3))actions.view()
  else if(click(1))respawn()
 }else if(mode==='map'){
  if(click(8)||click(1))closeMap()
  else if(click(0))startSelected()
  else if(click(2))$('navigate').click()
  else for(let [i,d] of [[12,-2],[13,2],[14,-1],[15,1]])if(click(i))selectEvent(wrap(selected+d,festivals.length))
 }else{
  let g=mode==='garage'
  const choices=g?['cars','paint','modes','weather','play']:['resume','assist','restart','roam','exit'].filter(id=>!$(id).hidden)
  if(click(12))padSlot--;if(click(13))padSlot++
  padSlot=wrap(padSlot,choices.length)
  let row=$(choices[padSlot])
  document.querySelectorAll('.padFocus').forEach(b=>b.classList.remove('padFocus'))
  row.classList.add('padFocus')
  if(!g&&click(1)){if(mode==='pause')pause();else returnWorld()}
  else if(click(9)){if(g)launch();else $('resume').click()}
  else if(row.tagName==='BUTTON'){if(click(0))row.click()}
  else if(click(14)||click(15)||click(0)){
   let idx=configs[row.id](),inc=click(14)?-1:1
   do{idx=wrap(idx+inc,row.children.length)}while(row.id==='paint'&&!unlocked(idx))
   row.children[idx].click()
  }
 }
 padButtons=btn.map(b=>b.pressed)
}
