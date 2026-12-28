"""Original parametric S15 study. Run: blender -b -t 4 -P tools/build_silvia.py
Design coordinates x right, z rearward, h up (metres); Blender (x, -z, h).
Names and pivot points are a contract with the Godot vehicle rig.
"""
from pathlib import Path
from math import sin, cos, pi, sqrt, copysign, radians, atan2
import bpy
from mathutils import Vector
from collections import defaultdict

root = Path(__file__).resolve().parents[1]
out = root / 'vehicles/silvia_s15'
builds = root.parent / 'builds'
builds.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
V = Vector
tau = 2*pi
def b(p): return V((p[0],-p[1],p[2]))
def seq(n): return [j/n for j in range(n+1)]
def mix(a,c,t): return a+(c-a)*t
def interp(points,x):
    if x<=points[0][0]: return points[0][1]
    for (a,y),(c,w) in zip(points,points[1:]):
        if x<=c: return mix(y,w,(x-a)/(c-a))
    return points[-1][1]
def sp(x,k): return copysign(abs(x)**k,x)

# Materials use linear colours.
def mat(name,col,metal=0.,rough=.48,alpha=1.,glow=0.):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*col,alpha)
    m.use_nodes=True
    n=m.node_tree.nodes.get('Principled BSDF')
    for key,val in [('Base Color',(*col,1)),('Metallic',metal),('Roughness',rough),('Alpha',alpha),('Emission Color',(*col,1)),('Emission Strength',glow)]:
        n.inputs[key].default_value=val
    if alpha<1: m.surface_render_method='BLENDED'
    return m
paint=mat("Pearl white • WK0",(.88,.886,.89),.16,.212)
pearl=mat("Pearl • recess",(.48,.52,.545),.24,.33)
black=mat("Trim",(.011,.014,.018),.03,.36)
rubber=mat("EPDM",(.012,.014,.016),0,.74)
tread=mat("Silica",(.022,.024,.026),0,.81)
liner=mat("Liner",(.003,.004,.006),0,.9)
vent=mat("Intake",(.002,.003,.005),0,.88)
chrome=mat("Chrome",(.72,.78,.84),.89,.16)
alloy=mat("Alloy",(.52,.55,.57),.66,.275)
steel=mat("Gunmetal",(.099,.116,.126),.83,.31)
rotor=mat("Rotor",(.28,.285,.29),.78,.44)
motor=mat("Valve cover",(.095,.10,.11),.38,.66)
red=mat("Red",(.62,.009,.006),.18,.24,1.,.12)
garnet=mat("Tail housing",(.19,.003,.005),.32,.23)
clear=mat("Optic",(.62,.76,.83),.48,.12,.235)
glass=mat("Green glass",(.035,.067,.082),.36,.13,.65)
quarter=mat("Tint",(.034,.068,.08),.32,.15,.77)
mirror=mat("Mirror",(.56,.62,.67),.95,.07)
beam=mat("Bulb",(.82,.91,1.),.25,.2,1.,.62)
amber=mat("Amber",(.98,.225,.018),.35,.21)
fabric=mat("Anthracite",(.039,.044,.049),0,.94)
seat=mat("Alcantara",(.089,.099,.108),0,.86)
dash=mat("Dashboard",(.025,.029,.033),0,.61)
gauge=mat("Cluster",(.005,.008,.013),0,.27)
ivory=mat("Ivory",(.86,.87,.84),.1,.43)
orange=mat("Needle",(.97,.14,.025),0,.31,1.,.38)

# Geometry is batched by moving component and material.
parts={}
data=defaultdict(lambda: ([],[],[]))
def part(name,pivot=(0,0,0),parent=None):
    global current
    current=name
    obj=bpy.data.objects.new(name,None)
    obj.empty_display_size=.055
    bpy.context.scene.collection.objects.link(obj)
    if parent:
        obj.parent=parts[parent][0]
    obj.location=b(pivot)-(parts[parent][1] if parent else V())
    parts[name]=obj,b(pivot)
def select(name):
    global current
    current=name
def surf(points,faces,m,normal=None,smooth=True):
    verts,polys,mats=data[current]
    base=len(verts)
    pts=[b(p)-parts[current][1] for p in points]
    if normal is not None:
        n=b(normal)
        # Determine winding from the centre of the patch.
        f=faces[len(faces)//2]
        if (pts[f[1]]-pts[f[0]]).cross(pts[f[-1]]-pts[f[0]]).dot(n)<0:
            faces=[tuple(reversed(f)) for f in faces]
    verts.extend(pts)
    polys.extend(tuple(base+j for j in f) for f in faces)
    mats.extend([(m,smooth)]*len(faces))
def grid(rows,m,normal=None,loop=False,smooth=True):
    n=len(rows[0])
    fs=[]
    for i in range(len(rows)-1):
        for j in range(n if loop else n-1):
            a=i*n+j
            c=i*n+(j+1)%n
            fs.append((a,c,c+n,a+n))
    surf([p for row in rows for p in row],fs,m,normal,smooth)
def patch(u,v,fn,m,normal,smooth=True):
    grid([[fn(i,j) for i in u] for j in v],m,normal,False,smooth)
def axes(d):
    d=V(d).normalized()
    r=d.cross(V((0,0,1)) if abs(d.z)<.9 else V((0,1,0))).normalized()
    return r,d.cross(r)
def tube(path,r,m,n=7,closed=False,cap=False):
    path=[V(x) for x in path]
    rows=[]
    for i,p in enumerate(path):
        prev=path[i-1] if i or closed else p
        nex=path[(i+1)%len(path)] if i+1<len(path) or closed else p
        d=(nex-prev).normalized()
        if not i: a,k=axes(d)
        else:
            a=(a-d*a.dot(d)).normalized()
            k=d.cross(a)
        rows.append([p+r*(cos(tau*j/n)*a+sin(tau*j/n)*k) for j in range(n)])
    if closed: rows.append(rows[0])
    # design -> Blender is a reflection, reverse the ring order for outward normals
    grid([row[::-1] for row in rows],m,loop=True)
    if cap:
        surf(rows[0],[tuple(range(n))],m,path[0]-path[1],False)
        surf(rows[-1],[tuple(range(n))],m,path[-1]-path[-2],False)
def rod(a,k,r,m,n=12):
    tube([a,k],r,m,n,False,True)
def box(p,size,m,rot=0.,axis=0):
    from mathutils import Matrix
    r=Matrix.Rotation(rot,3,'XYZ'[axis])
    pts=[V(p)+r@V((a*size[0]*.5,c*size[1]*.5,d*size[2]*.5)) for d in [-1,1] for c in [-1,1] for a in [-1,1]]
    surf(pts,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(1,5,7,3),(3,7,6,2),(2,6,4,0)],m,smooth=False)
