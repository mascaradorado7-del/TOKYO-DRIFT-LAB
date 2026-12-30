"""Bake the two clothed HUMAN avatars, complete outfits and face accessories.

Run with the external directory vetted by intake.py. Only the approved files
are opened. Body pieces hidden by a garment are stripped before GLB export.
"""
from pathlib import Path
import argparse
import numpy as np
import meshoptimizer

from gltf import ROOT, Source, Bake
from wardrobe import bind, weights, blend, loft, oval, rgb

DEST = ROOT/'characters/assets'


def human(src, slim):
    source = Source(src/('basic_human_female.glb' if slim else 'basic_human_male.glb'))
    out = Bake(source)
    bind(out)
    colors = dict(Skin='d9a989', Hair='271f2a', Brow='312630', Eyes='211a22', Catch='fff7ec',
                  Mouth='883937', Hands='d9a989', Jacket='cedada', Trouser='34384b',
                  Shoes='e7ebee', Soles='e6e6ed', Accent='26cad7', Trim='171a27')
    slots = {k: out.material(k, rgb(c), .74 if k != 'Eyes' else .26) for k, c in colors.items()}

    def add(node, p, mat, region='full'):
        out.place(node, weights(p, region), slots[mat])

    p = next(source.parts())
    # Both files have Blender transforms in the inverse bind that stretch
    # the three axes unequally. Normalize by the hand span and crown first.
    x, y, z = p.pos.T.copy()
    x = (x-x.min()-np.ptp(x)/2)*471.88/np.ptp(x)
    y = 92.1+(y-y.min())*301.05/np.ptp(y)
    ax, s = abs(x), np.sign(-x)
    heads = (y > 350.) & (ax < 27.)
    hands = ax > 158.
    legs = (y > 106.) & (y <= 250.)
    p.pos[heads] = np.column_stack((-x*(.00431 if slim else .00494),
                                    1.51+(y-352.)*.00613,
                                    -z*(.00239 if slim else .00251)))[heads]
    p.pos[hands] = np.column_stack((s*(.728+(ax-170.)*.00265),
                                    1.422+(y-330.)*.0046,
                                    -(z+(29. if slim else 42.))*(.00224 if slim else .00194)))[hands]
    # Preserve the HUMAN leg topology underneath the tailoring. Bring the
    # feet into a neutral stance, then shape an opaque cargo trouser leg.
    centre = np.interp(y, [92, 110, 155, 180, 225, 245, 272], [60, 60, 45, 39, 27, 21, 21])
    h = np.interp(y, [92, 110, 179, 247, 258], [.01, .095, .49, .89, .94])
    z0 = np.interp(y, [110, 159, 179, 230, 247], [-29., -20., -6., -7., -6.])*(.84 if slim else 1.)
    dx, dz = (ax-centre)*.00455, -(z-z0)*.00231
    a = np.arctan2(dz, dx)
    widths = np.interp(h, [.05, .15, .2, .34, .48, .51, .63, .81, .93],
                       [.058, .065, .079, .081, .073, .078, .091, .101, .101])
    rim = .84*widths+.16*np.hypot(dx, dz)
    p.pos[legs] = np.column_stack((s*(.105+rim*np.cos(a)), h,
                                   1.1*rim*np.sin(a)+np.interp(h, [.1, .3, .49, .90],
                                                                [.01, .018, -.01, 0.])))[legs]

    def region(mask):
        return p.subset(p.faces[mask[p.faces].all(1)]).normals()

    add('Portrait', region(heads), 'Skin', 'Head')
    add('Portrait', loft([(1.404, .063, .063), (1.507, .052, .053),
                          (1.567, .049, .058, -.006)]), 'Skin', 'Head')
    add('Hands', region(hands).reduce(2140, .007), 'Hands', 'arms')
    add('Basics', region(legs).reduce(1840, .016), 'Trouser', 'legs')
    add('Basics', loft([(.828, .165, .095), (.88, .193, .115), (.994, .163, .121)]),
        'Trouser', 'body')

    # Stylised facial features follow the original curved head, including
    # gaze, highlights, fringe and longer hair at the nape of the second base.
    def face(part, color):
        add('Coiffure' if color == 'Hair' else 'Portrait', part, color, 'Head')
    face(loft([(1.656, .094, .115), (1.689, .103, .12), (1.74, .084, .093),
               (1.771, .052, .065), (1.777, .021, .029)], 20), 'Hair')
    face(loft([(1.39 if slim else 1.556, .085, .047, .075),
               (1.61, .103, .077, .05), (1.692, .101, .084, .032),
               (1.745, .076, .083, .023)], 20), 'Hair')
    for side in (-1., 1.):
        face(oval((side*.09, 1.603, .001), (.015, .028, .018), 8), 'Skin')
        face(oval((side*.088, 1.644, -.018), (.013, .059, .052), 9), 'Hair')
        face(oval((side*.035, 1.627, -.105), (.015, .0065, .009), 10, 5, side*.09), 'Eyes')
        face(oval((side*.036-.003, 1.629, -.113), (.0026, .0026, .0028), 6, 4), 'Catch')
        face(oval((side*.035, 1.647, -.105), (.023, .0042, .009), 8, 4, side*.13), 'Brow')
    face(oval((0, 1.604, -.113), (.009, .021, .012), 8, 5), 'Skin')
    face(oval((0, 1.577, -.115), (.021, .0026, .004), 10, 4), 'Mouth')
    for i in range(-3, 4):
        u = i/3.
        face(oval((u*.067, 1.697-.014*abs(u), -.093+.035*u*u),
                  (.023, .052-.008*abs(u), .026), 8, 5, -.49 if slim else .37), 'Hair')

    def basic(part, mat, target='body'):
        add('Basics', part, mat, target)
    # An original, fully closed street jacket. Its shoulder caps overlap the
    # sleeves at the arm joints. The same bounded mesh works for both builds.
    basic(loft([(.901, .189, .135), (.957, .206, .144), (1.06, .181, .122),
                (1.132, .175 if slim else .186, .126), (1.273, .204, .147, -.006),
                (1.366, .212, .127), (1.434, .223, .117), (1.479, .147, .082),
                (1.488, .079, .073)], 20), 'Jacket')
    basic(loft([(.889, .188, .136), (.928, .201, .144)]), 'Trim')
    basic(loft([(1.318, .113, .065, .1), (1.438, .171, .084, .074),
                (1.514, .127, .078, .048)], 16), 'Jacket')
    basic(loft([(1.433, .085, .085), (1.503, .093, .084)]), 'Trim')
    basic(loft([(.915, .008, .011, -.14), (.959, .008, .011, -.144),
                (1.12, .007, .01, -.124), (1.276, .008, .01, -.153),
                (1.37, .007, .01, -.126), (1.442, .007, .01, -.117),
                (1.493, .007, .01, -.083)], 8), 'Trim')
    for i in range(3):
        basic(loft([(1.152, .014, .012, .13, (i-1)*.04),
                    (1.236+i*.023, .014, .012, .14, (i-1)*.04)], 6), 'Accent')
    for k, side in enumerate([-1., 1.]):
        idx = str(k)
        basic(oval((side*.102, 1.029, -.104), (.065, .014, .014), 10, 4, side*.59), 'Trim')
        basic(oval((side*.205, 1.419, .003), (.088, .075, .093)), 'Jacket', 'Arm'+idx)
        basic(loft([(.162, .064, .068), (.222, .08, .091), (.338, .079, .077),
                    (.434, .067, .071), (.49, .07, .072), (.567, .067, .068),
                    (.679, .056, .061), (.722, .047, .056)], 12, side), 'Jacket', 'arms')
        basic(loft([(.317, .084, .082), (.348, .081, .08)], 12, side), 'Trim', 'Arm'+idx)
        basic(loft([(.354, .082, .08), (.364, .08, .08)], 12, side), 'Accent', 'Arm'+idx)
        basic(loft([(.688, .056, .061), (.738, .047, .054)], 12, side), 'Trim', 'Sleeve'+idx)
        basic(loft([(.579, .023, .062, .0, .191*side),
                    (.707, .027, .076, .0, .191*side)], 8), 'Trouser', 'Leg'+idx)
        basic(loft([(.686, .029, .08, 0., .191*side),
                    (.709, .031, .084, 0., .191*side)], 8), 'Trim', 'Leg'+idx)
        for mat, rings in [('Trim', [(.078, .071, .074, .01), (.162, .069, .078, .012)]),
                           ('Shoes', [(.02, .071, .149, -.048), (.06, .072, .141, -.046),
                                      (.097, .064, .102, -.009), (.129, .061, .071, .009)]),
                           ('Soles', [(.001, .072, .15, -.047), (.031, .074, .151, -.047)])]:
            basic(loft([(*r, side*.105) for r in rings]), mat, 'Foot'+idx)
        basic(loft([(.048, .045, .011, .089, side*.105),
                    (.072, .041, .013, .087, side*.105)], 8), 'Accent', 'Foot'+idx)
    out.save(DEST/('human_f.glb' if slim else 'human_m.glb'))


