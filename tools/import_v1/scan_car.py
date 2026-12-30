"""Reto Tokio is one textured scan. Fit its rear wheel to four live hubs."""
import numpy as np

from gltf import ROOT, Source, Bake
from cars import HALF_LENGTH, HALF_BASE, RADIUS, panel


def split(src, dest):
    source = Source(src/'reto_tokio.glb')
    out = Bake(source)
    image = np.asarray(source.image(0).convert('RGB'))
    # Separate both inks and glazing from the red paint. Only one diffuse map.
    paint = out.material('body', rough=.35, metal=.21, tex=0, size=1024)
    other = out.material('Original', rough=.49, metal=.14, tex=0, size=1024)
    window = out.material('Glazing', [.04, .074, .099, .57], .18, .21)
    rim = out.material('Alloy', rough=.34, metal=.42, tex=0, size=1024)
    for p in source.parts():
        # Axle centres from fits to the contact arcs in the scan. The front
        # wheel has steering lock, so use the rear assembly as template.
        p.apply(np.diag([-1., 1., -1.]))
        pts = p.pos[p.faces].mean(1)
        radius = np.hypot(pts[:, 1]-.0881, pts[:, 2]-.3271)
        face = (pts[:, 0] > .208) & (radius < .0635)
        if face.any():
            wh = p.subset(p.faces[face])
            wh.pos[:] -= [.1941, .0881, .3271]
            wh.apply(np.diag([3.32, RADIUS/.087, RADIUS/.087]))
            out.place('Rim', wh.reduce(1250), rim)
        p.pos[:, 2] = np.interp(p.pos[:, 2], [-.5756, -.3275, .3271, .5632],
                                [-HALF_LENGTH, -HALF_BASE, HALF_BASE, HALF_LENGTH])
        p.pos[:, 0] *= 1.695/.456
        p.pos[:, 1] = RADIUS+(p.pos[:, 1]-.0881)*3.64
        # Cut out the static rubber, tread and inside of each scanned wheel.
        x, y, z = p.pos[p.faces].mean(1).T
        dz = abs(z)-HALF_BASE
        cavity = (abs(x) > .52) & (np.hypot(dz, np.maximum(0., y-RADIUS)) < .342)
        p = p.subset(p.faces[~cavity]).reduce(int(len(p.faces)*.064), .022)
        if not len(p.faces):
            continue
        coords = p.pos[p.faces].mean(1)
        x, y, z = coords.T
        tags = panel('reto', 0, 0, coords)
        uv = p.attrs['TEXCOORD_0'][p.faces].mean(1) % 1.
        u, v = np.floor(uv*np.array(image.shape[:2][::-1])).astype(int).T
        r, g, b = image[v, u].astype(float).T
        red = (r > g*1.38) & (r > b*1.16) & (r > 55)
        glass = (~red) & (y > .855) & (y < 1.29) & (abs(x) < .81)
        front = glass & (z < -.23) & (abs(x) < .628)
        rear = glass & (z > .91) & (z < 1.62) & (abs(x) < .59)
        sides = glass & (abs(x) > .598) & (z > -.78) & (z < 1.28)
        tags[sides & (x < 0)] = 'GlassL'
        tags[sides & (x >= 0)] = 'GlassR'
        tags[front] = 'Windshield'
        tags[rear] = 'Backlight'
        ids = np.where(front | rear | sides, window, np.where(red, paint, other))
        for name in np.unique(tags):
            mask = tags == name
            for mat in np.unique(ids[mask]):
                out.place(str(name), p.subset(p.faces[mask & (ids == mat)]), int(mat))
    assert 'Rim' in out.batches
    out.save(dest/'reto.glb')


if __name__ == '__main__':
    import sys
    from pathlib import Path
    split(Path(sys.argv[1]), ROOT/'vehicles/assets/imported')