def oval(p,size,m,k=1.,n=20,rings=10,rot=0.,axis=0):
    from mathutils import Matrix
    r=Matrix.Rotation(rot,3,'XYZ'[axis])
    rows=[]
    for i in seq(rings):
        a=pi*(i-.5)
        row=[]
        for j in range(n):
            t=-tau*j/n
            row.append(V(p)+r@V((size[0]*sp(cos(a)*cos(t),k),size[1]*sp(cos(a)*sin(t),k),size[2]*sp(sin(a),k))))
        rows.append(row)
    grid(rows,m,loop=True)
def ring(center,axis,radius,r,m,n=28,s=6):
    a,k=axes(axis)
    tube([V(center)+radius*(a*cos(tau*j/n)+k*sin(tau*j/n)) for j in range(n)],r,m,s,True)
def poly(pts,m,n):
    surf(pts,[tuple(range(len(pts)))],m,n,False)
def outline(rows,m=black,r=.0035):
    tube(rows[0]+[a[-1] for a in rows[1:-1]]+rows[-1][::-1]+[a[0] for a in rows[-2:0:-1]],r,m,6,True)
def finish():
    for name,(vs,fs,attrs) in data.items():
        mesh=bpy.data.meshes.new(name+'Geometry')
        mesh.from_pydata(vs,[],fs)
        mats=list(dict.fromkeys(m for m,s in attrs))
        for m in mats: mesh.materials.append(m)
        for f,(m,s) in zip(mesh.polygons,attrs):
            f.material_index=mats.index(m)
            f.use_smooth=s
        mesh.update()
        obj=parts[name][0]
        child=bpy.data.objects.new(name+'Mesh',mesh)
        child.parent=obj
        bpy.context.scene.collection.objects.link(child)

# Side stations: longitudinal coordinate, half-width, crown, shoulder.
stations=[
 (-2.19,.592,.589,.542),(-2.12,.708,.629,.548),(-2.00,.779,.657,.580),
 (-1.89,.811,.672,.628),(-1.72,.832,.712,.685),(-1.57,.84,.732,.711),
 (-1.4,.846,.753,.735),(-1.25,.8475,.77,.75),(-1.10,.843,.789,.761),
 (-.91,.837,.812,.768),(-.72,.832,.82,.776),(-.48,.829,.821,.779),
 (0,.826,.828,.789),(.5,.829,.837,.799),(.79,.835,.842,.808),
 (1.05,.845,.842,.816),(1.25,.8475,.844,.817),(1.47,.844,.847,.821),
 (1.7,.837,.85,.816),(1.96,.821,.845,.797),(2.1,.787,.831,.765),
 (2.18,.737,.795,.745),(2.2225,.69,.746,.725)]
def profile(z,idx): return interp([(s[0],s[idx]) for s in stations],z)
def width(z): return profile(z,1)
def crown(z): return profile(z,2)
def shoulder(z): return profile(z,3)
def side_x(z,h):
    k=h/shoulder(z)
    fall=interp([(0,.085),(.18,.063),(.27,.039),(.43,.018),(.63,.004),(.79,.0),(.85,.002),(.91,.0),(.966,.012),(1,.035)],k)
    flare=max(0,1-abs(abs(z)-1.2625)/.54)
    return width(z)-fall*(1-.84*flare*max(0,min(1,(1-k)*3)))
def sill(z):
    r=abs(abs(z)-1.2625)
    if r<=.36: return .328+sqrt(max(0,.36**2-r*r))
    if r<=.383: return .328-(r-.36)*7.74
    return .15
def side_points(a,c):
    return sorted(set([a,c]+[s[0] for s in stations if a<s[0]<c]+[mix(a,c,i/24) for i in range(1,24)] +
      [s*1.2625+cos(t*pi/32)*.36 for t in range(33) for s in [-1,1] if a<s*1.2625+cos(t*pi/32)*.36<c]+
      [s*1.2625+d*.383 for s in [-1,1] for d in [-1,1] if a<s*1.2625+d*.383<c]))
part('Chassis')
box((0,0,.199),(1.34,3.65,.125),liner)
box((0,.19,.335),(1.42,1.75,.29),dash)
for s in [-1,1]:
    box((s*.635,.025,.18),(.055,3.81,.086),steel)
    for axle in [-1.2625,1.2625]:
        # Dark inner tubs and folded return lip.
        arc=[(axle+.381,.145)]+[(axle+.36*cos(pi*t),.328+.36*sin(pi*t)) for t in seq(36)]+[(axle-.381,.145)]
        grid([[(s*x,z,h) for z,h in arc] for x in [.509,.798]],liner,(0,0,-1))
        poly([(s*.512,z,h) for z,h in arc],liner,(s,0,0))
        tube([(s*(side_x(z,h)-.002),z,h) for z,h in arc],.007,pearl,7)
        tube([(s*(side_x(z,h)-.005),z,h-.006) for z,h in arc],.004,black,6)
