"""Build Rally Court's offline sound bank with Python 3, NumPy and SciPy.

Run python3 tool/court_audio.py /path/to/0537.wav from the repository root.
Source: Joseph SARDIN, BigSoundBank #0537 (CC0)
https://bigsoundbank.com/badminton-volant-sur-raquette-s0537.html
https://bigsoundbank.com/UPLOAD/bwf-en/0537.wav
"""
import hashlib
import sys
import wave
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io.wavfile import write

RATE = 48000
source = Path(sys.argv[1])
if hashlib.sha256(source.read_bytes()).hexdigest() != (
    "8c367226acc6dd64b26527aa0b1c31146270165f956698d912a95d47cf3a4a2a"
):
    raise ValueError("Use the original 48 kHz mono WAV from BigSoundBank")
with wave.open(str(source)) as recording:
    samples = np.frombuffer(recording.readframes(recording.getnframes()), "<i2") / 32768
onsets = [5907, 133672, 273619, 406480]
t = np.arange(int(.60 * RATE)) / RATE


def band(x, low, high):
    return signal.sosfilt(signal.butter(2, [low, high], 'band', fs=RATE, output='sos'), x)


def unit(x):
    return x / np.max(np.abs(x))


def hit(index, speed=1., delay=.005):
    # Keep the leading edge of the cork attack and roll off the studio noise.
    u = t - delay
    x = np.interp(onsets[index] + u * speed * RATE, np.arange(len(samples)), samples)
    return unit(band(x * np.clip(1 - (u - .075) / .09, 0, 1), 110, 16500))


def hall(dry, rng, wet):
    # Short floor/wall reflections followed by a diffuse stereo decay.
    channels = []
    for side in (-1, 1):
        ir = band(rng.normal(size=len(t)), 240, 6300)
        ir *= np.exp(-t / .166) * np.clip((t - .018) / .019, 0, 1)
        ir *= .57 / np.linalg.norm(ir)
        for ms, gain, skew in [(6, .12, .2), (16, -.14, -.6), (28, .11, 1.8),
                               (43, .105, -2), (65, -.085, 2.5),
                               (92, .135, -3), (142, -.076, 4), (204, .045, -5)]:
            ir[round((ms + side * skew) * RATE / 1000)] += gain
        channels.append(dry + wet * signal.fftconvolve(dry, ir)[:len(t)])
    return np.stack(channels, axis=1)


# Two different attacks per articulation. Tuning, damping, string resonance,
# air movement, soft saturation and hall send are baked into each asset.
#                 takes  pitch body snap air  sustain drive wet   peak
bank = {
    'flick_low':  ((0, 2), 1.06, .10, .14, .026, .036, 1.15, .59, .48),
    'flick_high': ((1, 0), 1.10, .18, .33, .052, .070, 1.65, .67, .72),
    'scoop_low':  ((2, 3),  .87, .15, .05, .065, .029, 1.12, .58, .39),
    'scoop_high': ((3, 0),  .98, .21, .15, .093, .060, 1.46, .64, .59),
    'smash_low':  ((1, 3),  .97, .37, .41, .090, .082, 1.94, .78, .76),
    'smash_high': ((1, 0),  .94, .54, .63, .21,  .119, 2.70, 1.04, .92),
    'clear_low':  ((0, 3),  .97, .17, .14, .040, .067, 1.26, .65, .56),
    'clear_high': ((3, 1), 1.02, .30, .25, .076, .103, 1.77, .78, .77),
    'soft':       ((2, 0),  .96, .08, .04, .016, .022, 1.05, .54, .34),
    'hit':        ((0, 1), 1.04, .19, .24, .044, .057, 1.47, .65, .63),
}
demo = []
for i, (name, config) in enumerate(bank.items()):
    takes, pitch, body, snap, air, sustain, drive, wet, peak = config
    for alt, take in enumerate(takes):
        rng = np.random.default_rng(i * 2 + alt)
        speed = pitch * (1 - .035 * alt)
        primary = hit(take, speed)
        u = np.maximum(t - .005, 0)
        # Emphasize the short, lower resonance of the frame separately
        # from the higher pitched snap of the strings.
        frame = band(hit(3, speed * .65, .006), 155, 810)
        crack = band(hit(2, speed * 1.09, .0054), 2300, 14500)
        dry = primary * np.exp(-u / sustain)
        dry += body * unit(frame) * np.exp(-u / .028)
        dry += snap * unit(crack) * np.exp(-u / .012)
        if name.startswith('smash'):
            dry += .53 * hit(1 - alt, speed * 1.14, .0068) * np.exp(-u / .027)
            dry += body * unit(band(rng.normal(size=len(t)), 150, 3700)
                               * (u > 0) * np.exp(-u / .006)) * .67
            burst = band(rng.normal(size=len(t)), 225, 7400)
            dry += body * .7 * unit(burst * np.exp(-u / .015) * (u > .001))
            # Add a short chestier pop beneath the cork for full swings.
            pop = band(hit(3, .61, .007), 155, 440) * np.exp(-u / .024)
            dry += body * unit(pop) * .92
        if name.startswith('flick'):
            dry += .25 * unit(band(primary, 1050, 2600))
        if name.startswith('scoop'):
            dry = band(dry, 170, 4600)
        rush = band(rng.normal(size=len(t)), 310, 1650)
        rush *= np.clip(t / .004, 0, 1) * np.exp(-u / (.062 if 'scoop' in name else .034))
        dry += air * unit(rush)
        mix = hall(np.tanh(dry * drive), rng, wet)
        mix *= np.clip((.60 - t) / .065, 0, 1)[:, None]
        pcm = np.round(unit(mix) * peak * 32767).astype('<i2')
        suffix = '_b' if alt else ''
        asset = 'smash' if name == 'smash_high' else name
        write('assets/' + asset + suffix + '.wav', RATE, pcm)
        if i < 8 and not alt:
            demo.extend([pcm, np.zeros((9600, 2), dtype='<i2')])
write('models/court-sounds.wav', RATE, np.concatenate(demo))
