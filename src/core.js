'use strict';
const $=id=>document.getElementById(id),T=THREE, V=T.Vector3, Color=T.Color;
const {sin,cos,abs,min,max,sqrt,PI,atan2,hypot,floor,round,pow,exp}=Math,TAU=2*PI;
const clamp=(n,a=0,b=1)=>Math.max(a,Math.min(b,n)), mix=(a,b,p)=>a+(b-a)*p,wrap=(n,m)=>(n%m+m)%m,delta=a=>wrap(a+PI,TAU)-PI, smooth=t=>clamp(t)**2*(3-2*clamp(t));
let seed=94230;
function rand(a=0,b=1){seed=(Math.imul(1664525,seed)+1013904223)>>>0;return mix(a,b,seed/4294967296)}
const pick=a=>a[floor(rand(0,a.length))];
// Each destination owns its records. A map switch unloads the previous world.
let alpine=true
try{alpine=localStorage.getItem('aurora.region')!=='coast'}catch{}
if(location.search.includes('coast'))alpine=false
if(location.search.includes('alpine'))alpine=true
const region=alpine?'VALE DAS NEVES':'ILHA AURORA'
const saveKey=alpine?'aurora.neves.1':'aurora.festival.1'
const mapScale=alpine?.187:.38
const touch=matchMedia('(pointer: coarse)').matches||/Android/i.test(navigator.userAgent)
if(touch)document.documentElement.classList.add('mobile')
const profiles=[
 {label:'ECO',range:288,px:540000},
 {label:'EQUILIBRADO',range:407,px:1120000},
 {label:'ULTRA',range:575,px:2350000}
]
let level=touch?1:2,showStats=false
try{
 const stored=localStorage.getItem('aurora.graphics.2')
 if(stored!=null && profiles[+stored])level=+stored
 showStats=localStorage.getItem('aurora.stats')==='1'
}catch{}
function renderPlan(){return profiles[level]}
let renderer,liteMode=location.search.includes("lite");
if(!liteMode)try{renderer=new T.WebGLRenderer({canvas:$('world'),antialias:false,powerPreference:'high-performance',alpha:false})}
catch(e){liteMode=true;const old=$('world');old.replaceWith(old.cloneNode())}
if(liteMode)renderer=makeLite($('world'))
console.log('Renderer '+(liteMode?'2d':'3d'))
const world=new T.Scene(),camera=new T.PerspectiveCamera(61,1,.12,3400),overlay=$('overlay').getContext('2d');
let night=false,free=false,model=0,paint=4,mode='garage',W,H,elapsed=0,farCam=0,quality=1;

function resize(){
 W=innerWidth;H=innerHeight;camera.aspect=W/H;camera.updateProjectionMatrix();
 const scale=min(max(devicePixelRatio,!liteMode&&level===2&&mode==='garage'?1.5:1),1.8,sqrt((liteMode?640000:renderPlan().px)/(W*H)))*sqrt(quality)
 renderer.setPixelRatio(scale);renderer.setSize(W,H,false);
 const uiScale=min(devicePixelRatio,1.6,sqrt(1600000/(W*H)))
 $('overlay').width=round(W*uiScale);$('overlay').height=round(H*uiScale);overlay.setTransform(uiScale,0,0,uiScale,0,0)
}
onresize=resize;resize();
world.fog=new T.FogExp2(0xf4ad95,.00232)
const sun=new T.DirectionalLight(0xffdfa4,2.1),hemi=new T.HemisphereLight(0xfff1fa,0x927287,1.65);
sun.position.set(45,68,35);world.add(sun,hemi);
const mat=(color,extra={})=>new T.MeshLambertMaterial({color,...extra}),unlit=(color,extra={})=>new T.MeshBasicMaterial({color,...extra});
function add(geo,material,x=0,y=0,z=0,parent=world){
 const m=new T.Mesh(geo,material);m.position.set(x,y,z);parent.add(m);return m
}