def unfold(p, scale, joint, direction, shoulder, centres, bottom, arm_test):
    """Bring diagonal garment sleeves into the shared T pose about each shoulder."""
    x, y, z = p.pos.T.copy()
    ax, sign = abs(x), np.sign(-x)
    along = (ax-joint[0])*direction[0]+(joint[1]-y)*direction[1]
    up = (ax-joint[0])*direction[1]+(y-joint[1])*direction[0]
    arm = arm_test(ax, y)
    height = np.interp(y, *bottom)
    # Widen the stance beneath the waist. In the source the shoes almost meet.
    separate = 1.-blend(.76, .97, height)
    offset = (.105-centres*scale)*separate*blend(0., centres, ax)
    p.pos[:, 0] = sign*((1.-arm)*(scale*ax+offset)+arm*(.206+along*shoulder))
    p.pos[:, 1] = height*(1.-arm)+arm*(1.422+up*scale)
    p.pos[:, 2] = -scale*z
    return p.normals()


def gala(src):
    source = Source(src/'prom_suit MALE.glb')
    out = Bake(source)
    bind(out)
    jacket = out.material('Formal', tex=0, size=1024, rough=.53)
    shoes = out.material('Oxford', tex=1, size=256, rough=.38)
    cuff = out.material('Cuff', tex=3, size=128, rough=.4)
    for p in source.parts():
        if p.mat == 3:
            continue  # The gloves have their own rigid hands. Use HUMAN's.
        m = {0: jacket, 1: jacket, 2: shoes, 4: cuff}[p.mat]
        unfold(p, .0096, (19.4, 147.2), (.632, .775), .0102, 7.2,
               ([-.4, 10., 53., 94., 147., 162.6], [.001, .101, .49, .94, 1.422, 1.538]),
               lambda x, y: blend(14., 23.5, x-.53*np.maximum(0., 134.-y)))
        out.place('Gala', weights(p), m)
    out.save(DEST/'gala.glb')


