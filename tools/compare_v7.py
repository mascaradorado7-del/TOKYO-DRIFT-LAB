"""Regression for the 16 s port run. Compare uncompressed, sample-aligned files."""
import argparse
from pathlib import Path
import csv
import numpy as np
from scipy.io import wavfile
from scipy.signal import welch


def signal(directory):
    rate, wav = wavfile.read(directory/'sr20.wav')
    if rate != 22050 or wav.shape != (352800, 2) or wav.dtype != np.int16:
        raise ValueError('Formato da tomada alterado')
    if not np.array_equal(wav[:, 0], wav[:, 1]) or wav.min() <= -32767 or wav.max() >= 32767:
        raise ValueError('Canais divergentes ou saturação')
    return wav[:, 0].astype(float)/32768


def levels(wav):
    window = wav[8*22050:14*22050]
    f, power = welch(window, 22050, nperseg=4096)
    total = 10*np.log10(np.mean(window**2))
    centre = np.dot(f, power)/power.sum()
    high = 10*np.log10(power[f >= 2000].sum()*22050/4096)
    if not np.all(np.isfinite([total, centre, high])):
        raise ValueError('Sem sinal')
    return total, centre, high


def framing(directory):
    rows = list(csv.DictReader((directory/'framing.csv').open()))
    if len(rows) != 480 or any(int(d['frame']) != n for n, d in enumerate(rows)):
        raise ValueError('Quadro ausente')
    def series(name):
        return np.array([float(d[name]) for d in rows])
    speed, radius, margin = map(series, ['kph', 'radius', 'margin'])
    low = np.argmin(abs(speed-10))
    change = slice(402, 428)
    print('A 10 km/h %.3f m, margem de %.2f%%' % (radius[low], 100*margin[low]))
    print('Faixa na volta à perseguição %.3f a %.3f m' % (min(radius[change]), max(radius[change])))
    print('Delta máximo %.4f m, margem mínima %.2f%%, caixa fora da tela em %d quadros'
          % (max(abs(np.diff(radius))), 100*min(margin), (margin < 0).sum()))
    return min(margin) >= .03 and max(abs(np.diff(radius))) < .1 and min(radius[change]) > 7.


def main():
    args = argparse.ArgumentParser(description=__doc__)
    for k in ['before', 'after', 'dry']:
        args.add_argument(k, type=Path)
    run = args.parse_args()
    for d in [run.after, run.dry]:
        if (d/'trace.csv').read_bytes() != (run.before/'trace.csv').read_bytes():
            raise ValueError('Telemetria divergente')
    old, new, dry = map(signal, [run.before, run.after, run.dry])
    if not np.array_equal(old[:33075], new[:33075]) or np.std(dry[:33075]) < .05:
        raise ValueError('Falha na marcha lenta')
    print('480 leituras idênticas, 33075 amostras de marcha lenta idênticas')
    print('Trecho 8–14 s, estimativa pela diferença para a tomada sem derrapagem')
    for tag, x in [('Antes', old-dry), ('V7', new-dry), ('Sem derrapagem', dry)]:
        print(tag, 'RMS %.2f dBFS, centroide %.1f Hz, acima de 2 kHz %.2f dBFS' % levels(x))
    if not np.all(np.array(levels(new-dry)) < np.array(levels(old-dry))):
        raise ValueError('Revisar a mistura')
    print('Enquadramento anterior')
    framing(run.before)
    print('Enquadramento revisto')
    if not framing(run.after):
        raise ValueError('Revisar a câmera')


if __name__ == '__main__':
    main()
