"""Build deterministic urban blocks and a spatial index for the Godot runtime.
Coordinates are metres; +Z is south. All random layout choices happen here.
"""
from collections import defaultdict
from pathlib import Path
from math import pi,sin,cos,hypot,atan2
import random, struct, json
out=Path(__file__).resolve().parents[1]/'maps'/'tokyo'
rng=random.Random(15992026)
pick=rng.choice
rand=rng.uniform
grid=list(range(-448,449,112))
def road(a): return 9 if a in (-336,0,336) else 6
batches=defaultdict(bytearray)
solids=[]
pois=[]
lights=[]
signals=[]
trees=[]
# Kind: 0 physical solid, 1 facade, 2 sign, 3 glow, 4 tiles,
# 5 ribbed siding, 6 shop windows, 7 planks, 8 asphalt marking, 9 signal, 10 shop floor.
steel='34455a'; dark='172332'; iron='445162'; concrete='888f9c'; pale='c1c7cf'
cyan='32eeff'; red='ff2449'; gold='ffb24b'; magenta='ff269e'
neon=[cyan,red,gold,magenta,'9268ff','22ffbf','ff7037','4fa6ff']
def solid(x,y,z,w,h,d,angle=0,pitch=0,surface='dry'):
    solids.append([round(a,4) for a in (x,y,z,w,h,d,angle,pitch)]+[surface])