part('CabinFloor')
box((0,.50,.296),(1.47,1.94,.194),fabric)
box((0,1.047,.724),(1.455,.87,.152),dash)
box((0,-.745,.518),(1.389,.085,.53),black)
for s,label in [(-1,'L'),(1,'R')]:
    for name,a,c in [('Fender',-1.906,-.77),('Door',-.77,.637),('Quarter',.637,1.97)]:
        part(name+label,(s*.77,a,.59))
        rows=[]
        for z in side_points(a,c):
            low=sill(z)
            top=shoulder(z)
            rows.append([(s*side_x(z,h),z,h) for h in [low+(top-low)*t for t in (0,.07,.145,.25,.43,.57,.7,.786,.84,.89,.94,.977,1)]])
        grid(rows,paint,(s,0,0))
        if name=='Door':
            for row in (rows[0],rows[-1]):
                tube(row,.0036,black,7)
            tube([row[0] for row in rows],.0028,black)
            # Recess and handle
            x=side_x(.493,.685)
            oval((s*x,.493,.685),(.005,.077,.026),pearl,.77,16,8)
            oval((s*(x+.009),.49,.694),(.011,.065,.012),paint,.56,16,8)
            rod((s*x,.588,.69),(s*(x+.006),.588,.69),.009,chrome,12)
            box((s*.732,-.022,.58),(.063,1.303,.32),dash)
            oval((s*.695,.039,.575),(.034,.335,.05),fabric,.55,16,8)
        if name=='Fender':
            x=side_x(-.813,.513)
            oval((s*x,-.813,.513),(.007,.044,.017),chrome,.67,16,6)
            oval((s*(x+.004),-.813,.513),(.008,.035,.013),clear,.6,16,6)
            oval((s*(x+.009),-.813,.513),(.003,.014,.007),amber,.67,12,4)
        if name=='Quarter' and s==1:
            tube([(side_x(z,h)+.001,z,h) for z,h in [(1.699+.077*cos(t*tau/32),.628+.078*sin(t*tau/32)) for t in range(32)]],.002,steel,6,True)
    part('Rocker'+label)
    patch(seq(24),seq(6),lambda u,v:(s*(.793+.036*(1-v)**2+.013*abs(u-.5)*2),mix(-.876,.876,u),.136+.128*v-.028*sin(pi*u)*v),paint,(s,0,0))
    tube([(s*.82,mix(-.875,.875,u),.14) for u in seq(15)],.009,pearl)
    for end in [-1,1]:
        poly([(s*.79,.876*end,.265),(s*.79,.876*end,.135),(s*.844,.876*end,.135)],pearl,(0,end,0))
    # Shoulder fillet joins waist rail to glass.
    part('Belt'+label)
    patch(seq(33),seq(6),lambda u,v:(s*mix(side_x(z:=mix(-.865,1.544,u),shoulder(z)),.734,v),z,mix(shoulder(z),crown(z),v**.65)),paint,(s,0,1))
    tube([(s*.752,z,mix(shoulder(z),crown(z),.77)) for z in [mix(-.805,1.217,t) for t in seq(28)]],.009,black)
# Top front: bowed bonnet, shoulders, dipping leading edge.
def bonnet(x,t):
    q=abs(x)
    z=mix(-2.161+.184*q**2,-.872+.074*q*q,t)
    w=side_x(z,shoulder(z))
    h=mix(crown(z),shoulder(z),q**3.6)+.009*sin(pi*t)*max(0,1-abs(q-.66)*9)
    return x*w,z,h
part('Hood',(0,-.831,.798))
hood=[[bonnet(mix(-.765,.765,t),v) for t in seq(38)] for v in seq(28)]
grid(hood,paint,(0,0,1))
outline(hood,black,.0037)
for s,label in [(-1,'L'),(1,'R')]:
    select('Fender'+label)
    patch(seq(11),seq(30),lambda t,v:bonnet(s*mix(.765,1,t),v),paint,(0,0,1))
    # Blend the tip down to the lens.
    patch(seq(12),seq(6),lambda u,v: (s*mix(.753,side_x(z:=mix(-1.979,-1.906,u),shoulder(z)),v),z,mix(.588,shoulder(z),v)),paint,(s,0,1))
part('Trunk',(0,1.521,.84))
def deck(x,t):
    z=mix(1.517-.04*x*x,2.202-.12*x*x,t)
    return (x*side_x(z,shoulder(z)),z,mix(crown(z),shoulder(z),x**4))
rows=[[deck(mix(-1,1,u),t) for u in seq(36)] for t in seq(16)]
grid(rows,paint,(0,0,1))
for s in [-1,1]:
    tube([deck(s*.685,t) for t in seq(25)],.0034,black)
tube(rows[0],.003,black)

# Glasshouse. Both pillars, a slim B-post and a triangular quarter light.
def screen(u,t):
    return (u*mix(.753,.604,t),mix(-.872+.094*u*u,-.203+.062*u*u,t)-.033*sin(t*pi),mix(.812-.009*u*u,1.234-.034*u*u,t)+.035*sin(t*pi))
def back(u,t):
    return (u*mix(.718,.577,t),mix(1.536-.21*u*u,.876-.038*u*u,t)+.013*sin(t*pi),mix(.843-.007*u*u,1.204-.033*u*u,t)+.029*sin(t*pi))
for fn,name in [(screen,'Windshield'),(back,'Backlight')]:
    rows=[[fn(2*u-1,t) for u in seq(24)] for t in seq(12)]
    part(name)
    grid(rows,glass if name=='Windshield' else quarter,(0,-1 if name=='Windshield' else 1,1))
    part('Seal'+name)
    outline(rows,black,.011)
    for a,c in [(0,.048),(.955,1)]:
        patch(seq(20),seq(3),lambda u,t:V(fn(2*u-1,mix(a,c,t)))+V((0,0,.002)),black,(0,0,1))
    if fn==back:
        for j in range(1,9):
            tube([fn(1.91*u-.955,j/9) for u in seq(16)],.00082,steel,4)
    else:
        for x in [-.37,.27]:
            rod((x-.15,-.83,.838),(x+.06,-.79,.88),.007,black)
            tube([V(fn(x-.28+u*.684,.088+.035*u))+V((0,-.006,.004)) for u in seq(10)],.008,rubber)
part('Roof')
def roof(u,t):
    p=V(screen(u,1)).lerp(V(back(u,1)),t)
    return p+V((.011*u*sin(t*pi),0,.064*sin(t*pi)))
