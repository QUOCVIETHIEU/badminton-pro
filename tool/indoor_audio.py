"""Render the local FreeSFX game assets. See README.md for sources and rights."""
import hashlib
from pathlib import Path
import subprocess
import sys

import numpy as np
from scipy import signal
from scipy.io.wavfile import write

RATE = 48000
T = np.arange(round(RATE * .6)) / RATE
ASSETS = Path(__file__).resolve().parents[1] / 'assets'


def load(directory, name, digest):
    path = directory / name
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f"Expected the original {name} for these edit points")
    audio = subprocess.check_output([
        'ffmpeg', '-v', 'error', '-i', str(path), '-ar', str(RATE),
        '-ac', '2', '-f', 's16le', '-',
    ])
    return np.frombuffer(audio, dtype='<i2').reshape(-1, 2) / 32768


# Samples at 48 kHz. Use only clear contacts, avoiding shoe squeaks, voices
# and overlapping strokes. Align the near and distant mics by contact.
ROOM = [21447, 124176, 265313, 586063, 860053, 957426, 1196618]
CLOSE = [67350, 273410, 384076, 515080, 622669, 740919]
#                room     close      blend rate   top Hz  decay   level
BANK = {
    'soft':       ((1, 0), (0, 1), .04, 1.01,  4100, .088, .23),
    'scoop_low':  ((0, 1), (1, 0), .08,  .95,  5400, .126, .30),
    'scoop_high': ((4, 2), (0, 3), .12,  .99,  7400, .185, .48),
    'flick_low':  ((0, 4), (1, 3), .12, 1.08,  8700, .120, .36),
    'flick_high': ((5, 2), (3, 2), .22, 1.07, 12500, .203, .64),
    'hit':        ((2, 4), (0, 5), .20, 1.04, 12900, .162, .60),
    'clear_low':  ((4, 0), (1, 0), .13, 1.00,  9200, .167, .50),
    'clear_high': ((5, 3), (5, 2), .21,  .98, 13400, .290, .70),
    'smash_low':  ((6, 5), (4, 3), .33, 1.02, 15100, .285, .75),
    'smash':      ((3, 6), (2, 5), .42, 1.00, 15900, .415, .93),
}


def contact(samples, position, rate, low, high):
    # Preserve the attack and preceding air without delaying play noticeably.
    start = position - round(.008 * RATE)
    local = samples[start:start + round(.68 * RATE)]
    pos = (T - .006) * rate * RATE + position - start
    x = np.column_stack([np.interp(pos, np.arange(len(ch)), ch) for ch in local.T])
    x = signal.sosfilt(signal.butter(2, [low, high], 'bandpass',
                                    fs=RATE, output='sos'), x, axis=0)
    return x / np.sqrt(np.mean(x[:960].mean(axis=1) ** 2))


def main(directory):
    hall = load(directory, '19187_Badminton_DIGIFX4-54.mp3',
                '6422697e4c53e8a5fcac07ccec01b9b8ac87161bebe64ff8a9047503e31dd158')
    racket = load(directory, '19188_Badminton_DIGIH07-49.mp3',
                  '344ccf051b433e86517aafd8007abfbb820f44f73cfedef6d0425b353dc1227e')
    age = np.maximum(0, T - .006)
    fade = np.clip(T / .004, 0, 1) * np.clip((.60 - T) / .12, 0, 1)
    for name, (rooms, takes, blend, rate, top, decay, level) in BANK.items():
        for alt in range(2):
            speed = rate * (1 - alt * .02)
            room = contact(hall, ROOM[rooms[alt]], speed, 240, top)
            # Only the upper snap from the close recording. Leave the body
            # and reflections to the stereo hall recording.
            close = contact(racket, CLOSE[takes[alt]], speed, 1550, top)
            x = room + blend * close * np.exp(-age / .024)[:, None]
            x *= (fade * np.exp(-age / decay))[:, None]
            # Link channel gains and check the mono downmix for phone playback.
            rms = np.sqrt(np.mean(x[:960].mean(axis=1) ** 2))
            pcm = np.rint(32767 * level * np.tanh(.30 * x / rms)).astype('<i2')
            suffix = '_b' if alt else ''
            write(ASSETS / f'indoor_{name}{suffix}.wav', RATE, pcm)


if __name__ == '__main__':
    main(Path(sys.argv[1]))