def box(x,y,z,w,h,d,col=steel,kind=0,p=0,lod=1,hit=False,angle=0,pitch=0):
    assert w>0 and h>0 and d>0,(x,y,z,w,h,d)
    if hit: solid(x,y,z,w,h,d,angle,pitch,'support' if hit=='support' else 'dry')
    # Godot MultiMesh rows, RY * RZ, followed by linear tint and parameters.
    c,s=cos(angle),sin(angle)
    a,b=cos(pitch),sin(pitch)
    rgb=[(i/255)**2.2 for i in bytes.fromhex(col)]
    key=(int(x//112),int(z//112),lod)
    batches[key].extend(struct.pack('<20f',c*a*w,-c*b*h,s*d,x,b*w,a*h,0,y,-s*a*w,s*b*h,c*d,z,*rgb,1,kind,p,rand(0,1),0))
def sign(x,y,z,w,h,style,axis=0,lod=1):
    box(x,y,z,w,h,.14,dark,2,style,lod,angle=axis)
def post(x,z,h=6.8):
    box(x,h/2,z,.17,h,.17,iron,hit='support')
    box(x,h-.16,z,.6,.12,.62,'ffdda0',3,1)
    box(x,.51,z,.27,1.02,.27,dark,lod=2,hit='support')
    box(x,1,z,.285,.06,.285,gold,3,.6,2)
def tree(x,z,h=5):
    # Offset, clustered crown, low stone planter.
    box(x,.36,z,1.48,.51,1.48,'565966',4,0,2)
    box(x,h*.36,z,.26,h*.68,.26,'583e34',7)
    tint=pick(['518655','458071','2d6a53','316846','a34f52'])
    for i in range(5):
        box(x+rand(-.82,.82),h*.79+rand(-.42,.6),z+rand(-.8,.8),rand(1.4,2.6),rand(1.6,2.7),rand(1.6,2.7),tint,0,0,1 if i<3 else 2,angle=rand(0,pi),pitch=rand(-.48,.48))
def bench(x,z):
    for k in range(4):box(x,.58,z+.14*k,2,.12,.116,'966849',7,0,2)
    for k in [-1,1]:box(x+k*.75,.37,z+.19,.12,.46,.45,iron,lod=2)
    box(x,.9,z,2,.42,.1,'8e6647',7,0,2)
def vending(x,z):
    box(x,1.17,z,1.26,2.08,.76,pick([red,cyan,'d1deeb']),lod=2)
    box(x,1.57,z+.39,1.12,1.02,.04,'cff7ff',3,.7,2)
    for j in range(3):
        for i in range(6):
            box(x-.44+i*.176,1.24+.32*j,z+.425,.123,.22,.046,pick(neon),lod=2)
    box(x,.52,z+.39,.81,.27,.04,dark,lod=2)
    box(x+.44,.85,z+.39,.18,.16,.05,gold,3,1,2)
def ground_mark(x,z,w,d,col='e6e5d7',y=.012):
    box(x,y,z,w,.01,d,col,8,0,1)
def parking(x,z,n=5):
    for j in range(n+1):
        ground_mark(x+(j-n*.5)*2.9,z,.11,5.2)
        if j<n:box(x+(j+.5-n*.5)*2.9,.08,z-2.26,1.65,.16,.2,pale,hit=True)
    ground_mark(x,z-2.6,n*2.9,.10)
def container(x,z,l=0,angle=0):
    col=pick(['c04e31','248694','9c3d5b','236291','628e76','cbb95f'])
    y=1.3+l*2.6
    box(x,y,z,12.16,2.59,2.44,col,5,0,0,True,angle)
    for j in (-1,1):box(x,y+j*1.2,z,12.19,.10,2.51,dark,0,0,1,angle=angle)
    if angle==0:sign(x-3,y,z+1.22,3.25,1.1,20)
def crane(x,z):
    for i in (-1,1):
        for k in (-1,1):box(x+i*5,10,z+k*4,1.32,20,1.32,'ed6746',0,0,0,True)
        box(x+i*5,20,z+5,1.6,1.85,36,'f6823f',0,0,0)
        box(x+i*5,23,z-5,1,8,1,'ec7451',0,0,0)
        box(x+i*5,24,z+7,.11,.11,25,steel,0,0,0,angle=pi/2,pitch=.26)
    box(x,20,z,12,1.9,3,iron,0,0,0)
    box(x,16,z+5,4,4,4,steel,1,1,0)
def block(x,z,w,d,district,faces,anchor=False):
    # A street wall broken by reveals, parapets, setbacks and plant on the roof.
    residential=district==1
    heavy=district>=2
    height=pick([8,11,15,19,29,39]) if residential else (pick([8,9,14,18,25]) if heavy else pick([17,22,33,42,58,78,96,121]))
    if residential and abs(x)<107: height+=pick([14,32,47])
    if anchor:height=rand(88,164)
    tint=pick(['a6a69f','707a85','52576a','9e9290','586881','6f8095','39657a','57515b','696967'])
    glass=pick([0,1,2,3,4])
    if heavy:glass=pick([4,5,5])
    box(x,height/2,z,w,height,d,tint,1,glass,0,True)
    box(x,height,z,w+.68,.56,d+.68,iron,lod=0)
    if height>28:
        box(x+.1,height+1.9,z,w*.44,3.4,d*.48,steel,5,1,0)
        box(x+1,height+5,z,.22,8,.22,iron,lod=0)
        box(x+1,height+9,z,.45,.43,.45,red,3,3,0)
    for i in range(3):
        box(x+rand(-.3,.3)*w,height+.8,z+rand(-.3,.3)*d,2,1.32,2.3,concrete,5,0,1)
    ac=pick(neon)
    if height>32 and not residential:
        box(x,height-1,z,w+.08,.22,d+.08,ac,3,1.42,0)
    if residential and height<16:
        for s in (-1,1):
            box(x+s*w*.25,height+w*.055,z,w*.55,.32,d+.48,dark,lod=0,pitch=-s*.22)
    # use a local frontage coordinate system, +Z pointing to the pavement
    for side in faces:
        rot=side*pi/2
        fw,dep=(w,d) if side%2==0 else (d,w)
        def part(a,y,b,width,h,t,color=dark,kind=0,param=0,lod=1):
            v=dep*.5+b
            box(x+cos(rot)*a+sin(rot)*v,y,z-sin(rot)*a+cos(rot)*v,width,h,t,color,kind,param,lod,angle=rot)
        part(0,2.3,.04,fw-.23,4.59,.19,steel,6,glass)
        part(0,4.5,.34,fw+.15,.28,1.29,iron)
        for a in (-fw/2+.35,fw/2-.35):
            part(a,2.35,.16,.58,4.7,.45,iron)
            if not heavy and height>38:part(a,height*.47,.16,.21,height*.91,.37,ac,3,.88,0)
        if heavy:
            part(0,2.25,.19,fw*.53,4.5,.22,iron,5,1)
            part(0,5.83,.21,fw*.54,1.91,.17,dark,2,pick([5,6,20,27]))
            continue
        if not residential or abs(x)<100 or rng.random()<.31:
            tile=rng.randrange(8,32)
            part(0,3.88,.46,fw-.7,1.43,.29,dark,2,tile)
            part(0,2.97,.51,fw-.49,.066,.84,ac,3,1.95,2)
            sy=min(13,height*.6)
            part(-fw*.5+1.8,5+sy*.5,.51,2.73,sy,.32,dark,2,rng.randrange(32,64))
            if height>20:
                part(fw*.18,8.3,.37,fw*.52,4.53,.28,dark,2,rng.randrange(8,32))
                part(fw*.5-1,10.2,1.36,.35,9.3,2.1,dark,2,rng.randrange(32,64))
                if height>42:
                    part(0,23,.31,fw*.86,8,.4,dark,2,rng.randrange(8,32),0)
        else:
            for j in range(1,int(height/3.2)):
                part(0,j*3.2,.58,fw*.91,.54,1.22,pale,0,0,1)
        for j in range(3):
            part(fw*.4,6+j*3.5,.38,1.28,.7,.54,concrete,5,0,2)
        part(fw*.29,1.44,.19,2.12,2.86,.17,dark,6,2,2)
# Every address is on a surveyed pedestrian or vehicle entrance. A curb-side
# pick-up point lives on the same graph edge, separate from the shop anchor.
def address(key,kind,label,x,z,street,radius=7,price=0):
    pois.append(dict(id=key,kind=kind,label=label,x=x,z=z,street=street,radius=radius,price=price))
def venue(key,kind,label,x,z,street,price=0):
    w=26
    if kind in ['home','house']:w=19
    r=w*.5
    d=16
    h=5.2 if kind in ['home','house','clothes'] else 6.6
    tiles={'fuel':0,'garage':1,'dealer':2,'clothes':3,'police':4,'depot':5,'home':7,'house':30,'store':8,'park':25,'mansion':31,'tow':28}
    tile=tiles[kind]
    tint=[cyan,red,'679fff',magenta,'458dff',gold,'ff7833','fff8ca','ffb93c'][tile%9]
    address(key,kind,label,x,z,street,10 if kind in ['fuel','garage','depot','dealer','park'] else 8,price)
    if kind=='park':
        for j in (-1,1):
            tree(x+7*j,z-1,6.5);bench(x+4*j,z+2)
        box(x,.52,z-5,14,1.04,2,'a1a6ae',4,0,1,True)
        box(x,3.6,z-5,1.6,6,1.6,cyan,3,.9,1,angle=.6,pitch=.5)
        sign(x,2,z-3.94,7,1.8,25)
        return
    # Paved forecourt and lintel, clear drive through the centre.
    box(x,.002,z+5,w,.004,d+10,'727686',4,0,1)
    box(x,h,z,w+.9,.5,d+.81,iron,lod=0,hit=True)
    for edge in [-1,1]:
        box(x,h-.29,z+edge*(d*.5+.12),w+.71,.08,.18,tint,3,.96,1)
        box(x+edge*(w*.5+.24),h-.29,z,.12,.08,d+.42,tint,3,.96,1)
    box(x,h+.47,z,w+.32,.58,d+.32,steel,lod=0)
    sign(x,h+.38,z+8.52,w*.69,2.42,tile,lod=0)
    if kind=='fuel':
        for s in (-1,1):
            for k in (-1,1):
                xx=x+6*s
                zz=z+4*k
                box(xx,h*.5,zz,.65,h,.65,iron,hit=True)
                box(xx,.38,zz,2.2,.68,2.2,pale,hit=True)
                box(xx,1.52,zz,1.56,2.1,1.4,steel,hit=True)
                box(xx,2,zz,1.6,.75,1.45,tint,3,.88)
                sign(xx,1.91,zz+.75,1.36,.53,0)
        box(x+11,5,z+10,.43,10,.43,iron,hit=True)
        sign(x+11,8,z+10,5.1,2.2,0)
        sign(x+11,5.3,z+10,4.1,1.5,26)
        return
    for s in (-1,1):
        box(x+s*r,h*.5,z,.42,h,d,steel,4,0,0,True)
        box(x+s*(r-1.3),h*.5,z+7.84,2.6,h,.45,steel,4,0,1,True)
        box(x+s*(r-2.54),h*.5,z+8.12,.109,h,.11,tint,3,1.5)
        box(x+s*(r-2),h-.41,z,.12,.14,14,tint,3,1.42)
    for k in (-5,0,5):
        box(x,h-.48,z+k,w*.57,.15,.31,'dcffff',3,1.75)
    box(x,h*.5,z-8,w,h,.35,'797d8c',4,0,0,True)
    if kind in ['clothes','store']:
        sign(x,3.13,z-7.62,6.54,1.8,tile)
    else:
        sign(x,h*.62,z-7.72,w*.42,h*.39,tile)
    if kind in ['home','house','mansion']:
        for s in (-1,1):
            box(x+s*(r*.5+1.2),h*.5,z+7.9,r-2.4,h,.4,'757b89',4,0,1,True)
            box(x+s*(r*.5+1.2),2.3,z+8.16,r-3,2.4,.14,steel,6,3)
        if kind=='mansion':
            box(x,7.8,z,w*.88,4,d*.92,iron,1,1,0,True)
            box(x,9.9,z,w+.3,.4,d,steel,lod=0)
    if kind in ['garage','depot','tow']:
        for s in (-1,1):
            xx=x+8*s
            box(xx,1.91,z,.45,3.82,.45,'346aaa',hit=True)
            box(xx,1,z-5,6,2,2,red,hit=True)
            for j in range(7):box(xx,.25+j*.23,z-3.98,5.8,.065,.06,steel,lod=2)
            ground_mark(x+2*s,z,.16,12,gold)
        for j in range(8):
            box(x+rand(-5,5),.9,z-6,.87,1.8,.82,iron,5,0,2)
    if kind in ['clothes','store']:
        for t in (-1,1):
            for m in (-3,3):
                xx=x+7*t
                box(xx,.19,z+m,6,.38,1.32,iron,hit=True)
                box(xx,2.12,z+m,6,.045,.06,concrete)
                for s in (-1,1):box(xx+2.8*s,1.24,z+m,.056,1.75,.062,pale)
                for j in range(9):
                    a=xx-2.4+j*.6
                    color=pick(neon+[iron,pale,dark])
                    # Keep the original number of samples for each outlet.
                    # The actual garments share one mesh in retail_display.gd.
                    if kind=='clothes':
                        box(a,2.05,z+m,.018,.16,.018,concrete,lod=2)
                        box(a,.394,z+m,.54,.026,1.15,dark,lod=2)
                        box(a,.231,z+m+.672,.31,.054,.027,pale,lod=2)
                    else:
                        box(a,1.28,z+m,.46,.24,.84,color,lod=2)
                        box(a,1.74,z+m,.36,.24,.81,color,lod=2)
                        box(a,.83,z+m,.42,.24,.81,color,lod=2)
                        box(a,.54,z+m,.46,.29,.87,dark,lod=2)
    if kind=='dealer':
        for s in (-1,1):
            box(x,s*.0+.05,z+4*s,6,.1,3.5,dark,lod=1)
            ground_mark(x,z+4*s+1.76,6,.07,cyan,.11)
    if kind in ['police','depot','clothes','store']:
        # Preserve the original 1.36 m envelope, including the transparent
        # case above the display tray. Keep the Jolt compound unchanged.
        solid(x,.68,z-5,7,1.36,1.17)
        if kind in ['clothes','store']:
            box(x,.51,z-5,7,1.02,1.17,dark,5)
            box(x,.79,z-4.4,6.98,.048,.07,tint,3,1)
            box(x+1,1.61,z-5,.67,.42,.093,iron)
        else:
            box(x,.68,z-5,7,1.36,1.17,dark,4)
            box(x,.92,z-4.4,6.98,.09,.07,tint,3,1)
            box(x+1,1.66,z-5,.99,.61,.12,iron)
venues={
 (0,0):('nw','fuel','Posto Nishi'),(7,0):('ne','fuel','Posto Higashi'),
 (0,7):('sw','fuel','Posto Minami'),(7,7):('se','fuel','Posto Kai'),
 (4,2):('home','home','Casa • Aoba'),(3,2):('dealer','dealer','Tōto Motors'),(4,3):('clothes','clothes','Yokaze • Moda'),
 (3,3):('plaza','park','Praça Minamikaze'),(3,4):('garage','garage','Oficina Akatsuki'),
 (3,1):('market','store','Mercado Mikazuki'),(6,1):('villa','mansion','Vila Ariake',120000),
 (2,1):('k1','police','Koban • Nishi'),(5,2):('k2','police','Koban • Aoba'),
 (2,5):('k3','police','Koban • Minami'),(7,5):('k4','police','Koban • Kai'),
 (4,7):('depot','depot','Depósito Central'),(1,6):('tow','tow','Central de guincho'),
 (5,3):('apt1','house','Casa Mitsuba',5000),(6,2):('apt2','house','Casa Midori',15500),
 (4,1):('cafe','store','Loja Aoba'),(1,2):('w1','clothes','Yokaze • Nishi'),(1,5):('g1','garage','Oficina Sul'),
 (7,3):('garden','park','Jardim Leste'),(2,6):('yard','park','Ponto de coleta'),
 (2,3):('waste','park','Praça Central'),(5,1):('north','park','Parque Norte'),
 (7,6):('park','park','Parque do cais'),(0,4):('industry','store','Loja industrial'),
 (2,2):('print','store','Mercado Central'),(6,0):('apt3','house','Casa Norte',24500)}
# Reserve the southern four plots for a closed port event. Public roads skirt the perimeter.
for i,x0 in enumerate(grid[:-1]):
 for j,z0 in enumerate(grid[:-1]):
    if i in [5,6] and j in [5,6]:continue
    west=x0+road(x0);east=x0+112-road(x0+112)
    north=z0+road(z0);south=z0+112-road(z0+112)
    sector=(i>=4)+2*(j>=4)
    street=z0+112
    cx=x0+56;cz=z0+56
    # Continuous pedestrian platforms. Sidewalks at entrances have a flush apron.
    for a in (west+2.1,east-2.1):
        for start,end in [(north+.6,cz-7),(cz+7,south-.6)]:
            box(a,.063,(start+end)/2,4.2,.126,end-start,'95929c',4,0,1,True)
        for dz in (-26,26):
            post(a+(-1.5 if a<cx else 1.5),cz+dz)
    box((east+west)/2,.063,north+2.1,east-west-8.4,.126,4.2,'868898',4,0,1,True)
    special=venues.get((i,j))
    center=cx+(-24 if i==4 else (24 if i==3 else 0))
    gap=9 if special else 3.15
    for lo,hi in [(west+4.2,center-gap),(center+gap,east-4.2)]:
        box((lo+hi)/2,.063,south-2.1,hi-lo,.126,4.2,'989695',4,0,1,True)
    if special:
        k,f,l,*price=special
        venue(k,f,l,center,south-15,street,*price)
    # Two opposing bands with a 12+ metre alley. Main shops use a southern slot.
    for side in [-1,1]:
        lo=west+5.6;hi=east-5.6
        segments=[(lo,hi)]
        if special and side==1:segments=[(lo,center-15),(center+15,hi)]
        for a,b in segments:
            if b-a<7:continue
            count=max(1,round((b-a)/pick(([14,19,22] if sector<2 else [23,32,39]))))
            if i in (3,4) and j in (2,3): count=max(count,2) if b-a>25 else count
            span=(b-a)/count
            for n in range(count):
                x=a+span*(n+.5)
                depth=rand(17,30) if sector!=1 else rand(13,24)
                z=south-5.14-depth*.5 if side==1 else north+5.14+depth*.5
                if not special and side==1 and n==count//2 and (i+j)%3==0:
                    parking(x,south-10,max(2,int(span/3.2)))
                    continue
                if sector==3 and j>=5 and i>=4 and side<0 and n!=0:
                    for m in range(4):
                        for level in range(rng.randrange(1,4)):container(x,z-5+3*m,level)
                    continue
                faces=[0 if side==1 else 2]
                if n==0 and a==lo:faces.append(3)
                if n==count-1 and b==hi:faces.append(1)
                block(x,z,span-rand(1.1,2.7),depth,sector,faces,abs(x)<95 and abs(z)<155 and n==0)
    for dx in [-31,-11,11,31]:
        if abs(cx+dx-center)<gap+1: continue
        if dx==-31: vending(cx+dx,south-3.4)
        elif sector==1 or dx==31:tree(cx+dx,south-1.45,rand(4,6.9))
        else:bench(cx+dx,south-3)
    # Hanging service lines, pairs of utility poles, drains at the edge.
    for a in (west+1.1,east-1.1):
        for dz in (-33,33):
            box(a,5,cz+dz,.21,10,.21,iron,lod=2,hit='support')
            box(a,9.6,cz+dz,2.14,.12,.14,iron,lod=2)
        for offset in (-.72,.72):
            for k in (-1,1):
                box(a+offset,9.21,cz+k*16.5,33.02,.036,.036,dark,lod=2,angle=-pi*.5,pitch=.025*k)
        box(a+(-1.41 if a<cx else 1.41),.008,cz+22,.51,.012,1.05,iron,5,0,2)
    if sector>=2 and i not in [3,4] and j!=4:
        for k in range(3):container(cx+18,cz+3*k,0)
# Human-scale perimeter: promenade, quay walls, guard rail, then visible sea.
for side in [-1,1]:
    for rot in (0,pi*.5):
        x=side*511.35*sin(rot);z=side*511.35*cos(rot)
        box(x,.66,z,1024,1.32,1.28,concrete,4,0,0,True,rot)
        box(x,1.42,z,1024,.17,1.36,iron,0,0,0,angle=rot)
        for a in range(-496,512,32):
            box(x+a*cos(rot),1.56,z-a*sin(rot),2.3,.14,1.47,gold,3,1.1,1,angle=rot)
for k in range(-420,445,56):
    if k<-100:crane(k,482)
    else:
        for j in range(4):
            for level in range(rng.randrange(1,4)):
                container(k,479+3*j,level)
    if k>0:crane(482,k)
    else:
        for a in (-12,12):tree(476,k+a,7)
    block(k,-487,rand(24,44),27,0,[0])
    block(-484,k,29,rand(28,48),2 if k>0 else 0,[1])
    post(464,k);post(k,464)
# Rooftops beyond water: non-playable distant skyline.
for i in range(150):
    t=rand(0,pi*2);v=rand(670,930)/max(abs(cos(t)),abs(sin(t)))
    h=rand(17,152)
    box(v*cos(t),h*.5-5,v*sin(t),rand(27,50),h,rand(25,53),steel,1,1,0)
# Viaduct, rises from same surface as city street, collision uses same orientation.
for a,b,ya,yb in [(-432,-364,0,7),(-364,364,7,7),(364,432,7,0)]:
    length=hypot(b-a,yb-ya)
    theta=atan2(yb-ya,b-a)
    def slab(lift,offset,h,d,color,t=0,hit=False):
        box((a+b)*.5-lift*sin(theta),(ya+yb)*.5+lift*cos(theta),56+offset,length,h,d,color,t,0,0,hit,pitch=theta)
    slab(-.32,0,.64,12,'4a4b55',0,True)
    for side in [-1,1]:
        slab(.45,5.75*side,.9,.5,concrete,0,True)
        slab(.59,5.48*side,.13,.05,gold,3)
    slab(.012,0,.018,.14,pale,8)
for x in range(-308,330,56):
    if x%112:
        for side in (-1,1):
            box(x,3.25,56+side*4.91,1.54,6.5,1.42,concrete,4,0,0,True)
        box(x,5.9,56,2,1,11.7,concrete,0,0,0)
        post(x,63,11)
# Cut and cover in two sections, with an at-grade intersection between.
for x in (-280,-168):
    box(x,5.89,-280,88,.8,13.5,iron,4,0,0,True)
    for s in [-1,1]:
        box(x,2.78,-280+s*6.65,88,5.56,.5,iron,4,0,0,True)
        box(x,1.32,-280+s*6.34,88,.28,.11,gold,3,1)
        box(x,5.4,-280+s*3,88,.11,.23,'8beeee',3,1)
    for offset in range(-41,42,8):
        box(x+offset,5.16,-280,.3,.42,13,steel)
    ground_mark(x,-280,88,.1)
# Competition terminal. No public traffic flows through the closed course.
address('port','track','Terminal 06 • Drift',224,309,336,16)
for s in (-1,1):
    box(224+97*s,.69,224,1.3,1.38,194,iron,5,0,0,True)
    for end in (-1,1):
        box(224+53*end,.69,224+97*s,88,1.38,1.3,steel,5,0,0,True)
    box(224+8*s,3.26,321,.7,6.52,.7,'ea461c',0,0,0,True)
    box(224+7.6*s,3.26,321,.11,6.6,.73,gold,3,1.4)
    for a in range(135,314,15):
        if s>0 and abs(a-224)<22:continue
        container(a,133 if s<0 else 315,0)
sign(224,6.7,321,16,2.2,6,lod=0)
box(294,1.3,157,17,2.6,1.6,'d34522',5,0,0,True)
box(294,1.59,157.84,17,.29,.1,'ffd48a',3,1)
solid(311,.006,247,13,.012,126,surface='gravel')
box(311,.006,247,13,.012,126,'938576',4,1)
for x in (136,156,169,182,304,318):ground_mark(x,237,.16,130,gold,.02)
for r in (32,52,68):
    for j in range(96):
        t=j*pi/48
        box(235+sin(t)*r,.011,229+cos(t)*r,r*.057,.01,.19,'faf9e8',8,0,1,angle=t)
for x in (214,234):
    box(x,.12,307,.12,.24,7,gold,lod=1)
# Intersections with opposite phases. IDs are stable across clients.
nodes=[]
edges=[]
for x in grid:
    for z in grid:
        if (x,z)==(224,224):continue
        nodes.append([x,z])
        for side in (-1,1):
            for hor in (0,1):
                if hor:
                    a=x+side*(road(x)+.9);b=z-side*(road(z)+.88)
                else:
                    a=x+side*(road(x)+.88);b=z+side*(road(z)+.9)
                # group same-axis signal lenses in one multimesh
                box(a,2.6,b,.18,5.2,.18,dark,hit='support')
                box(a,5.1,b,1.4,.58,.41,dark,angle=hor*pi/2)
                for index in range(3):
                    box(a+(.43*(index-1) if not hor else 0),5.1,b+(.43*(index-1) if hor else 0),.28,.28,.44,pale,9,3*hor+index,1,angle=hor*pi/2)
for k,(x,z) in enumerate(nodes):
    for xy in ([x+112,z],[x,z+112]):
        if xy in nodes:edges.append([k,nodes.index(xy)])
# Local fit-outs follow the finished layout and leave its RNG sequence intact.
from venue_art import showroom, retail
for shop in pois:
    if shop['kind']=='dealer':
        showroom(shop['x'],shop['z'],box,sign)
    if shop['kind'] in ['clothes','store']:
        retail(shop['x'],shop['z'],box,sign,shop['kind']=='clothes')
# Corner address drop-offs and stop lines calculated from this same plan.
index=[]
with (out/'blocks.dat').open('wb') as buf:
    for key,v in sorted(batches.items()):
        index.append([*key,buf.tell(),len(v)//80])
        buf.write(v)
plan=dict(size=1024,step=112,nodes=nodes,edges=edges,poi=pois,boxes=solids,blocks=index)
(out/'plan.json').write_text(json.dumps(plan,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
print(len(pois),'addresses,',len(nodes),'nodes,',len(edges),'edges,',len(solids),'solids,',sum(v[-1] for v in index),'box instances')