patch([2*u-1 for u in seq(28)],seq(24),roof,paint,(0,0,1))
for s,label in [(-1,'L'),(1,'R')]:
    select('Roof')
    tube([screen(s,t) for t in seq(16)],.029,paint,10)
    tube([roof(s,t) for t in seq(22)],.028,paint,10)
    tube([roof(s*.942,t) for t in seq(22)],.0038,black)
    def sideglass(t,k):
        z=mix(-.768+.656*k,1.268-.467*k,t)
        h=mix(.805+.024*t,1.176-.023*t+.069*sin(t*pi),k)
        return (s*(.762-.152*k+.012*sin(pi*k)),z,h)
    for name,a,c in [('Glass',0,.697),('Post',.697,.747),('QuarterGlass',.747,1.)]:
        parent='Door'+label if name=='Glass' else None
        part(name+label,parent=parent)
        rows=[[sideglass(mix(a,c,u),t) for u in seq(16)] for t in seq(7)]
        grid(rows,glass if name=='Glass' else (black if name=='Post' else quarter),(s,0,0))
        select('Door'+label if parent else 'Roof')
        outline(rows,rubber,.0095)
    select('Roof')
    patch(seq(10),seq(16),lambda u,t:V(screen(s,t)).lerp(V(sideglass(0,t)),u),paint,(s,0,1))
    patch(seq(6),seq(17),lambda u,t:V(roof(s,t)).lerp(V(sideglass(t,1)),u),paint,(s,0,1))
    def pillar(u,t):
        a=V(sideglass(1,t))
        c=V(back(s,t))
        p=a.lerp(c,u)
        p.y+=.226*sin(u*pi)*(1-t)**1.65
        p.x+=s*.013*sin(u*pi)
        p.z+=.012*sin(u*pi)
        return p
    patch(seq(16),seq(16),pillar,paint,(s,1,1))
    # Tapered painted C-pillar fills the rear shoulder.
    patch(seq(12),seq(8),lambda u,t:V(pillar(1,t)).lerp(V(sideglass(1,t)),u)+V((s*.028*sin(pi*u),.16*(1-t)*sin(pi*u),-.005)),paint,(s,1,1))
    select('Roof')
    patch(seq(12),seq(5),lambda u,t:V(back(s*u,0)).lerp(V(deck(s*.94*u,0)),t),paint,(0,0,1))
    # Door mirrors.
    part('Mirror'+label,(s*.76,-.614,.86),'Door'+label)
    poly([(s*.761,-.752,.817),(s*.714,-.558,.939),(s*.757,-.56,.813)],black,(s,0,0))
    rod((s*.74,-.621,.84),(s*.861,-.575,.861),.026,black)
    oval((s*.876,-.592,.888),(.102,.067,.056),paint,.74,22,10,rot=.135*s,axis=1)
    oval((s*.881,-.559,.887),(.091,.039,.046),black,.74,20,10,rot=.135*s,axis=1)
    oval((s*.881,-.55,.887),(.085,.034,.041),mirror,.74,20,10,rot=.135*s,axis=1)

# Front bumper skin with three recessed, chamfered ducts.
def front(x,h):
    z=interp([(.13,-2.21),(.155,-2.2225),(.184,-2.196),(.216,-2.175),(.285,-2.171),(.42,-2.19),(.475,-2.209),(.514,-2.21),(.548,-2.187),(.60,-2.158),(.7,-2.115)],h)
    return z+.13*x*x+.178*(abs(x)/.808)**6
def face(x,h,off=0):
    return (x,front(x,h)+off,h)
part('FrontBumper',(0,-2.056,.354))
hs=[.13,.15,.159,.181,.214,.265,.33,.39,.425,.466,.493,.515,.54,.555,.579,.601]
patch([mix(-.799,.799,u) for u in seq(64)],hs,lambda x,h:face(x,h),paint,(0,-1,0))
tube([face(mix(-.79,.79,t),.137,-.003) for t in seq(50)],.008,black)
for s in [-1,1]:
    patch(seq(16),seq(7),lambda u,t:V(face(x:=s*mix(.72,.799,u),.598)).lerp(V((s*.793,mix(-1.937,-1.897,u),.629)),t),paint,(s,-1,1))
    patch(seq(12),hs,lambda u,h:(s*mix(.799,side_x(-1.906,h),u)+s*.009*sin(pi*u),mix(front(.799,h),-1.906,u),h),paint,(s,-.2,0))
def duct(coords):
    # Four corner control points, rounded with Chaikin subdivision.
    corners=[V(v) for v in coords]
    for _ in range(3):
        corners=[corners[i-1].lerp(p,k) for i,p in enumerate(corners) for k in (.111,.889)]
    ctr=sum(corners,V((0,0)))/len(corners)
    def lip(k,offset):
        return [face(*ctr.lerp(p,k),offset) for p in corners]
    grid([lip(1.13,-.003),lip(1.075,-.018),lip(1.03,-.020)],paint,(0,-1,0),True)
    grid([lip(1.03,-.019),lip(.969,-.014),lip(.92,-.008)],steel,(0,-1,0),True)
    grid([lip(.95-.94*k,-.012) for k in seq(9)],vent,(0,-1,0),True)
    ring_pts=lip(.05,-.012)
    surf([face(*ctr,-.006)]+ring_pts,[(0,1+i,1+(i+1)%len(corners)) for i in range(len(corners))],vent,(0,-1,0))
    # Grille slats individually follow bumper curvature.
    for j in range(1,11):
        h=mix(min(p.y for p in corners),max(p.y for p in corners),j/11)
        xs=[mix(a.x,p.x,(h-a.y)/(p.y-a.y)) for i,p in enumerate(corners) if min((a:=corners[i-1]).y,p.y)<=h<max(a.y,p.y)]
        if len(xs)>1:
            tube([face(mix(min(xs),max(xs),.054+.892*u),h,-.015) for u in seq(12)],.002,steel,4)
duct([(-.381,.208),(.381,.208),(.327,.419),(-.327,.419)])
for s in [-1,1]:
    duct([(s*.484,.214),(s*.718,.239),(s*.746,.435),(s*.428,.425)])
    duct([(s*.768,.244),(s*.786,.26),(s*.787,.431),(s*.775,.40)])
