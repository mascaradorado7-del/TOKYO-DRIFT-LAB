console.log(await ev(`(()=>{
 muted=true;free=true;assist=false;model=1;garage();start()
 const path=[]
 function routeOn(t,a,b){for(let s=a;s<b;s+=2)path.push(at(s,0,t))}
 routeOn(main,29,near(-390,48,main,true).s)
 routeOn(hills,0,hills.len)
 routeOn(main,near(384,50,main,true).s,near(-69,-318,main,true).s)
 routeOn(ridge,0,ridge.len)
 let i=0,log=[],prev=0,dist=0
 for(let j=0;j<120*210&&mode==='drive';j++){
 let best=Infinity,start=i
 for(let k=start;k<Math.min(start+16,path.length);k++){let q=path[k],d=hypot(p.x-q.x,p.z-q.z);if(d<best){best=d;i=k}}
 let q=path[Math.min(i+6,path.length-1)],r=path[Math.min(i+15,path.length-1)]
 let yaw=delta(atan2(q.x-p.x,p.z-q.z)-p.a)
 let turn=yaw*3-p.yaw*.55,limit=27-17*clamp(abs(delta(r.a-p.a))/.98)
 keys.w=p.v<limit;keys.s=p.v>limit+2;keys.d=turn>.09;keys.a=turn<-.09
 let x=p.x,z=p.z;tick(1/120)
 dist+=hypot(x-p.x,z-p.z)
 if(collected!==prev||j%3600===0){log.push([floor(time),collected,i,round(p.x),round(p.z)]);prev=collected}
 if(collected===7)break
 }
 return JSON.stringify({log,dist,mode,time})
})()`))
