"""Compare instrumented driving output and optionally the physical street plan.

Run from the project root. The reference is a file in a reviewed revision,
not values generated from the candidate during the comparison.
"""
import argparse
import difflib
import json
from pathlib import Path
import subprocess
import sys


def git_read(revision, path):
    return subprocess.check_output(
        ['git', 'show', '--end-of-options', revision + ':' + path],
        text=True, encoding='utf-8')


def results(log):
    lines = log.splitlines()
    rows = [s.rstrip() for s in lines if s.startswith('OK ')]
    if (not rows or any(s.startswith(('FAIL ', 'ERROR:', 'SCRIPT ERROR:')) for s in lines)
            or not any(s.startswith(f'{len(rows)} checks / 0 failures') for s in lines)):
        raise ValueError('Log incompleto ou com falha')
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('log', type=Path)
    parser.add_argument('--baseline', default='docs/qa-v07/rede/physics_suite.log')
    parser.add_argument('--plan-at', help='Revisão para comparar as vias, os serviços e as colisões')
    args = parser.parse_args()
    before = results(Path(args.baseline).read_text(encoding='utf-8'))
    after = results(args.log.read_text(encoding='utf-8'))
    match = before == after
    print('Resultados do S15', len(after), 'iguais' if match else 'com diferenças')
    if not match:
        for line in difflib.unified_diff(before, after, 'controle', 'candidato', n=0, lineterm=''):
            print(line)
    if args.plan_at:
        path = 'maps/tokyo/plan.json'
        source = json.loads(git_read(args.plan_at, path))
        local = json.loads(Path(path).read_text(encoding='utf-8'))
        # 'blocks' indexes the rendered batches. Rendering edits must not
        # change ordering, dimensions or materials of the physics shapes.
        for field in sorted((source.keys() | local.keys()) - {'blocks'}):
            same = source.get(field) == local.get(field)
            value = local.get(field)
            print(field, len(value) if isinstance(value, list) else value,
                  'igual' if same else 'alterado')
            match = match and same
    return 0 if match else 1


if __name__ == '__main__':
    sys.exit(main())