# Leading panel below the hood, lightning badge.
patch(seq(36),seq(5),lambda u,v:V(face(x:=bonnet(u*1.53-.765,0)[0],.551)).lerp(V(bonnet(u*1.53-.765,0)),v),paint,(0,-1,1))
tube([bonnet(x,0) for x in [mix(-.76,.76,t) for t in seq(36)]],.0034,black)
for s,label in [(-1,'L'),(1,'R')]:
    part('Lamp'+label,(s*.565,-2.092,.6))
    # Almond-shaped housing; projector bowls, high beam, side repeater, lens.
    low=[(0,.532),(.25,.532),(.52,.538),(.78,.546),(.935,.568),(1,.613)]
    high=[(0,.535),(.10,.586),(.24,.609),(.56,.648),(.73,.668),(.89,.663),(.97,.645),(1,.62)]
    def lens(t,k,d=0.0):
        x=.283+.505*t
        h=mix(interp(low,t),interp(high,t),k)
        return (s*x,-2.211+.18*x*x+.158*(x/.79)**5-.009*sin(pi*k)+.029*k+d,h)
    lamp=[[lens(t,k) for t in seq(32)] for k in seq(7)]
    grid(lamp,black,(0,-1,0))
    outline(lamp,black,.0053)
    patch(seq(32),seq(6),lambda t,v:lens(t,.095+v*.802,-.004),steel,(0,-1,0))
    for t,r in [(.31,.034),(.57,.047),(.749,.035),(.884,.022)]:
        p=V(lens(t,.46,-.011))
        tangent=(V(lens(t+.009,.46))-V(lens(t-.009,.46))).normalized()
        d=V((s*tangent.y,-abs(tangent.x),.04)).normalized()
        ring(p,d,r,.006,chrome,24,6)
        rod(p-d*.005,p+d*.003,r*.92,alloy if t!=.884 else amber,24)
        ring(p+d*.006,d,r*.73,.004,chrome,20)
        rod(p+d*.005,p+d*.009,r*.653,mirror if t==.57 else steel,18)
        rod(p+d*.009,p+d*.013,r*.39,clear if t==.57 else (amber if t>.85 else beam),16)
        ring(p+d*.012,d,r*.46,.002,alloy,18)
    patch(seq(32),seq(6),lambda t,v:lens(t,v,-.042*sin(pi*v)**.5*sin(pi*t)**.35),clear,(0,-1,0))
    # Close bonnet shoulder above lens.
    select('Fender'+label)
    patch(seq(32),seq(6),lambda t,v:V(lens(t,1,.004)).lerp(V(bonnet(s*(.49+.51*t),.06+.075*t)),v),paint,(0,-1,1))
select("Hood")
tube([V(bonnet(x,t))+V((0,0,.004)) for x,t in [(.023,.088),(-.025,.072),(.018,.064),(-.026,.043)]],.0048,chrome,6)
tube([V(bonnet(x,t))+V((0,0,.007)) for x,t in [(.023,.088),(-.025,.072),(.018,.064),(-.026,.043)]],.0027,garnet,5)
# Rear fascia, two circular reflectors on each side, bumper and recessed plate pocket.
def rear(x,h,off=0):
    return (x,interp([(.15,2.117),(.27,2.19),(.405,2.2225),(.49,2.207),(.557,2.16),(.66,2.166),(.756,2.19),(.814,2.157)],h)-.142*x*x-.083*(abs(x)/.803)**6+off,h)
part('RearBumper',(0,2.05,.348))
rhs=[.165,.182,.219,.287,.349,.40,.445,.481,.51,.54,.553]
patch([mix(-.804,.804,u) for u in seq(64)],rhs,lambda x,h:rear(x,h),paint,(0,1,0))
tube([rear(mix(-.798,.798,u),.546,.001) for u in seq(44)],.0048,black)
for s in [-1,1]:
    patch(seq(8),rhs,lambda u,h:(s*mix(.804,side_x(1.97,h),u)+s*.011*sin(u*pi),mix(rear(.804,h)[1],1.97,u),h),paint,(s,0,0))
    oval((s*.657,2.126,.287),(.084,.016,.024),garnet,.55,16,6,rot=-s*.29,axis=2)
select("Trunk")
patch([mix(-.804,.804,u) for u in seq(44)],seq(12),lambda x,t:rear(x,mix(.545,.791-.048*(x/.8)**4,t)),paint,(0,1,0))
patch([mix(-1,1,u) for u in seq(34)],seq(6),lambda u,t:V(rear(.804*u,.788-.048*u**4)).lerp(V(deck(u,1)),t),paint,(0,1,1))
for s,label in [(-1,'L'),(1,'R')]:
    select('Trunk')
    patch(seq(16),seq(7),lambda u,t:V(deck(s*mix(.702,1,u),.97)).lerp(V(rear(s*mix(.54,.801,u),.767-.026*u)),t),paint,(0,1,1))
    select('Quarter'+label)
    patch(seq(8),seq(7),lambda u,v:(s*mix(.804,side_x(1.97,h:=mix(.55,.773,v)),u),mix(rear(.804,h)[1],1.97,u),h),paint,(s,0,0))
    # Rounded top cap of the quarter beyond the tail lamps.
    patch(seq(10),seq(8),lambda u,t:V((s*mix(.805,side_x(1.97,.773),u),mix(rear(.804,.773)[1],1.97,u),.773)).lerp(V(deck(s,mix(1,.8,u))),t)+V((s*.008*sin(t*pi),.002,.008*sin(t*pi))),paint,(s,1,1))
    part("Tail"+label,(s*.55,2.119,.655))
    def tail(t,k,off=0):
        x=.268+.53*t
        return rear(s*x,mix(.568+.016*t,.711+.046*sin(pi*t)-.004*t,k),.01+off)
    rows=[[tail(u,v) for u in seq(24)] for v in seq(5)]
    grid(rows,garnet,(0,1,0))
    outline(rows,black,.006)
    for t in [.297,.62]:
        p=V(tail(t,.584,.006))
        d=V((s*(.14+.24*t),1,-.1)).normalized()
        rod(p,p+d*.008,.060,red,28)
        ring(p+d*.008,d,.051,.004,garnet)
        ring(p+d*.009,d,.037,.003,red)
    patch(seq(24),seq(3),lambda u,v:tail(.05+.875*u,.066+.19*v,.013),alloy,(0,1,0))
    patch(seq(5),seq(3),lambda u,v:tail(.75+.175*u,.066+.19*v,.014),amber,(0,1,0))
    tube([tail(u,.867,.014) for u in seq(24)],.005,red)
    select('Trunk')
    tube([rear(s*.257,h,.004) for h in [.555,.625,.699,.775]],.003,black)
    # Stock-style arch wing, uprights and high-mounted stop lamp.
    oval((s*.624,1.982,.893),(.027,.095,.081),paint,.6,16,8,rot=.39)
