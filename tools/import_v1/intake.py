"""Verify release attachments offline. Extract just the requested model files.

Usage: python3 tools/import_v1/intake.py /path/attachments /path/outside/project
The release filenames are allowlisted. Unrelated assets stay in the archive.
"""
from pathlib import Path, PurePosixPath
import hashlib
import json
import struct
import sys
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]
RECEIPT = ROOT / 'docs/AssenstV1.json'


# Receipt metadata records provenance only. The owner excluded these two.
EXCLUDED = {'ac_-_alfa_romeo_155_v6_ti_free.glb',
            'EVIL HOMER (CONJUNTO SEM A ARQUITETURA DO PERSONAGEM.glb'}


def inventory(blob):
    magic, version, length, count, chunk = struct.unpack_from('<4sIII4s', blob)
    if (magic, version, length, chunk) != (b'glTF', 2, len(blob), b'JSON'):
        raise ValueError('Corrupt GLB')
    d = json.loads(blob[20:20+count])
    for res in d.get('images', []) + d['buffers']:
        if 'uri' in res:
            raise ValueError('External sources are not supported')
    triangles = 0
    for m in d['meshes']:
        for p in m['primitives']:
            if p.get('mode', 4) == 4:
                triangles += d['accessors'][p.get('indices', p['attributes']['POSITION'])]['count']//3
    return dict(sha256=hashlib.sha256(blob).hexdigest(), **d['asset'].get('extras', {}),
                triangles=triangles, meshes=len(d['meshes']), skins=len(d.get('skins', [])),
                images=len(d.get('images', [])), materials=len(d['materials']))


def unpack(src, dest):
    if dest.resolve().is_relative_to(ROOT):
        raise ValueError('Use a separate directory for the untouched source material')
    dest.mkdir(exist_ok=True, parents=True)
    data = json.loads(RECEIPT.read_text())
    for name, attachment in data['files'].items():
        f = src / name
        if hashlib.sha256(f.read_bytes()).hexdigest() != attachment['sha256']:
            raise ValueError('Changed attachment ' + name)
        print(name, 'SHA-256 OK')
        if f.suffix == '.zip':
            with ZipFile(f) as z:
                if z.testzip() is not None:
                    raise ValueError('CRC error')
                paths = {PurePosixPath(i).name: i for i in z.namelist()}
                blobs = {key: z.read(paths[key]) for key in attachment['models'] if key not in EXCLUDED}
        else:
            blobs = {name: f.read_bytes()}
        for key, blob in blobs.items():
            if inventory(blob) != attachment['models'][key] or key != Path(key).name:
                raise ValueError('Metadata mismatch ' + key)
            out = dest / key
            if out.is_symlink() or (out.exists() and out.read_bytes() != blob):
                raise ValueError('Refusing to replace ' + key)
            if not out.exists():
                out.write_bytes(blob)
            print('  ', key, 'OK')


if __name__ == '__main__':
    unpack(Path(sys.argv[1]), Path(sys.argv[2]))
