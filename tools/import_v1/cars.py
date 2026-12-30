"""Fit the supplied exterior and rolling assemblies to the existing S15 rig.

All coordinates below were measured from the original meshes in AssenstV1.
These are visual transforms. Vehicle dynamics live entirely in Godot.
"""
import sys
import numpy as np
from pathlib import Path

from gltf import ROOT, Bake, Source

# Source centreline, front and rear axle, hub height, wheel radius, body width,
# height of roof, lower/upper limit of longitudinal mesh, visual reference height.
FIT = {
    'interceptor': ('POLYCIA*', 0., -1.291, 1.227, .297, .303, 1.71, 1.361, -2.207, 2.207, 1.36),
    'e30': ('free_bmw*', 0., -1.35, 1.241, .311, .3115, 1.744, 1.351, -2.122, 2.24, 1.34),
    'stingray': ('corvette*', 0., -5.654, 0., .738, .735, 3.913, 2.62, -7.519, 1.812, 1.21),
    's15_v1': ('silvia_s15*', -.656, -16.149, 23.355, 4.742, 4.87, 26.64, 19.64, -30.892, 39.026, 1.285),
}
RADIUS = .31595
HALF_BASE = 2.525/2
HALF_LENGTH = 4.445/2
# Baked material assignments are explicit because some older GLBs export the
# exact same grey albedo for tyres, glass, headlights and painted panels.
PEARL = (.86, .89, .93, 1.)
S15_COLORS = [
    (.79,.79,.79,1), PEARL, (.24,.24,.24,1), (.023,.024,.035,1), (.41,.45,.51,1),
    (.53,.52,.51,1), (.11,.13,.17,1), (.021,.04,.06,.47), (.68,.71,.76,1), (.017,.018,.022,1),
    (.36,.008,.008,1), (.56,.013,.019,1), (.23,.03,.04,1), (.86,.91,1,.32), (.82,.41,.07,1),
    (.85,.23,.033,1), (.02,.02,.02,1), (.47,.53,.60,1), (.01,.015,.026,1)]
GLASS = dict(reto=set(), e30={3}, stingray={4}, interceptor={3}, s15_v1={7})


def materials(name, pack):
    def make(i):
        mat = pack.src.doc['materials'][i]
        pbr = mat.get('pbrMetallicRoughness', {})
        rgba = pbr.get('baseColorFactor', [1., 1., 1., 1.])
        tex = pbr.get('baseColorTexture', {}).get('index')
        role, rough, metal = mat['name'], .53, .06
        if name == 's15_v1':
            rgba, tex = S15_COLORS[i], None
            if i == 1: role, rough, metal = 'body', .26, .23
            if i == 5: role, rough, metal = 'Alloy', .32, .74
            if i == 11: role = 'Red'
            if i == 4: role = 'Bulb'
        if name in ['stingray', 'e30'] and i == 0:
            role, rough, metal = 'body', .225, .34
            rgba = [.43,.008,.02,1.] if name == 'stingray' else [.028,.126,.44,1.]
        if name == 'interceptor' and i == 0: rough, metal = .32, .18
        if name == 'stingray':
            if i in [1, 6, 17]: metal, rough = .8, .24
            if i == 14: role, rgba, metal = 'Alloy', [.17,.17,.18,1.], .72
            if i == 7: role = 'Red'
            if i == 8: role = 'Bulb'
            if i in [3, 5, 15]: rgba = [.013,.014,.019,1.]
        if name == 'e30':
            if i == 7: role = 'Bulb'
            if i == 10: role, metal, rough = 'Alloy', .68, .35
        if i in GLASS[name] or 'windscreen' in role.lower():
            role, rgba, tex, rough, metal = 'Glazing', [.026,.066,.10,.49], None, .16, .24
        if 'tire' in role.lower() or 'tyre' in role.lower(): rough = .81
        return pack.material(role, rgba, rough, metal, tex, 1024 if i == 0 else 512,
                             mat.get('alphaMode')=='BLEND' and rgba[3] >= .99)
    return [make(i) for i in range(len(pack.src.doc['materials']))]


def wheel(name, i, mat):
    # Only one right assembly is needed. Godot mirrors it with a 180° yaw.
    if name == 's15_v1' and mat in (5,9): return 'Rim' if mat == 5 else 'Tyre'
    if name == 'interceptor' and i >= 30: return 'Rim' if i == 33 else 'skip'
    if name == 'e30' and i >= 10: return {25:'Rim',26:'Tyre'}.get(i,'skip')
    if name == 'stingray' and i >= 96: return {108:'Rim',109:'Rim',110:'Rim',111:'Tyre'}.get(i,'skip')
    return ''