patch([2*u-1 for u in seq(42)],seq(10),lambda x,t:(.753*x,1.931+.167*t-.075*x*x,.961-.024*x*x+.018*sin(t*pi)+.019*t),paint,(0,0,1))
patch([2*u-1 for u in seq(42)],seq(10),lambda x,t:(.753*x,1.931+.167*t-.075*x*x,.961-.024*x*x-.019*sin(t*pi)+.019*t),pearl,(0,0,-1))
tube([(.75*x,2.098-.075*x*x,.976-.024*x*x) for x in [2*u-1 for u in seq(24)]],.006,paint)
box((0,2.104,.974),(.382,.009,.014),red)
ring((0,2.184,.745),(0,1,0),.032,.004,chrome)
box((0,2.184,.745),(.074,.011,.018),alloy)
# Embossed rear model script and the red grade marker.
select("RearBumper")
for stroke in [[(1.5,1.02),(1.09,1.16),(.33,.94),(.15,.71),(1.23,.45),(1.18,.22),(.6,.04),(0,.09),(-.05,.21)],
    [(1.49,.52),(1.39,.12),(1.5,.07),(1.85,.28),(2.3,1.11),(2.15,1.14),(1.75,.38),(1.77,.1),(1.94,.07),(2.24,.49),(2.28,.08),(2.45,.13),(2.8,.54),(2.76,.29),(2.94,.36),(3.06,.52),(2.94,.09),(3.08,.09),(3.34,.39),(3.7,.51),(3.68,.37),(3.43,.11),(3.21,.09),(3.29,.35),(3.71,.50),(3.61,.09),(3.91,.18)]]:
    tube([rear(-.70+x*.053,.5+.034*h,.012) for x,h in stroke],.0026,chrome,6)
for x in [1.57,3.12]:
    oval(rear(-.70+x*.053,.523,.012),(.004,.003,.004),chrome,.72,10,4)
tube([rear(.648+.027*x,.493+.034*h,.012) for x,h in [(0,0),(.16,1),(.86,1),(1,.74),(.88,.5),(.17,.5),(.95,.01)]],.004,red)
# Compact Japanese format plates, embossed hand-drawn numerals.
digits={'1':[(.22,.8),(.53,1),(.53,0)],'5':[(1,1),(0,1),(0,.57),(.79,.57),(1,.45),(1,.12),(.81,0),(.14,0),(0,.09)],
'9':[(0,.1),(.18,0),(.8,0),(1,.23),(1,.84),(.79,1),(.22,1),(0,.84),(0,.56),(.2,.43),(.8,.43),(1,.56)],
'0':[(0,.18),(0,.82),(.21,1),(.79,1),(1,.82),(1,.18),(.79,0),(.21,0),(0,.18)]}
for z,s,parent in [(-2.203,-1,'FrontBumper'),(2.180,1,'Trunk')]:
    select(parent)
    h=.357 if s<0 else .632
    box((0,z-.022*s,h),(.271,.034,.114),black)
    box((0,z,h),(.343,.024,.176),black)
    box((0,z+.014*s,h),(.332,.007,.166),ivory)
    for x in [-.128,.128]:
        rod((x,z+.017*s,h+.058),(x,z+.021*s,h+.058),.007,steel)
    for i,key in enumerate('1599'):
        tube([(s*((i-2)*.069+.012+.041*a+(.008 if i>=2 else 0)),z+.019*s,h-.06+.085*c) for a,c in digits[key]],.005,black,6)
    box((0,z+.02*s,h-.024),(.018,.003,.007),black)
    for i,key in enumerate('500'):
        tube([(s*((i-1)*.026+.018*a),z+.02*s,h+.04+.029*c) for a,c in digits[key]],.0022,black,5)

# Mechanical modules. SR20 longitudinal inline four and exhaust route.
part('SR20DET',(0,-1.29,.437))
box((0,-1.285,.39),(.457,.647,.365),steel)
box((0,-1.294,.577),(.49,.682,.102),alloy)
oval((0,-1.295,.646),(.225,.351,.054),motor,.45,20,8)
box((0,-1.286,.698),(.109,.586,.015),steel)
for i in range(4):
    z=-1.49+.137*i
    rod((0,z,.674),(0,z,.711),.033,rubber)
    tube([(-.21,z,.554),(-.287,z,.55),(-.373,z,.451),(-.39,-1.344,.384)],.031,rotor,10)
    tube([(.21,z,.553),(.324,z,.561),(.345,z,.471)],.04,alloy,10)
rod((-.133,-1.473,.669),(-.133,-1.473,.698),.036,black)
for x in [-.18,.18]:
    for j in range(6):
        rod((x,-1.57+.10*j,.671),(x,-1.57+.10*j,.689),.009,chrome,6)
part('Turbo')
ring((-.401,-1.385,.413),(0,1,0),.087,.041,rotor,22,8)
tube([(-.417,-1.37,.412),(-.437,-1.579,.419),(-.564,-1.72,.394),(-.552,-1.899,.392)],.054,alloy,10)
part('Radiator')
box((0,-1.841,.403),(.798,.061,.411),steel)
for j in range(16):
    box((0,-1.875,.215+.024*j),(.767,.008,.007),rotor)
part('Transmission')
rod((0,-.984,.341),(0,-.276,.273),.131,steel,16)
rod((0,-.276,.273),(0,1.2625,.287),.046,rotor,10)
part('Differential')
oval((0,1.2625,.294),(.214,.195,.139),steel,.63,14,8)
rod((-.662,1.2625,.312),(.662,1.2625,.312),.028,steel)
# Small crossmembers, steering rack and the four suspension towers.
part('Subframes')
for axle in [-1.2625,1.2625]:
    box((0,axle,.267),(1.074,.186,.088),steel)
    for s in [-1,1]:
        box((s*.456,axle,.42),(.072,.127,.34),steel,rot=-.18*s,axis=1)
        rod((s*.451,axle,.49),(s*.509,axle,.669),.049,steel)
        rod((s*.511,axle,.673),(s*.51,axle,.687),.081,alloy)
        rod((s*.39,axle-.173,.26),(s*.599,axle,.263),.018,steel)
        rod((s*.39,axle+.186,.28),(s*.599,axle,.263),.019,steel)