def metro(src):
    source = Source(src/'touka_clothing_-_tokyo_ghoul FEMALE.glb')
    out = Bake(source)
    bind(out)
    fabric = out.material('Metro', tex=0, size=1024, rough=.64)
    under = out.material('Lining', rgb('242332'), .8)
    silver = out.material('Silver', rgb('e9e8ef'), .46, .31)
    soles = out.material('Sole', rgb('191720'), .67)
    for p in source.parts():
        if p.mat == 3:
            continue  # Dense duplicate without texture coordinates.
        p.pos[:, 0] -= 90.84
        p.pos[:, 2] += 2.4
        p = p.reduce(max(60, int(len(p.faces)*.11)), .042)
        unfold(p, .01067, (15.9, 66.9), (.693, .721), .01085, 8.56,
               ([-77.4, -67., -34., -6., 4., 21., 66.9, 76.9],
                [.028, .143, .49, .847, .932, 1.025, 1.422, 1.526]),
               lambda x, y: blend(13., 20., x-.5*np.maximum(0., 55.-y))*blend(29., 45., y)*
               (1.-blend(68., 74., y)))
        mat = silver if p.mat in (0, 1) else under if p.mat == 2 else fabric
        out.place('Metro', weights(p), mat)
    # Closed leggings and long under-sleeves bridge the openings between
    # individual pieces through the walking, running and seated poses.
    for k, side in enumerate([-1., 1.]):
        arm = loft([(.345, .048, .049), (.45, .051, .049), (.51, .056, .054),
                    (.63, .049, .052), (.737, .039, .048)], 12, side)
        out.place('Metro', weights(arm, 'arms'), under)
        leg = loft([(.746, .055, .057, 0., .105*side), (.88, .079, .081, 0., .105*side),
                    (.98, .08, .088, 0., .105*side)])
        out.place('Metro', weights(leg, 'legs'), under)
        foot = loft([(.002, .065, .138, -.044, .105*side),
                     (.036, .068, .14, -.044, .105*side), (.097, .058, .102, -.02, .105*side),
                     (.134, .055, .068, .004, .105*side)])
        out.place('Metro', weights(foot, 'Foot'+str(k)), soles)
    out.place('Metro', weights(loft([(.877, .169, .105), (1.074, .152, .092)]), 'body'), under)
    out.save(DEST/'metro.glb')


