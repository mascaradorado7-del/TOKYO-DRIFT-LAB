"""Separate the V7 tire texture from the owner's 16 s stereo comparison mix.

Only for this exact source and the synchronized dry reference rendered by
tests/audio_run.gd --no-skid. No audio is downloaded. Offline tool only.
"""
import argparse
from hashlib import sha256
from pathlib import Path
import warnings

import numpy as np
from scipy import ndimage, signal
from scipy.io import wavfile

RATE = 22050
SOURCE = 'be076e9126596b4138e9a5713fdc5574f7c66e969ac022c650ecb3cd91f51397'


def read(path):
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", wavfile.WavFileWarning)
        rate, data = wavfile.read(path)
    if rate != RATE or data.shape != (16 * RATE, 2) or data.dtype != np.int16:
        raise ValueError('Expected 16 seconds of stereo PCM16, 22050 Hz')
    return data.mean(1) / 32768.


def isolate(user, reference):
    # Transfer changes with the EQ of the submitted mix. Estimate the coherent
    # part in overlapping bins so that the recorded motor is not played again.
    n = 2048
    config = dict(fs=RATE, nperseg=n, noverlap=n - 256)
    _, _, u = signal.stft(user, **config)
    _, _, m = signal.stft(reference, **config)

    def blur(x):
        return ndimage.gaussian_filter(x, (2.6, 16), mode='reflect')

    transfer = blur(u * np.conj(m)) / (blur(abs(m)**2) + 1.e-10)
    residual = u - transfer * m
    # Suppress strong, narrow engine harmonics left by compression.
    tonal = ndimage.maximum_filter(abs(m), size=(4, 3))
    bed = ndimage.median_filter(tonal, size=(39, 1))
    mask = 1 / (1 + (tonal / (bed * 1.95 + 1.e-5))**2)
    residual *= ndimage.gaussian_filter(mask, (1.1, 1.7))**.83
    _, out = signal.istft(residual, **config)
    band = signal.butter(2, [69., 3400.], btype='bandpass', fs=RATE, output='sos')
    return signal.sosfiltfilt(band, out)[:len(user)]


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('source', type=Path)
    cli.add_argument('reference', type=Path)
    cli.add_argument('--dest', type=Path, default=Path('Audio/Vehicles/Tires/slide_v7.wav'))
    args = cli.parse_args()
    if sha256(args.source.read_bytes()).hexdigest() != SOURCE:
        raise ValueError('V7 source changed')
    user = read(args.source)
    quiet = read(args.reference)
    if np.std(quiet[:RATE]) < .01 or not np.corrcoef(quiet[:RATE], user[:RATE])[0, 1] >= .995:
        raise ValueError('Check alignment with the approved SR20DET')
    # The wheels are in sustained slip here, away from ignition, shift and ABS.
    drift = slice(15*RATE//2, 14*RATE)
    x = isolate(user[drift], quiet[drift])
    print('Dry correlation after separation', np.corrcoef(x, quiet[drift])[0, 1])
    frames = RATE//3
    w = np.arange(frames) * np.pi / (2 * frames)
    loop = np.r_[x[frames:-frames], x[-frames:] * np.cos(w) + x[:frames] * np.sin(w)]
    loop *= 10**(-18/20) / np.sqrt(np.mean(loop*loop))
    if np.max(abs(loop)) >= 1:
        raise ValueError('Clipping')
    wavfile.write(args.dest, RATE, np.rint(loop*32767).astype('int16'))
    print(args.dest.name, 'frames', len(loop), 'peak', np.max(abs(loop)))


if __name__ == '__main__':
    main()
