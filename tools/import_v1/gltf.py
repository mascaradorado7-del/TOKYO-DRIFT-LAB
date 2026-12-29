"""Conversion of the audited, embedded glTF 2.0 primitives in AssenstV1.

Apply original node transforms, normalise into metres and bake visual parts
only. No physics shapes or scripts are imported. Export original attribution.
"""
from collections import defaultdict
from dataclasses import dataclass
import io
import json
from pathlib import Path
import struct

import numpy as np
from PIL import Image
from scipy.spatial.transform import Rotation
import meshoptimizer

from intake import ROOT, RECEIPT, inventory

TYPES = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
SIZES = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-12)


def transform(node):
    if 'matrix' in node:
        return np.array(node['matrix']).reshape(4, 4).T
    a = np.eye(4)
    a[:3, 3] = node.get('translation', [0, 0, 0])
    r = Rotation.from_quat(node.get('rotation', [0, 0, 0, 1]))
    a[:3, :3] = r.as_matrix()*node.get('scale', [1., 1., 1.])
    return a


@dataclass
class Part:
    label: str
    mat: int
    faces: np.ndarray
    attrs: dict

    @property
    def pos(self):
        return self.attrs['POSITION']

    def subset(self, faces):
        used, inv = np.unique(faces.ravel(), return_inverse=True)
        return Part(self.label, self.mat, inv.reshape(-1, 3),
                    {k: a[used] for k, a in self.attrs.items()})

    def apply(self, linear, translation=(0, 0, 0)):
        m = np.array(linear)
        self.attrs['POSITION'] = self.pos @ m.T + translation
        if 'NORMAL' in self.attrs:
            self.attrs['NORMAL'] = unit(self.attrs['NORMAL'] @ np.linalg.inv(m))
        if np.linalg.det(m) < 0:
            self.faces = self.faces[:, ::-1]
        return self

    def normals(self):
        a, b, c = self.pos[self.faces].transpose(1, 0, 2)
        flat = np.cross(b-a, c-a)
        normals = np.zeros_like(self.pos)
        for col in self.faces.T:
            np.add.at(normals, col, flat)
        self.attrs['NORMAL'] = unit(normals)
        return self

    def reduce(self, count, error=.015):
        if len(self.faces) <= count:
            return self
        indices = np.ascontiguousarray(self.faces.reshape(-1), dtype=np.uint32)
        points = np.ascontiguousarray(self.pos, dtype=np.float32)
        out = np.empty_like(indices)
        n = meshoptimizer.simplify(out, indices, points, target_index_count=3*max(4, count),
                                   target_error=error)
        if n < 3:
            return self
        return self.subset(out[:n].reshape(-1, 3))


def combine(parts):
    if len(parts) == 1:
        return parts[0]
    common = set.intersection(*(set(p.attrs) for p in parts))
    indices, n = [], 0
    for p in parts:
        indices.append(p.faces+n)
        n += len(p.pos)
    return Part(parts[0].label, parts[0].mat, np.vstack(indices),
                {k: np.vstack([p.attrs[k] for p in parts]) for k in sorted(common)})