rod((-.611,-1.165,.31),(.611,-1.165,.31),.019,rubber)
part('Exhaust',(-.404,-1.37,.38))
tube([(-.417,-1.37,.38),(-.37,-1.064,.269),(-.234,-.84,.185),(-.19,.51,.185),(-.342,1.061,.21),(-.49,1.54,.247)],.034,rotor,10)
oval((-.493,1.765,.23),(.14,.274,.092),steel,.62,18,8)
rod((-.514,1.928,.207),(-.514,2.217,.182),.056,chrome,24)
rod((-.514,2.205,.182),(-.514,2.2175,.182),.048,vent,24)

# Interior, four seats, RHD controls and instruments.
part('Dashboard')
oval((0,-.605,.702),(.714,.247,.121),dash,.56,28,10)
box((0,-.395,.637),(.315,.179,.23),dash)
box((0,-.287,.635),(.257,.04,.181),black)
for i in range(3):
    x=(i-1)*.073
    rod((x,-.277,.60),(x,-.249,.60),.027,steel,12)
    box((x,-.246,.611),(.003,.003,.012),ivory)
    rod((x*1.22,-.401,.759),(x*1.22,-.364,.759),.04,black,18)
    ring((x*1.22,-.364,.759),(0,1,0),.038,.003,rotor,18)
box((0,-.263,.674),(.205,.016,.039),gauge)
box((0,-.25,.674),(.087,.006,.022),steel)
oval((.358,-.494,.815),(.258,.151,.105),dash,.69,24,10)
for x,r in [(.36,.079),(.22,.046),(.498,.046)]:
    rod((x,-.362,.796),(x,-.324,.796),r,gauge,32)
    ring((x,-.32,.796),(0,1,0),r,.004,alloy,26)
    for a in range(18):
        t=mix(-.73*pi,.73*pi,a/17)
        rod((x+sin(t)*r*.73,-.318,.796+cos(t)*r*.73),(x+sin(t)*r*.91,-.318,.796+cos(t)*r*.91),.0016,beam if a<15 else orange,4)
    part('Tacho' if x==.36 else ('Speedometer' if x==.22 else 'Fuel'),(x,-.316,.796))
    rod((x,-.316,.796),(x-r*.78,-.316,.786),.0022,orange,6)
    select('Dashboard')
rod((.36,-.402,.73),(.36,-.126,.684),.041,black)
box((0,.204,.452),(.247,.975,.176),dash)
oval((0,.414,.555),(.096,.18,.04),fabric,.44,14,6)
part('GearLever',(0,.008,.509))
rod((0,.008,.509),(0,.027,.66),.014,alloy)
oval((0,.026,.668),(.032,.031,.035),black,.7,16,8)
part('Handbrake',(.103,.408,.513))
rod((.103,.408,.513),(.103,.192,.586),.018,black)
part('SteeringWheel',(.36,-.102,.716))
ring((.36,-.102,.716),(0,1,0),.165,.016,black,40,9)
for t in [0,pi,1.5*pi]:
    rod((.36,-.097,.716),(.36+.162*cos(t),-.102,.716+.162*sin(t)),.023,dash,8)
oval((.36,-.084,.713),(.081,.039,.061),dash,.56,18,8)
ring((.36,-.045,.716),(0,1,0),.021,.003,chrome,18)
for idx,(x,name) in enumerate([(.257,'Clutch'),(.398,'Brake'),(.533,'Throttle')]):
    part(name+'Pedal',(x,-.59,.526))
    rod((x,-.59,.526),(x,-.471,.349),.007,steel)
    box((x,-.462,.345),(.065,.022,.094),rubber,-.3)
for s,label in [(-1,'L'),(1,'R')]:
    part('FrontSeat'+label,(s*.361,.20,.409))
    x=s*.361
    oval((x,.169,.47),(.245,.252,.084),fabric,.51,20,8)
    oval((x,.395,.705),(.236,.101,.259),fabric,.57,20,10,rot=-.185)
    oval((x,.312,.709),(.147,.057,.229),seat,.57,20,8,rot=-.185)
    for k in [-1,1]:
        oval((x+.166*k,.302,.696),(.058,.083,.22),fabric,.66,14,8,rot=-.18)
        rod((x+.062*k,.43,.92),(x+.062*k,.45,1.024),.009,chrome)
    oval((x,.44,1.006),(.14,.081,.084),fabric,.6,20,8)
    part('RearSeat'+label)
    oval((x,.824,.59),(.275,.189,.071),fabric,.53,14,6)
    oval((x,.981,.756),(.278,.113,.144),fabric,.66,14,6,rot=-.38)
part('RearviewMirror')
rod((0,-.213,1.196),(0,-.182,1.084),.013,dash)
oval((0,-.181,1.111),(.131,.022,.041),black,.46,16,6)
box((0,-.16,1.111),(.239,.005,.062),mirror)

# One right wheel assembly is instantiated four times by the Godot rig.
# Tyre sidewalls are spun profiles. The rotor turns inside a stationary caliper.
part('Wheel')
def revolve(profile,m,n=48):
    grid([[(x,r*cos(tau*i/n),r*sin(tau*i/n)) for i in range(n)] for x,r in profile],m,loop=True)
part('Tyre',parent='Wheel')
revolve([(-.082,.201),(-.096,.219),(-.1025,.253),(-.102,.275),(-.096,.298),(-.088,.309),(-.078,.314),(.078,.314),(.088,.309),(.096,.298),(.102,.275),(.1025,.253),(.096,.219),(.082,.201)],rubber,56)
for x1,x2 in [(-.079,-.052),(-.046,-.019),(-.014,.014),(.019,.046),(.052,.079)]:
    revolve([(x1,.313),(x1+.002,.31595),(x2-.002,.31595),(x2,.313)],tread,56)
for r in [.219,.225,.272,.286,.297]:
    ring((.099 if r<.29 else .096,0,0),(1,0,0),r,.0018,tread,48,4)
for j in range(48):
    a=j*tau/48
    for s in [-1,1]:
        tube([(s*.06,.3159*cos(a),.3159*sin(a)),(s*.08,.314*cos(a+.016),.314*sin(a+.016)),(s*.093,.302*cos(a+.034),.302*sin(a+.034))],.0016,liner,4)
