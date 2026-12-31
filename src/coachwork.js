// Indexed parametric patches. A hard seam gets a separate row of vertices,
// while adjacent cells in a single patch share their vertices and normals.
class PatchBuilder {
 constructor(){this.p=[];this.tag=[];this.faces=[];this.motion=0}
 patch(n,m,metal,point){
  const start=this.p.length/3
  for(let j=0;j<=m;j++)for(let i=0;i<=n;i++){
   const p=point(i/n,j/m,i,j)
   this.p.push(p[0],p[1],p[2])
   this.tag.push(metal,this.motion)
   if(!i||!j)continue
   const d=start+j*(n+1)+i,b=d-1,c=d-n-1,a=c-1
   this.faces.push(a,c,d,a,d,b)
  }
 }
 box(x,y,z,w,h,d,kind,ax=0,ay=0,az=0){
  const rotation=new T.Euler(ax,ay,az,'YXZ'),v=new V()
  const to=(a,b,c)=>{
   v.set(a*w,b*h,c*d).applyEuler(rotation);return [x+v.x,y+v.y,z+v.z]
  }
  for(let s of [-.5,.5]){
   this.patch(1,1,kind,(u,t)=>to(u-.5,t-.5,s))
   this.patch(1,1,kind,(u,t)=>to(s,u-.5,t-.5))
   this.patch(1,1,kind,(u,t)=>to(u-.5,s,t-.5))
  }
 }
 oval(x,y,z,w,h,d,kind,n=12,m=6){
  this.patch(n,m,kind,(u,t)=>{
   let phi=(t-.5)*PI,c=cos(phi)
   return [x+w*c*cos(u*TAU),y+h*sin(phi),z+d*c*sin(u*TAU)]
  })
 }
 mesh(){
  const g=new T.BufferGeometry()
  g.setAttribute('position',new T.Float32BufferAttribute(this.p,3))
  g.setAttribute('part',new T.Uint8BufferAttribute(this.tag,2))
  g.setIndex(this.faces);g.computeVertexNormals();g.computeBoundingSphere()
  return g
 }
}
const cacheCar=new Map()
// Parts: paint, glass, trim, aluminium, mesh, brake light, xenon,
// caliper, rubber, alloy, rotor, carbon, lens, indicator, chrome.
function sculpt(type,lod){
 const key=type+'_'+lod
 if(cacheCar.has(key))return cacheCar.get(key)
 if(lod===4){
  const far=distantCar(type);cacheCar.set(key,far);return far
 }
 const G=new PatchBuilder(),patch=G.patch.bind(G),box=G.box.bind(G),oval=G.oval.bind(G)
 const gt=type===0,rs=type===1,dx=type===2
 const full=lod===0,close=lod<2,mid=lod<3
 const detail=(a,b,c,d)=>[a,b,c,d][lod]
 const ax=1.38,rx=.426,hz=.367,front=-2.29,rear=2.27
 const cut=(x,a,b)=>smooth((x-a)/(b-a))
 const bulge=(z,c,s)=>exp(-(((z-c)/s)**2))
 const width=z=>.937+.061*bulge(z,-1.36,.53)+(.093+(dx?.029:0))*bulge(z,1.32,.64)
                  -.078*cut(z,-1.76,-2.31)-.031*cut(z,1.84,2.31)+(rs?.022:0)
 const height=z=>.89+.064*sin(.86*z)+.05*bulge(z,-.83,.68)-.21*cut(z,-1.5,front)-.043*cut(z,1.84,rear)
                  +(dx?.035:0)-(rs?.046:0)+.039*bulge(z,2.26,.19)
 const lip=z=>.127+.022*cut(abs(z),1.52,2.3)
 const roundZ=(z,x)=>z+(.092*x*x+.102*x**6)*(cut(z,-1.75,front)-.81*cut(z,1.8,rear))
 function arch(z){
  let a=abs(abs(z)-ax)
  if(a<=rx)return hz+sqrt(max(0,rx*rx-a*a))
  return mix(hz,lip(z),cut(a,rx,rx+.018))
 }
 function crest(z){
  return max(height(z)-.036+(.103+(rs?.052:0))*bulge(z,-ax,.5)+.042*bulge(z,ax,.61),arch(z)+.092)
 }
 function shellPoint(s,z,u){
  let low=arch(z),high=crest(z),w=width(z),span=high-low
  let x=w-.061*(1-u)**3+.009*sin(PI*u)-.022*bulge(u,.51,.21)*cut(span,.13,.6)
  x+=.012*bulge(u,.79,.052)*cut(span,.19,.42)-.034*u**14
  let b=cut(low,.16,.35)
  x+=b*.064*(1-u)**4
  return [s*x,low+span*u,roundZ(z,x/w)]
 }
 function hood(s,z,u){
  let h=height(z),c=crest(z)
  let [x,,end]=shellPoint(s,z,1)
  let y=mix(h,c,cut(u,.36,.91))+.038*cut(u,.63,.94)-.038*cut(u,.94,1)
  y+=.008*sin(PI*u)-.018*bulge(u,.56,.10)*cut(z,-.55,-1.05)
  return [x*u,y,roundZ(z,x*u/width(z))]
 }
 // Nonuniform sections put extra resolution around the wheel arches and nose.
 const zs=[]
 function slice(z){if(!zs.length||z-zs[zs.length-1]>.0003)zs.push(z)}
 function span(a,b,n){for(let k=0;k<=n;k++)slice(mix(a,b,k/n))}
 span(front,-ax-rx-.018,detail(8,5,3,2))
 for(let axis of [-ax,ax]){
  const n=detail(18,13,8,5)
  for(let i=0;i<=n;i++)slice(axis-rx*cos(PI*i/n))
  if(axis<0)span(axis+rx+.018,ax-rx-.018,detail(15,10,5,3))
  else span(axis+rx+.018,rear,detail(8,5,3,2))
 }
 const N=zs.length-1
 for(let s of [-1,1]){
  patch(detail(14,9,6,3),N,0,(u,t,i,j)=>hood(s,zs[j],u))
  patch(detail(10,7,4,2),N,0,(u,t,i,j)=>shellPoint(s,zs[j],u))
  patch(1,N,2,(u,t,i,j)=>{
   let q=shellPoint(s,zs[j],0);q[0]-=s*u*.32;q[1]-=u*.025;return q
  })
  for(let axis of [-ax,ax]){
   // Inner fender and rolled wheel-arch flange.
   patch(detail(21,14,9,6),2,2,(u,t)=>[s*mix(.635,.808,t),hz+.423*sin(u*PI),axis+.423*cos(u*PI)])
   if(mid)patch(detail(22,16,9,6),2,dx?11:0,(u,t)=>{
    let z=axis-rx*cos(u*PI),q=shellPoint(s,z,0)
    return [q[0]+s*(.011+.007*sin(t*PI)),q[1]+t*.023*sin(u*PI),q[2]-.023*t*cos(u*PI)]
   })
  }
  const sill=(z,x)=>[s*x,lip(z),z]
  patch(detail(15,9,6,3),3,dx?11:0,(u,t,i,j)=>{
   const x=[.86,.984,.963,.91][j],y=[-.01,.002,.063,.134][j]
   const z=mix(-.944,.935,u)
   return [s*(x+.021*sin(u*PI)),lip(z)+y*(.72+u*.62),z]
  })
  if(mid)box(s*.966,.132,0,.098,.033,1.86,11)
  if(close){
   // Recessed door shut lines and a flush handle.
   for(let j of [-1,1]){
    patch(14,1,2,(u,t)=>{
     let z=j<0?-.833-.064*u+.112*cut(u,.23,.085):.63+.034*u-.219*cut(u,.33,.046)
     let q=shellPoint(s,z+t*.013,.088+.912*u);q[0]+=s*.007;return q
    })
   }
   patch(18,1,2,(u,t)=>{let q=shellPoint(s,mix(-.728,.432,u),.089+t*.009);q[0]+=.005*s;return q})
   let q=shellPoint(s,.448,.74)
   oval(q[0],q[1],q[2],.026,.026,.109,2,10,4)
   box(q[0]+s*.024,q[1]+.006,q[2],.023,.023,.165,9,0,.069*s)
   for(let start of [-2.27,1.46]){
    patch(17,1,2,(u,t)=>{
     let z=mix(start,start<0?-.949:2.26,u),q=hood(s,z,(start<0?.575+.12*u:.69)+t*.012)
     q[1]+=.004;return q
    })
   }
  }
  if(rs&&mid){
   patch(8,5,4,(u,t)=>{
    let z=.59+.328*u+.08*(1.-t)*(1-u)
    let q=shellPoint(s,z,.19+.48*t*cut(u,-.12,.63))
    q[0]+=.008*s;return q
   })
  }
 }
 box(0,.176,0,1.58,.107,4.09,2)
 // Lofted canopy including windshield, roof crown and tapered quarter glass.
 const roofY=[1.345,1.243,1.355][type],nose=[-.998,-1.29,-1.074][type],tail=rs?1.742:1.632
 const aPost=rs?-.467:-.221,cPost=dx?.882:rs?.549:.729
 function canopy(s,z,u){
  let frontLift=clamp((z-nose)/(aPost-nose)),backLift=clamp((tail-z)/(tail-cPost))
  let f=frontLift*backLift,lean=1-(1-f)**1.44
  const top=mix(height(z)-.023,roofY+.032-.048*(z-.158)**2,lean)
  let base=crest(z)-.041
  let w=mix(.842,.692,lean)-.056*cut(z,.7,tail)
  let shoulder=top-.064
  if(u<1){
   return [s*w*u,top-.064*u**3,z+(.056*frontLift-.046*backLift)*u*u]
  }
  let v=u-1
  return [s*(w+(.87-w)*v+.014*sin(PI*v)),mix(shoulder,base,v),z+(.056*frontLift-.046*backLift)*(1-v)]
 }
 for(let s of [-1,1]){
  for(let [start,end,k] of [[nose,aPost,1],[aPost,cPost,0],[cPost,tail,1]]){
   let n=detail(14,8,5,3)
   patch(detail(10,7,4,2),n,k,(u,t)=>canopy(s,mix(start,end,t),u*(k?.946:1)))
   if(k)patch(2,n,0,(u,t)=>canopy(s,mix(start,end,t),.946+u*.054))
   patch(detail(6,4,3,1),n,1,(u,t)=>canopy(s,mix(start,end,t),1+u))
   if(mid){
    patch(2,n,0,(u,t)=>{
     let z=mix(start,end,t),q=canopy(s,z,.993+.136*u)
     q[0]+=.006*s;q[1]+=.006;return q
    })
    patch(1,n,2,(u,t)=>{let q=canopy(s,mix(start,end,t),1.862+.13*u);q[0]+=.007*s;return q})
   }
  }
  // Diagonal A and C pillars run from the sill into the glass edge.
  for(let [from,to] of [[nose,aPost],[tail,cPost]]){
   const wide=from===tail
   patch(detail(4,3,2,1),detail(16,10,5,3),0,(u,t)=>{
    let z=mix(from,to,t)+(wide?-1:1)*u*(wide?.346:.064)
    let q=canopy(s,z,1+u*(1-t)*.91)
    q[0]+=s*.009;q[1]+=.005
    return q
   })
  }
  if(mid){
   patch(3,8,2,(u,t)=>{let q=canopy(s,.44+.073*u+.105*(1-t),1+t);q[0]+=.006*s;return q})
   patch(3,11,0,(u,t)=>{let q=canopy(s,mix(.79,tail,t)-u*.136*(1-t),1+u);q[0]+=.008*s;return q})
   let mirrorZ=rs?-.866:-.65
   box(s*.954,.969,mirrorZ,.28,.035,.058,2,0,-s*.25,s*.26)
   oval(s*1.044,1.024,mirrorZ,.126,.064,.105,0,detail(17,10,6,4),detail(9,5,3,2))
   oval(s*1.044,1.019,mirrorZ+.062,.117,.051,.041,1,detail(12,9,5,4),detail(5,4,3,2))
   box(s*1.065,1.011,mirrorZ-.083,.124,.012,.035,13)
  }
 }
 // Bumpers are closed with cross-sections matching the hood and side panels.
 function face(z,x,t){
  let s=x<0?-1:1,r=abs(x),q=shellPoint(s,z,t),cap=hood(s,z,r)
  let bump=(.021*sin(t*PI)+.011*sin(3*PI*t))*(1-r*r)
  return [q[0]*r,mix(lip(z),cap[1],t),roundZ(z,q[0]*r/width(z))+Math.sign(z)*bump]
 }
 function fascia(z,x,y,pad=.008){
  const cap=hood(1,z,abs(x))[1],t=clamp((y-lip(z))/(cap-lip(z)))
  let q=face(z,x,t)
  q[2]+=pad*Math.sign(z);return q
 }
 for(let z of [front,rear]){
  patch(detail(32,24,16,8),detail(12,8,5,3),0,(u,t)=>face(z,2*u-1,t))
  patch(detail(32,22,12,6),3,11,(u,t,i,j)=>{
   let q=face(z,2*u-1,0),edge=[-.116,.045,.046,-.12][j]
   return [q[0]*1.041,q[1]+[-.043,-.039,.018,.018][j],q[2]+edge*Math.sign(z)]
  })
 }
 // Front air dam, outer intake flutes and swept headlight lenses.
 for(let s of [-1,1]){
  patch(detail(14,10,6,2),4,4,(u,t)=>{
   let x=s*u*(.56-.087*t)
   return fascia(front,x,.222+.226*t+.025*u*u,.017)
  })
  patch(detail(11,8,5,2),4,4,(u,t)=>{
   let x=s*(.61+.312*u-.037*t)
   return fascia(front,x,.22+.255*t+.042*u,.015)
  })
  if(close)for(let i=0;i<3;i++){
   patch(7,1,9,(u,t)=>fascia(front,s*(.615+.279*u-.012*i),.263+i*.061+.037*u+.009*t,.021))
  }
  const flarePoint=(u,t,offset)=>{
   let x=s*(.42+.54*u)
   let y=.488+.053*u+.032*u*u+(.109+.014*u)*t
   return fascia(front,x,y,offset)
  }
  patch(detail(18,13,7,3),3,1,(u,t)=>flarePoint(u,t,.015))
  patch(detail(18,12,7,3),1,6,(u,t)=>flarePoint(.038+u*.904,.61+.153*t,.027))
  if(mid){
   patch(6,1,6,(u,t)=>flarePoint(.08+.81*u,.14+.089*t+.21*cut(u,.74,.98),.032))
   patch(4,1,13,(u,t)=>flarePoint(.91+.064*u,.23+.65*t,.028))
   for(let j=0;j<2;j++){
    let q=flarePoint(.38+j*.28,.4,.027)
    oval(...q,.047,.041,.026,3,10,5)
    oval(q[0],q[1],q[2]-.018,.029,.027,.019,6,9,4)
   }
  }
  if(close){
   // Secondary long lens running back into the fender.
   patch(11,3,1,(u,t)=>{
    let q=hood(s,front+.018+.39*u,.725+.154*u+.184*(1-u)*t)
    q[1]+=.013;return q
   })
   patch(11,1,6,(u,t)=>{
    let q=hood(s,front+.045+.314*u,.811+.064*u+.017*(1-u)*t)
    q[1]+=.013;return q
   })
  }
 }
 // Rear fascia, inset plate, diffuser vanes and tailpipes.
 patch(detail(33,24,14,8),4,4,(u,t)=>{
  let x=(u*2-1)*(.931-.094*t)
  return fascia(rear,x,.154+.232*t+.044*x*x,.022)
 })
 patch(detail(32,24,14,8),4,2,(u,t)=>{
  let x=(u*2-1)*.964
  return fascia(rear,x,.654+.187*t+.032*x*x,.021)
 })
 patch(detail(16,10,6,4),2,2,(u,t)=>fascia(rear,(u*2-1)*(.392-t*.039),.432+t*.185,.012))
 if(mid)for(let i=-2;i<=2;i++)box(i*.179,.201,2.22,.019,.164,.229,11,-.24)
 if(!dx)patch(detail(28,20,12,6),1,5,(u,t)=>{
  let x=(2*u-1)*.937
  return fascia(rear,x,(rs?.804:.768)+.018*t+.029*x*x,.027)
 })
 for(let s of [-1,1]){
  if(dx){
   for(let i=0;i<2;i++){
    let x=.517+.238*i
    patch(detail(30,20,13,7),3,12,(u,t)=>fascia(rear,s*(x+cos(u*TAU)*t*.114),.76+sin(u*TAU)*t*.094,.03))
    patch(detail(30,20,13,7),1,5,(u,t)=>fascia(rear,s*(x+cos(u*TAU)*(.081+.024*t)),.76+sin(u*TAU)*(.067+.02*t),.039))
    if(close)patch(20,1,5,(u,t)=>fascia(rear,s*(x+cos(u*TAU)*(.052+.007*t)),.76+sin(u*TAU)*(.044+.007*t),.042))
   }
  }else{
   patch(detail(17,11,6,3),2,12,(u,t)=>fascia(rear,s*(.393+.547*u),.678+.061*u+.136*t,.026))
   for(let row=0;row<(mid?2:1);row++)patch(detail(17,12,6,3),1,5,(u,t)=>{
    let x=.418+.509*u-.078*cut(u,.75,1.)
    return fascia(rear,s*x,.692+.044*row+.052*u+.028*cut(u,.7,.99)+.022*t,.039)
   })
   if(mid)for(let j=0;j<(rs?5:3);j++){
    patch(2,2,5,(u,t)=>fascia(rear,s*(.535+.075*j+.052*t+.023*u),.702+.063*t+.009*j,.043))
   }
  }
  patch(detail(7,5,3,2),1,12,(u,t)=>fascia(rear,s*(.69+.207*u),.454+.021*t+.02*u,.023))
  if(mid)patch(7,1,5,(u,t)=>fascia(rear,s*(.706+.168*u),.46+.008*t+.016*u,.029))
  for(let i=0;i<(dx||!close?1:2);i++){
   const r=dx?.088:.06,x=s*(.638+.144*i)
   const q=fascia(rear,x,.276,.062)
   const ring=(outer,inner,z0,z1,k)=>patch(detail(16,12,8,5),1,k,(u,t)=>[q[0]+cos(u*TAU)*mix(outer,inner,t),q[1]+sin(u*TAU)*mix(outer,inner,t),q[2]+mix(z0,z1,t)])
   ring(r,r,-.115,0,3);ring(r,r-.011,0,.002,14);ring(r-.011,.001,.001,-.019,2)
   if(close)ring(r-.021,0,.001,.45,15)
  }
 }
 if(dx){
  for(let s of [-1,1]){
   box(s*.61,1.113,2.021,.045,.312,.154,11,.31)
   box(s*1.023,1.257,2.087,.023,.165,.35,11,-.19)
  }
  patch(14,4,11,(u,t)=>[(u-.5)*2.066,1.199+.056*t+.044*(2*u-1)**2,1.93+t*.307])
  box(0,1.218,2.091,2.03,.032,.266,11,-.17)
 }else{
  for(let row=0;row<4;row++)patch(detail(24,16,10,5),1,rs?11:0,(u,t,i,j)=>{
   j+=row
   const x=u*2-1,q=hood(x<0?-1:1,rear,abs(x))
   return [q[0]*1.005,q[1]+[-.02,.031,.059,.032,.0][j],q[2]+[-.144,-.076,.005,.029,.0][j]]
  })
 }
 if(close){
  // Raised emblem on the rear panel.
  for(let i=-1;i<=1;i++)box(i*.035,.714,2.318,.017,.049,.017,14,0,0,-.32)
 }
 const corners=detail(40,26,16,9)
 for(let s of [-1,1])for(let z of [-ax,ax]){
  const hubX=.903+(z>0?.017:0)+(rs?.015:0)
  const cylinder=(r1,r2,l1,l2,kind,n=corners)=>{
   patch(n,1,kind,(u,t)=>{
    const a=u*TAU,r=mix(r1,r2,t)
    return [s*(hubX+mix(l1,l2,t)),hz+r*sin(a),z+r*cos(a)]
   })
  }
  G.motion=z<0?2:1
  const profile=close?
   [[.246,-.128],[.318,-.14],[.353,-.12],[.368,-.093],[.368,.089],[.359,.118],[.332,.139],[.295,.144],[.272,.135],[.255,.124]]:
   [[.324,-.135],[.368,-.094],[.368,.103],[.328,.14],[.263,.138]]
  patch(corners,profile.length-1,8,(u,t,i,j)=>{
   const [r,off]=profile[j]
   return [s*(hubX+off),hz+r*sin(TAU*u),z+r*cos(TAU*u)]
  })
  if(close){
   cylinder(.343,.342,.132,.134,2)
   cylinder(.3,.296,.145,.145,2)
   cylinder(.271,.257,.136,.146,3)
   cylinder(.257,.232,.146,.122,9)
   cylinder(.238,.24,.127,.038,2)
  }else cylinder(.267,.232,.142,.125,3)
  cylinder(.242,.006,.053,.053,mid?10:2)
  if(mid){
   for(let k of [1,-1])if(k===1||full)cylinder(k===1?.091:.057,k===1?.059:.001,k===1?.107:.161,k===1?.153:.162,k===1?9:2)
   cylinder(.062,.001,.155,.155,9)
  }
  let count=gt?7:rs?6:5
  for(let i=0;i<count;i++){
   const angle=TAU*i/count
   const spoke=(a,b,c,d,r1,r2,off,k)=>{
    patch(1,1,k,(u,t)=>{
     const r=mix(r1,r2,u),v=mix(mix(a,b,u),mix(c,d,u),t)
     return [s*(hubX+off+.027*u),hz+r*sin(angle)+v*cos(angle),z+r*cos(angle)-v*sin(angle)]
    })
   }
   if(close){
    spoke(-.023,-.045,.018,-.022,.05,.245,.11,9)
    spoke(-.021,.03,.019,.051,.052,.247,.11,9)
    spoke(-.016,-.038,-.011,-.03,.084,.242,.112,3)
    spoke(.012,.043,.017,.05,.074,.241,.112,3)
    if(full){
     const y=hz+.042*sin(angle),dz=z+.042*cos(angle)
     oval(s*(hubX+.158),y,dz,.007,.009,.009,3,6,3)
    }
   }else spoke(-.031,-.032,.031,.007,.0,.249,.11,9)
  }
  G.motion=z<0?3:0
  if(mid)box(s*(hubX+.087),hz,z+.164,.064,.182,.079,7)
  G.motion=0
 }
 const g=G.mesh()
 cacheCar.set(key,g);return g
}
// Cheap far silhouette. Reuses the three roof lines, lamp strips and rear wing.
function distantCar(type){
 const G=new PatchBuilder()
 const roof=[1.345,1.243,1.355][type]
 const strips=[
  [-2.29,.61,.88,.91],[-1.54,.845,.94,1.01],
  [-.98,.89,.91,.97],[-.22,roof,.69,.96],[.63,roof,.686,.98],
  [1.55,1.01,.89,1.02],[2.27,.94,.898,.94]
 ]
 for(let s of [-1,1]){
  for(let i=0;i<6;i++){
   const a=strips[i],b=strips[i+1],glass=i>=2&&i<=4
   const point=(u,t,k)=>{
    let h=mix(a[1],b[1],t),z=mix(a[0],b[0],t),w=mix(a[2],b[2],t),r=mix(a[3],b[3],t),shoulder=glass?.86:h-.058
    if(!k)return [u*s*w,h-.042*u,z]
    if(k===1)return [s*mix(w,r,u),mix(h-.042,shoulder,u),z]
    return [s*r,mix(shoulder,.155,u),z]
   }
   for(let k=0;k<3;k++)G.patch(1,1,glass&&k<2&&(i!==3||k===1)?1:0,(u,t)=>point(u,t,k))
  }
  G.box(s*.64,.743,2.281,.56,.099,.024,5)
  G.box(s*.64,.532,-2.298,.46,.085,.025,6)
  for(let axis of [-1.38,1.38]){
   G.patch(8,2,8,(u,v)=>[s*(v===0?.811:1.041),.365+(.36*(v===1?0:1))*sin(TAU*u),axis+.36*(v===1?0:1)*cos(TAU*u)])
   G.patch(7,1,9,(u,v)=>[s*1.046,.365+.23*v*sin(TAU*u),axis+.23*v*cos(TAU*u)])
  }
 }
 for(let [z,h,w,r] of [strips[0],strips[6]]){
  G.patch(2,1,0,(u,t)=>[(2*u-1)*r,mix(.155,h-.042*abs(2*u-1),t),z])
 }
 G.box(0,.304,-2.295,1.21,.19,.013,2)
 G.box(0,.256,2.275,1.58,.18,.013,2)
 G.box(0,.51,2.274,.434,.129,.017,9)
 if(type===2)G.box(0,1.235,2.08,2.05,.08,.27,11)
 return G.mesh()
}