class Source:
    def __init__(self, path):
        self.path = path
        raw = path.read_bytes()
        known = json.loads(RECEIPT.read_text())['files']
        expected = next(i['models'][path.name] for i in known.values() if path.name in i['models'])
        if inventory(raw) != expected:
            raise ValueError(path.name)
        size = struct.unpack_from('<I', raw, 12)[0]
        self.doc = json.loads(raw[20:20+size])
        self.data = memoryview(raw)[28+size:]
        self.world = {}
        for n in self.doc['scenes'][self.doc.get('scene', 0)]['nodes']:
            self.visit(n, np.eye(4))

    def visit(self, n, parent):
        node = self.doc['nodes'][n]
        self.world[n] = w = parent @ transform(node)
        for child in node.get('children', []):
            self.visit(child, w)

    def array(self, n):
        a = self.doc['accessors'][n]
        b = self.doc['bufferViews'][a['bufferView']]
        k = np.dtype(TYPES[a['componentType']])
        size = SIZES[a['type']]
        view = np.ndarray((a['count'], size), k, self.data,
                          b.get('byteOffset', 0)+a.get('byteOffset', 0),
                          (b.get('byteStride', k.itemsize*size), k.itemsize))
        if a.get('normalized'):
            return np.clip(view/np.iinfo(k).max, -1., 1.)
        return view

    def image(self, tex):
        img = self.doc['images'][self.doc['textures'][tex]['source']]
        view = self.doc['bufferViews'][img['bufferView']]
        start = view.get('byteOffset', 0)
        return Image.open(io.BytesIO(self.data[start:start+view['byteLength']]))

    def parts(self):
        for i, node in enumerate(self.doc['nodes']):
            if 'mesh' not in node or i not in self.world:
                continue
            mesh = self.doc['meshes'][node['mesh']]
            for p in mesh['primitives']:
                if p.get('mode', 4) != 4:
                    continue
                attrs = {k: self.array(v) for k, v in p['attributes'].items()
                         if k in {'NORMAL', 'POSITION', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0'}}
                idx = self.array(p['indices']) if 'indices' in p else np.arange(len(attrs['POSITION']))
                part = Part(mesh.get('name', str(i)), p['material'], idx.astype(int).reshape(-1, 3), attrs)
                if 'skin' in node:
                    skin = self.doc['skins'][node['skin']]
                    bind = self.array(skin['inverseBindMatrices']).reshape((-1, 4, 4)).transpose(0, 2, 1)
                    matrices = np.array([self.world[j] for j in skin['joints']]) @ bind
                    m = np.sum(matrices[attrs['JOINTS_0']]*attrs['WEIGHTS_0'][:, :, None, None], axis=1)
                    attrs['POSITION'] = np.einsum('ijk,ik->ij', m[:, :3, :3], part.pos)+m[:, :3, 3]
                    if 'NORMAL' in attrs:
                        attrs['NORMAL'] = unit(np.einsum('ik,ikj->ij', attrs['NORMAL'], np.linalg.pinv(m[:, :3, :3])))
                else:
                    m = self.world[i]
                    part.apply(m[:3, :3], m[:3, 3])
                if not np.isfinite(part.pos).all():
                    raise ValueError(part.label)
                yield part


class Bake:
    def __init__(self, src):
        self.src = src
        self.data = bytearray()
        self.index = dict(asset=dict(version='2.0', generator='TOKYO-DRIFT import_v1',
                                     extras=src.doc['asset']['extras']),
                          scene=0, scenes=[dict(nodes=[])], nodes=[], materials=[],
                          meshes=[], accessors=[], bufferViews=[])
        self.images = {}
        self.batches = defaultdict(lambda: defaultdict(list))

    def add(self, key, entry):
        ref = self.index.setdefault(key, [])
        ref.append(entry)
        return len(ref)-1

    def buffer(self, data):
        off = len(self.data)
        self.data.extend(data)
        self.data.extend(bytes(-len(data) % 4))
        return self.add('bufferViews', dict(buffer=0, byteOffset=off, byteLength=len(data)))

    def array(self, data, kind=5126, position=False):
        a = np.asarray(data, dtype=TYPES[kind])
        if a.ndim == 1:
            a = a.reshape(-1, 1)
        entry = dict(componentType=kind, count=len(a), type=next(k for k, n in SIZES.items() if a.shape[1] == n),
                     bufferView=self.buffer(a.tobytes()))
        if position:
            entry.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        return self.add('accessors', entry)

    def texture(self, tex, size, alpha=False):
        key = (tex, size, alpha)
        if key not in self.images:
            image = self.src.image(tex)
            image.thumbnail((size, size), Image.Resampling.LANCZOS)
            data = io.BytesIO()
            fmt = 'PNG' if alpha and 'A' in image.getbands() else 'JPEG'
            image.convert('RGBA' if fmt == 'PNG' else 'RGB').save(data, fmt, quality=92, optimize=True)
            img = self.add('images', dict(bufferView=self.buffer(data.getvalue()), mimeType='image/'+fmt.lower()))
            self.images[key] = self.add('textures', dict(source=img))
        return dict(index=self.images[key])

    def material(self, name, rgba=(1, 1, 1, 1), rough=.54, metal=.0, tex=None, size=512, cutout=False):
        pbr = dict(baseColorFactor=list(rgba), metallicFactor=metal, roughnessFactor=rough)
        if tex is not None:
            pbr['baseColorTexture'] = self.texture(tex, size, cutout)
        mode = 'MASK' if cutout else ('BLEND' if rgba[3] < 1 else 'OPAQUE')
        return self.add('materials', dict(name=name, doubleSided=True, pbrMetallicRoughness=pbr, alphaMode=mode))

    def place(self, name, part, mat):
        if len(part.faces):
            self.batches[name][mat].append(part)

    def node(self, name, **kw):
        idx = self.add('nodes', dict(name=name, **kw))
        self.index['scenes'][0]['nodes'].append(idx)
        return idx

    def save(self, path):
        tris = 0
        for name, groups in self.batches.items():
            primitives = []
            for mat, group in groups.items():
                part = combine(group)
                tris += len(part.faces)
                if 'NORMAL' not in part.attrs:
                    part.normals()
                keys = ['POSITION', 'NORMAL', 'TEXCOORD_0', 'COLOR_0']
                if 'skins' in self.index:
                    keys.extend(['JOINTS_0', 'WEIGHTS_0'])
                attrs = {k: self.array(part.attrs[k], 5123 if k == 'JOINTS_0' else 5126, k == 'POSITION')
                         for k in keys if k in part.attrs}
                indices = self.array(part.faces.ravel(), 5123 if len(part.pos) < 65535 else 5125)
                primitives.append(dict(attributes=attrs, material=mat, indices=indices))
            mesh = self.add('meshes', dict(name=name, primitives=primitives))
            self.node(name, mesh=mesh, **({'skin': 0} if 'skins' in self.index else {}))
        self.index['buffers'] = [dict(byteLength=len(self.data))]
        desc = json.dumps(self.index, separators=(',', ':'), allow_nan=False).encode()
        desc += b' '*(-len(desc) % 4)
        head = struct.pack('<4sIII4s', b'glTF', 2, len(desc)+len(self.data)+28, len(desc), b'JSON')
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(head+desc+struct.pack('<I4s', len(self.data), b'BIN\0')+self.data)
        print(path.name, 'triangles', tris, 'meshes', len(self.batches), 'bytes', path.stat().st_size)
