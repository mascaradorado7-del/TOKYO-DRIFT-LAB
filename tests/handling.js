const stats=await ev(`(()=>{
 muted=true;assist=false
 let report=[]
 for(model=0;model<3;model++){
  garage();start({...at(-38),a:at(30).a});keys.w=true
  let elapsed100=0,dist=0,top=0,stop=0,stopDist=0
  for(let j=0;j<1200;j++){
   const v=p.v
   tick(1/120);if(p.hit||!p.road)throw Error("Invalid launch "+model)
   dist+=(p.v+v)/240
   if(p.v>=100/3.6){elapsed100=time;break}
  }
  top=p.v;keys.w=false;keys.s=true
  for(let j=0;j<800&&p.v>.1;j++){
   stop+=1/120;stopDist+=p.v/120;tick(1/120);if(p.hit||!p.road)throw Error("Invalid braking "+model)
  }
  if(!elapsed100||abs(p.v)>.1)throw Error("Incomplete run")
  report.push({model:specs[model].name,seconds100:elapsed100.toFixed(2),dist:dist.toFixed(2),top:round(top*3.6),brakeTime:stop.toFixed(2),stopDist:stopDist.toFixed(2)})
 }
 return report
})()`)
console.table(stats)