part('Rim',parent='Wheel')
revolve([(-.087,.201),(-.087,.211),(.087,.211),(.093,.207),(.094,.193),(.083,.185),(-.081,.185),(-.087,.201)],alloy,52)
for x,r in [(.094,.202),(.091,.19),(-.086,.202)]:
    ring((x,0,0),(1,0,0),r,.003,chrome,52)
# Sculpted spokes, polished front face and return edges.
for j in range(6):
    a=tau*j/6
    def polar(x,r,w): return (x,r*cos(a)-w*sin(a),r*sin(a)+w*cos(a))
    rows=[]
    for r,x,w in [(.027,.083,.029),(.052,.084,.037),(.077,.094,.028),(.107,.099,.023),(.152,.098,.020),(.177,.096,.024),(.192,.091,.036),(.199,.09,.038)]:
        rows.append([polar(x+d,r,w*k) for k,d in [(-1,-.024),(-1,-.008),(-.81,-.003),(-.56,0),(0,.002),(.56,0),(.81,-.003),(1,-.008),(1,-.024),(0,-.028)]])
    grid(rows,alloy,(1,0,0),True)
rod((.032,0,0),(.088,0,0),.061,alloy,32)
rod((.088,0,0),(.094,0,0),.032,chrome,24)
rod((.094,0,0),(.096,0,0),.027,alloy,24)
box((.097,0,0),(.003,.041,.009),steel)
for j in range(5):
    y,h=.045*cos(tau*j/5),.045*sin(tau*j/5)
    rod((.087,y,h),(.094,y,h),.011,steel,12)
    rod((.094,y,h),(.101,y,h),.007,chrome,6)
part('Disc',parent='Wheel')
rod((.008,0,0),(.034,0,0),.141,rotor,48)
rod((.035,0,0),(.046,0,0),.083,steel,28)
ring((.035,0,0),(1,0,0),.133,.002,chrome,40)
ring((.021,0,0),(1,0,0),.141,.004,liner,40)
part('Caliper',parent='Wheel')
oval((.023,.109,.025),(.046,.043,.086),steel,.54,16,8,rot=.227)
box((.068,.106,.029),(.002,.013,.056),alloy,rot=.227)
part('Spring')
tube([(.056*cos(t*tau*7),.056*sin(t*tau*7),t) for t in seq(105)],.007,steel,7)
part('Damper')
rod((0,0,0),(0,0,.206),.026,black,14)
rod((0,0,.08),(0,0,.091),.066,steel,16)
part('Piston')
rod((0,0,0),(0,0,-.232),.012,chrome,12)
rod((0,0,-.01),(0,0,0),.067,steel,16)
finish()
bpy.ops.export_scene.gltf(filepath=str(out/'silvia.glb'),export_format='GLB',export_yup=True,export_cameras=False,export_lights=False,export_extras=False)

# Assemble the independent deliverables at static ride height. The game uses
# one template for the four hubs, the standalone files contain all four.
def clone_tree(obj,parent,tag):
    copy=obj.copy()
    copy.parent=parent
    copy.name=obj.name+tag
    bpy.context.scene.collection.objects.link(copy)
    for child in obj.children:
        clone_tree(child,copy,tag)
    return copy

for i in [1,2,3,0]:
    sign=1 if i%2 else -1
    tag=['FL','FR','RL','RR'][i]
    z=-1.2625 if i<2 else 1.2625
    p=V((sign*(.735 if i<2 else .730),z,.31595))
    lo=p-V((sign*.156,0,.047))
    hi=V((p.x-sign*.231,z,.683))
    up=b(hi-lo)
    for name in ['Wheel','Damper','Spring','Piston']:
        obj=parts[name][0]
        if i: obj=clone_tree(obj,None,tag)
        else: obj.name=name+tag
        if name=='Wheel':
            obj.location=b(p)
            obj.rotation_euler.z=pi if sign<0 else 0
        else:
            obj.rotation_mode='QUATERNION'
            obj.rotation_quaternion=V((0,0,1)).rotation_difference(up.normalized())
            obj.location=b(hi if name=='Piston' else lo)
            if name=='Spring':
                obj.location+=up.normalized()*.086
                obj.scale.z=up.length-.092
bpy.ops.export_scene.gltf(filepath=str(builds/'Silvia_S15.glb'),export_format='GLB',export_yup=True,export_cameras=False,export_lights=False)

# A removable studio collection for inspecting the fully assembled model.
scene=bpy.context.scene
studio=bpy.data.collections.new('Studio')
scene.collection.children.link(studio)
def look(obj,target):
    obj.rotation_euler=(V(target)-obj.location).to_track_quat('-Z','Y').to_euler()
def light(pos,power,x,y):
    light=bpy.data.lights.new('Softbox','AREA')
    light.energy=power
    light.shape='RECTANGLE'
    light.size=x
    light.size_y=y
    obj=bpy.data.objects.new('Softbox',light)
    obj.location=pos
    look(obj,(0,0,.52))
    studio.objects.link(obj)
light((-2.9,1.1,4.7),218,2.4,5.0)
light((2,-2.7,3.6),280,4.2,1.1)
light((1.7,4.6,2.1),157,2.4,.87)
light((-4.8,-.37,1.6),94,.48,5.2)
world=bpy.data.worlds.new('Soft background')
world.use_nodes=True
world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.64,.68,.73,1.)
world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.45
scene.world=world
cam=bpy.data.objects.new('Camera',bpy.data.cameras.new('Studio front'))
studio.objects.link(cam)
cam.location=(-4.15,7.13,1.62)
look(cam,(0,.35,.625))
cam.data.lens=65
scene.camera=cam
scene.render.engine='CYCLES'
scene.cycles.samples=256
scene.cycles.adaptive_threshold=.025
scene.cycles.adaptive_min_samples=40
scene.cycles.use_denoising=False
scene.render.resolution_x=1440
scene.render.resolution_y=810
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.filepath='//Silvia_S15.png'
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,0))
floor=bpy.context.object
floor.name='Cyclorama'
for col in list(floor.users_collection): col.objects.unlink(floor)
studio.objects.link(floor)
floor.data.materials.append(mat('Stage',(.34,.38,.407),.02,.51))
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.overlay.show_overlays=False
        area.spaces.active.shading.color_type='MATERIAL'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(builds/'Silvia_S15.blend'),compress=True)
