"""Shared rest pose for the two HUMAN figures and the supplied garments.

Source measurements are in tools/import_v1/people.py. Runtime meshes share
the same glTF skin by joint name, so a change of clothing never restarts a gait.
"""
import numpy as np
from gltf import Part


def bones():
    result = [('Hips', None, (0., .94, 0.)), ('Torso', 'Hips', (0., 1.08, 0.)),
              ('Head', 'Torso', (0., 1.51, 0.))]
    for n, s in [('0', -1.), ('1', 1.)]:
        result.extend([
            ('Arm'+n, 'Torso', (.206*s, 1.422, 0.)),
            ('Sleeve'+n, 'Arm'+n, (.488*s, 1.422, 0.)),
            ('Hand'+n, 'Sleeve'+n, (.728*s, 1.422, 0.)),
            ('Leg'+n, 'Hips', (.105*s, .94, 0.)),
            ('Shin'+n, 'Leg'+n, (.105*s, .49, -.01)),
            ('Foot'+n, 'Shin'+n, (.105*s, .088, .01))])
    return result


BONES = bones()
JOINTS = {item[0]: i for i, item in enumerate(BONES)}


def bind(out):
    joint_ids, origins = [], {None: np.zeros(3)}
    inverse = np.tile(np.eye(4), (len(BONES), 1, 1))
    for i, (name, parent, origin) in enumerate(BONES):
        origins[name] = here = np.array(origin)
        inverse[i, 3, :3] = -here
        idx = out.add('nodes', dict(name=name, translation=(here-origins[parent]).tolist()))
        if parent:
            parent_node = out.index['nodes'][joint_ids[JOINTS[parent]]]
            parent_node.setdefault('children', []).append(idx)
        else:
            out.index['scenes'][0]['nodes'].append(idx)
        joint_ids.append(idx)
    out.index['skins'] = [dict(name='Street', skeleton=joint_ids[0], joints=joint_ids,
                               inverseBindMatrices=out.array(inverse.reshape(-1, 16)))]


def blend(a, b, x):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def weights(p, region='full'):
    """Skin each vertex once, with smooth boundaries at shoulder and pelvis."""
    x, y, z = p.pos.T
    ax = abs(x)
    w = np.zeros((len(x), len(BONES)))
    if region in JOINTS:
        w[:, JOINTS[region]] = 1.
    else:
        arms = blend(.146, .257, ax)*blend(1.255, 1.404, y)
        # Garments use the same rest position and soft hinges at the elbows,
        # knees and ankles. Sleeves with hidden shoulder seams can bind rigidly.
        if region == 'arms':
            arms[:] = 1.
        if region in ('body', 'legs'):
            arms[:] = 0.
        legs = 1.-blend(.804, 1.01, y)
        if region == 'legs':
            legs = 1.-blend(.845, 1.025, y)
        if region == 'body':
            legs[:] = 0.
        body = 1.-arms-legs
        elbow = blend(.425, .55, ax)
        wrist = blend(.697, .758, ax)
        knee = 1.-blend(.41, .575, y)
        ankle = 1.-blend(.061, .145, y)
        spine = blend(.963, 1.255, y)
        w[:, JOINTS['Torso']] = spine*body
        w[:, JOINTS['Hips']] = (1.-spine)*body
        for k, mask in [('0', x < 0), ('1', x >= 0)]:
            for bone, weight in [('Arm', arms*(1.-elbow)), ('Sleeve', arms*(elbow-wrist)),
                                 ('Hand', arms*wrist), ('Leg', legs*(1.-knee)),
                                 ('Shin', legs*(knee-ankle)), ('Foot', legs*ankle)]:
                w[mask, JOINTS[bone+k]] = weight[mask]
    assert np.isfinite(p.pos).all() and (w >= -1.e-7).all()
    idx = np.argsort(-w, axis=1)[:, :4]
    amt = np.take_along_axis(w, idx, axis=1)
    assert np.allclose(amt.sum(1), 1.)
    p.attrs['JOINTS_0'] = idx
    p.attrs['WEIGHTS_0'] = amt
    return p


def loft(rings, n=16, side=0):
    """Horizontal rings in metres. Same topology rotated for cuffs/sleeves."""
    points, faces = [], []
    t = np.arange(n)*2*np.pi/n
    for j, ring in enumerate(rings):
        h, rx, rz, z, x = tuple(ring)+(0.,)*(5-len(ring))
        points.extend(zip(x+rx*np.sin(t), np.full(n, h), z+rz*np.cos(t)))
        if not j:
            continue
        for i in range(n):
            a = (j-1)*n+i
            b = (j-1)*n+(i+1) % n
            faces.extend([(a, b, b+n), (a, b+n, a+n)])
    top = n*(len(rings)-1)
    for i in range(1, n-1):
        faces.extend([(0, i+1, i), (top, top+i, top+i+1)])
    p = Part('Tailoring', 0, np.array(faces), dict(POSITION=np.array(points))).normals()
    if side:
        p.apply([[0, side, 0], [-side, 0, 0], [0, 0, 1]], (0, 1.422, 0))
    return p


def oval(at, extent, n=12, rows=6, tilt=0.):
    x, y, z = at
    rx, ry, rz = extent
    p = loft([(ry*np.sin(a), rx*np.cos(a), rz*np.cos(a))
              for a in np.linspace(-1.54, 1.54, rows+1)], n)
    c, s = np.cos(tilt), np.sin(tilt)
    return p.apply([[c, -s, 0], [s, c, 0], [0, 0, 1]], (x, y, z))


def rgb(code):
    s = np.array(list(bytes.fromhex(code)))/255.
    return np.append(np.where(s < .04045, s/12.92, ((s+.055)/1.055)**2.4), 1.)
