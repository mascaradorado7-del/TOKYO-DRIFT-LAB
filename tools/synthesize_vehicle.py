"""Author the original synthetic SFX bank. This never reads a recording.

Run with Python 3 + NumPy. All periodic signals use an integer number of
four-stroke cycles (or noise filtered on a circle). No music or third-party
material. Coefficients are sound-design choices, not SR20DET measurements.
"""
import argparse
import math
from pathlib import Path
import wave

import numpy as np


RATE = 22050
ROOT = Path(__file__).resolve().parents[1] / 'Audio' / 'Vehicles'
ENGINE = 'Engines/I4/SR20DET'
TAU = math.tau
RPM = (850, 1450, 2250, 3200, 4200, 5200, 6450, 7500)
PIPE = (850, 1850, 3200, 4800, 6400, 7500)


def normalize(y, rms=1.0):
    centered = y - np.mean(y)
    return centered * (rms / np.sqrt(np.mean(centered ** 2)))


def noise(size, lo, hi, seed):
    """The spectrum and phase match at the virtual sample after the last."""
    freqs = np.fft.rfftfreq(size, 1 / RATE)
    white = np.fft.rfft(np.random.default_rng(seed).standard_normal(size))
    band = (1 - np.exp(-((freqs / lo) ** 4))) * np.exp(-((freqs / hi) ** 4))
    return normalize(np.fft.irfft(white * band, n=size))


def write(base, name, values):
    target = base / (name + '.wav')
    target.parent.mkdir(parents=True, exist_ok=True)
    assert np.isfinite(values).all() and abs(values).max() < .999, name
    with wave.open(str(target), 'wb') as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(np.rint(32767 * values).astype('<i2').tobytes())


def block(rpm, loaded=False, exhaust=False):
    # Phase 0 = the start of a 720 degree cycle. Relative phase is shared
    # across RPM bands, so crossfading at the midpoint does not beat.
    f0 = rpm / 30
    turns = round((2.47 if exhaust else 2.15) * rpm / 120)
    size = round(turns * RATE * 120 / rpm)
    crank = TAU * turns * np.arange(size) / size
    air = noise(size, 110, 1850, rpm + 27)
    scatter = noise(size, .5, 14, rpm)
    theta = crank * 4 + .017 * scatter + .011 * air
    pulse = np.zeros(size)
    if exhaust:
        peaks = [(99, 55, .95), (222, 102, .6), (464, 125, .34), (730, 225, .16)]
        roll, lag = .91, -.12
    elif loaded:
        peaks = [(195, 111, .62), (470, 153, .79), (940, 211, .51), (1820, 433, .29)]
        roll, lag = .79, .25
    else:
        peaks = [(158, 92, .7), (368, 140, .56), (807, 169, .28), (1410, 385, .15)]
        roll, lag = 1.05, .21
    for k in range(1, 33):
        hz = f0 * k
        if hz > 6660:
            break
        resonances = sum(g * np.exp(-.5 * ((hz - center) / width) ** 2)
                         for center, width, g in peaks)
        weight = (.59 + resonances) / k ** roll
        if k == 1:
            weight *= 1.19
        pulse += weight * np.sin(k * theta + .38 * (k - 1) + lag + .41 * math.sin(k * 1.7))
    pulse *= 1 + .082 * np.sin(crank) - .07 * np.sin(crank * 2 + .75) + .056 * scatter
    # Intake / tappet transients and asymmetric cylinder contributions.
    hiss = noise(size, 680, 4720 if not exhaust else 1990, rpm + 113)
    pulse += (.16 if exhaust else .088) * np.sin(2 * crank + .2)
    pulse += (.12 if loaded else .081) * air + (.13 if loaded else .065) * hiss * (
        .15 + np.maximum(np.cos(theta - .93), 0) ** 4)
    return normalize(np.tanh(pulse * (.63 if loaded else .77)), .225 if loaded else .195)


def one_shot(seconds, seed, kind):
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    grit = noise(n, 140, 4900, seed)
    if kind == 'selector':
        a = np.exp(-t * 74) + .7 * np.exp(-abs(t - .046) * 121)
        y = a * (.37 * grit + .25 * noise(n, 120, 920, seed + 5) +
                 .61 * np.sin(TAU * (397 * t - 560 * t * t)))
    elif kind == 'release':
        y = (.25 * grit + .32 * noise(n, 273, 2210, seed + 5)) * (
            1 - np.exp(-t * 170)) * np.exp(-t * 7) * (.8 + .24 * np.sin(TAU * (26*t - 12*t*t)))
    elif kind == 'steel':
        y = .62 * noise(n, 47, 390, seed + 1) * np.exp(-t * 8)
        y += .36 * grit * (.69 + .32 * noise(n, 21, 86, seed + 2)) * np.exp(-t * 12)
        y += sum(.19 * np.sin(TAU * f * t) * np.exp(-t * f * .026) for f in (154, 271, 663, 908))
    elif kind == 'glass':
        rng = np.random.default_rng(seed + 81)
        y = .45 * grit * np.exp(-t * 11)
        for f, start in zip(rng.uniform(2140, 7540, 71), rng.uniform(0, .7, 71) ** 2):
            x = np.maximum(t - start, 0)
            y += .27 * np.sin(TAU*f*x) * np.exp(-x*43 - start*5)
    elif kind == 'bump':
        y = (.68 * np.sin(TAU * (96*t - 64*t*t)) + .27 * noise(n, 70, 1550, seed + 5)) * np.exp(-t * 21)
    else:
        raise ValueError(kind)
    y *= np.minimum(1, t / .0012) * np.clip((seconds - t) / .022, 0, 1)
    return np.tanh(y * 1.45) * .8


def synthesize(base):
    for rpm in RPM:
        for load in (False, True):
            label = 'load' if load else 'coast'
            write(base, f'{ENGINE}/synth_{label}_{rpm}', block(rpm, load))
    for rpm in PIPE:
        write(base, f'Exhausts/synth_pipe_{rpm}', block(rpm, exhaust=True))
    for index, (folder, tag, length) in enumerate([
            ('Transmissions', 'selector', .21), ('Turbos', 'release', .78),
            ('Impacts', 'steel', .81), ('Impacts', 'glass', .75), ('Impacts', 'bump', .32)]):
        write(base, f'{folder}/synth_{tag}', one_shot(length, 800 + index, tag))
    n = int(RATE * 3.37)
    hiss = noise(n, 790, 4890, 331)
    apply = .83 + .11 * noise(n, 2, 29, 443)
    rotor = noise(n, 2140, 2300, 314)
    write(base, 'Brakes/synth_rotor', .58 * np.tanh((.32 * hiss + .31 * rotor) * apply))
    for tag, lo, hi, seed in [('road', 117, 961, 22), ('sport', 204, 1421, 223), ('rain', 330, 3229, 923)]:
        n = int(RATE * (3.07 + .01 * (seed % 14)))
        tread = noise(n, lo, hi, seed)
        spray = noise(n, hi, hi * 1.93, seed + 1)
        write(base, f'Tires/synth_{tag}', .66 * np.tanh((tread + .42 * spray) * .35))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, default=ROOT)
    synthesize(parser.parse_args().output)
