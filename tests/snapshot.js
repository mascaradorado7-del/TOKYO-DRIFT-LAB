// A single driving frame, same control timeline on both revisions.
await ev(`(()=>{
 muted=true;model=2;paint=3;garage();prepareRace(festivals[1]);keys.w=true
 for(let i=0;i<120*6.95;i++)tick(1/120)
 snapCam();keys[' ']=true;keys.d=true
 for(let i=0;i<11;i++)frame(1/24)
})()`)
await shot('drift')