def panel(name, i, mat, pos):
    """Label triangles in the original connected panel, in body space."""
    x,y,z = pos.T
    side = np.where(x < 0, 'L', 'R')
    ax = abs(x)
    if name == 'interceptor':
        role = {3:'FrontBumper',4:'RearBumper',5:'Hood',7:'Trunk',9:'FrontBumper',10:'Trunk',
                12:'Backlight',13:'Hood',14:'Windshield',15:'Trunk',16:'Lightbar',17:'FrontBumper',
                21:'Backlight',25:'Trunk',26:'RearBumper',27:'FrontBumper',28:'Hood'}.get(i)
        for ids, prefix in [([1,18],'Lamp'),([6,22,24],'Tail'),([19,20],'Glass')]:
            if i in ids: return np.char.add(prefix, side)
        if role: return np.full(len(x),role)
        if i in (2,8,11,29): return np.full(len(x),'Cabin')
    if name == 'stingray':
        if i == 49:return np.full(len(x),'Hood')
        if i == 91:return np.full(len(x),'Windshield')
        if i == 42:return np.full(len(x),'Backlight')
        if i == 51:return np.char.add('Mirror',side)
    if mat in GLASS[name]:
        return np.where(ax>.637, np.char.add('Glass',side),
                        np.where(z<0.,'Windshield','Backlight'))
    names = np.full(len(x),'Roof',dtype='U16')
    names[(y<.51) & (abs(z)<1.12)]='Cabin'
    names[(z < -.7) & (ax < .62) & (y > .51)]='Hood'
    names[(z > 1.04) & (ax < .68) & (y > .64)]='Trunk'
    names[(z < -1.61) & (y < .58)]='FrontBumper'
    names[(z > 1.72) & (y < .67)]='RearBumper'
    for s, positive in [('L',x<0),('R',x>=0)]:
        flank = positive & (ax > .606)
        names[flank & (z<-.69) & (z>-1.84)]='Fender'+s
        names[flank & (z>.77) & (z<1.88)]='Quarter'+s
        names[flank & (z>=-.69) & (z<=.77) & (y>.21) & (y<1.08)]='Door'+s
        names[flank & (abs(z)<.90) & (y<=.21)]='Rocker'+s
        names[positive & (ax>.853) & (y>.69) & (z>-.9) & (z<0)]='Mirror'+s
        names[positive & (z< -1.76) & (ax>.27) & (y>.48) & (y<.71)]='Lamp'+s
        names[positive & (z>1.9) & (ax>.26) & (y>.53) & (y<.89)]='Tail'+s
    return names


def convert(src, dest, name):
    pattern, centre, front, rear, cy, radius, width, height, nose, tail, roof = FIT[name]
    source = Source(next(src.glob(pattern+'.glb')))
    pack = Bake(source)
    mats = materials(name, pack)
    parts = list(source.parts())
    for i, p in enumerate(parts):
        if name == 'interceptor':
            p.apply([[0,0,1],[0,1,0],[-1,0,0]])
        else:
            p.apply(np.diag([-1.,1.,-1.]))
        p.pos[:,0] -= centre
        role = wheel(name,i,p.mat)
        if name == 'stingray' and i==67: continue
        if name == 'e30' and p.mat==14: continue
        if role == 'skip': continue
        if role:
            if name == 's15_v1':
                v = p.pos[p.faces].mean(1)
                p = p.subset(p.faces[(v[:,0]>0)&(v[:,2]<0)])
            cx = dict(interceptor=.719, e30=.709, s15_v1=11.676, stingray=1.618)[name]
            p.pos[:] -= [cx, cy, front if name == 's15_v1' else rear]
            scale = RADIUS/radius
            p.apply(np.diag([scale*(.85 if name in ('e30','stingray') else .95),scale,scale]))
            pack.place(role, p.reduce(2300), mats[p.mat])
            continue
        # Four monotone anchors along Z guarantee axle placement even if
        # front and rear overhangs differ. Neither hub nor collider is moved.
        p.pos[:,2] = np.interp(p.pos[:,2],[nose,front,rear,tail],[-HALF_LENGTH,-HALF_BASE,HALF_BASE,HALF_LENGTH])
        p.pos[:,0] *= 1.695/width
        p.pos[:,1] = RADIUS + (p.pos[:,1]-cy)*(roof-RADIUS)/(height-cy)
        if name == 's15_v1' and p.mat==2:
            p=p.subset(p.faces[p.pos[p.faces][:,:,1].mean(1)<1.05])
        if not len(p.faces):continue
        p = p.reduce(round(len(p.faces)*dict(stingray=.16, e30=.49, s15_v1=.76, interceptor=1.)[name]))
        ids = panel(name,i,p.mat,p.pos[p.faces].mean(1))
        for key in np.unique(ids):
            pack.place(str(key), p.subset(p.faces[ids==key]),mats[p.mat])
    assert 'Rim' in pack.batches
    pack.save(dest/(name+'.glb'))


if __name__ == '__main__':
    out = ROOT/'vehicles/assets/imported'
    for model in ['interceptor','e30','stingray','s15_v1']:
        convert(Path(sys.argv[1]), out, model)