def _simplify_accessory(part, limit):
    # The loose hair cards on the clown have thousands of duplicated seams.
    # A regular edge collapse preserves every boundary. Allow a geometric
    # reduction only on those cards, never on the mask's textured front.
    indices = np.ascontiguousarray(part.faces.ravel(), dtype=np.uint32)
    points = np.ascontiguousarray(part.pos, dtype=np.float32)
    dst = np.empty_like(indices)
    count = meshoptimizer.simplify_sloppy(dst, indices, points, target_index_count=3*limit,
                                          target_error=.075)
    assert count >= 300
    return part.subset(dst[:count].reshape(-1, 3))


def masks(src):
    for filename, id_ in [('mask', 'oni'), ('joker_mask', 'clown')]:
        source = Source(src/(filename+'.glb'))
        out = Bake(source)
        mat = out.material('Ceramic', tex=0, size=512, rough=.45)
        for i, part in enumerate(source.parts()):
            if id_ == 'oni':
                part.apply(np.diag([-.0135, .0135, -.0135]), [0., .125, -.057])
            else:
                if i < 2:
                    part = _simplify_accessory(part, 1230)
                else:
                    # Keep the large face, nose and straps with original UVs.
                    from scipy.sparse import coo_matrix
                    from scipy.sparse.csgraph import connected_components
                    a, b, c = part.faces.T
                    graph = coo_matrix((np.ones(2*len(a)), (np.r_[a, b], np.r_[b, c])),
                                       shape=(len(part.pos),)*2)
                    _, labels = connected_components(graph, directed=False)
                    sizes = np.bincount(labels[a])
                    keep = sizes[labels[a]] >= 40
                    part = part.subset(part.faces[keep]).reduce(2140 if i == 2 else 885, .04)
                part.apply(np.diag([-.156, .155, -.161]), [0., .11, -.167])
            out.place('Mask', part, mat)
        out.save(DEST/(id_+'.glb'))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('accepted', type=Path)
    directory = parser.parse_args().accepted
    for slim in (False, True):
        human(directory, slim)
    gala(directory)
    metro(directory)
    masks(directory)
