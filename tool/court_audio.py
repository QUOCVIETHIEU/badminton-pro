"""Render the CC0 Freesound #379325 stereo take with FFmpeg, NumPy and SciPy.

Run python3 tool/court_audio.py /path/to/379325_7020229-hq.mp3 from the repo root.
Source and download URL are in assets/CREDITS.txt.
"""
import hashlib
from pathlib import Path
import subprocess
import sys

import numpy as np
from scipy import signal
from scipy.io.wavfile import write

RATE = 48000
SOURCE_SHA = "036f9c0a0a0bc9f2c41d20ee359009703ce17117f5313f186840ef8d2f7de664"
# Contact offsets in the gapless 48 kHz decode. Keep the original room decay.
CONTACTS = [13693, 51350, 107973, 160170, 238545, 302538, 349339]
#                 takes   rate   attack   decay   peak
BANK = {
    "soft":       ((0, 1), 1.01,   .12,   .072,   .24),
    "scoop_low":  ((1, 2),  .95,   .18,   .110,   .31),
    "scoop_high": ((2, 3), 1.01,   .28,   .152,   .49),
    "flick_low":  ((0, 2), 1.09,   .34,   .110,   .38),
    "flick_high": ((5, 6), 1.08,   .50,   .185,   .68),
    "hit":        ((3, 5), 1.06,   .47,   .147,   .66),
    "clear_low":  ((6, 2), 1.00,   .26,   .155,   .52),
    "clear_high": ((3, 5),  .99,   .34,   .265,   .73),
    "smash_low":  ((5, 4), 1.03,   .56,   .227,   .72),
    "smash":      ((4, 5), 1.00,   .69,   .405,   .92),
}


def decode(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != SOURCE_SHA:
        raise ValueError("Expected the Freesound #379325 HQ MP3 preview")
    raw = subprocess.check_output([
        "ffmpeg", "-loglevel", "error", "-i", str(path), "-ar", str(RATE),
        "-ac", "2", "-f", "f32le", "-",
    ])
    return np.frombuffer(raw, dtype="<f4").reshape(-1, 2)


def render(samples, name, take, rate, attack, decay, peak):
    t = np.arange(round(.6 * RATE)) / RATE
    # Start within 4 ms of the event, with a tiny ramp to avoid a cut click.
    u = t - .004
    pos = CONTACTS[take] + u * rate * RATE
    x = np.column_stack([np.interp(pos, np.arange(len(ch)), ch)
                         for ch in samples.T])
    # Reduce the low frame thump and the narrow knock audible in the hall.
    x = signal.sosfilt(signal.butter(2, [330, 15000], fs=RATE,
                                    btype="bandpass", output="sos"), x, axis=0)
    for hz in (580, 865):
        x = signal.lfilter(*signal.iirnotch(hz * rate, 4, fs=RATE), x, axis=0)
    # Lift only the recorded string transient. Leave the reflections softer.
    snap = signal.sosfilt(signal.butter(2, [1700, 9300], fs=RATE,
                                       btype="bandpass", output="sos"), x, axis=0)
    age = np.maximum(u, 0)
    x += snap * (attack * np.exp(-age / .019))[:, None]
    # Soft hands damp the upper partials. Keep more air for quick flicks.
    cutoff = {"soft": 3600, "scoop_low": 4400, "scoop_high": 6500,
              "clear_low": 7900, "clear_high": 11000}.get(name)
    if cutoff:
        x = signal.sosfilt(signal.butter(2, cutoff, fs=RATE, output="sos"), x, axis=0)
    if name.startswith("smash"):
        # Retain the bright contact above the room reflections. The nearby
        # microphone caught the strongest swing on take 4.
        contact = samples[CONTACTS[4] - 192:CONTACTS[4] - 192 + len(t)]
        layer = signal.sosfilt(signal.butter(2, [1050, 7400], fs=RATE,
                                             btype="bandpass", output="sos"),
                               contact, axis=0)
        if take != 4:
            x += .60 * layer * np.exp(-age / .025)[:, None]
        x *= (1 + .40 * np.exp(-age / .042))[:, None]
    x *= (np.clip(t / .003, 0, 1) * np.exp(-age / decay)
          * np.clip((.6 - t) / .09, 0, 1))[:, None]
    # Match the energy of the two attacks in mono (phone speakers). Use a
    # linked stereo gain and soft peak limit to preserve the room image.
    contact_rms = np.sqrt(np.mean(x[:960].mean(axis=1) ** 2))
    target = .34 if name == "smash" else .28
    x = peak * np.tanh(x * target / contact_rms)
    return np.rint(x * 32767).astype("<i2")


def main():
    samples = decode(Path(sys.argv[1]))
    demo = []
    for name, (takes, rate, attack, decay, peak) in BANK.items():
        for alt, take in enumerate(takes):
            pcm = render(samples, name, take, rate * (1 - .024 * alt), attack, decay, peak)
            suffix = "_b" if alt else ""
            write(f"assets/{name}{suffix}.wav", RATE, pcm)
            if not alt:
                demo.extend([pcm, np.zeros((7200, 2), dtype="<i2")])
    Path("models").mkdir(exist_ok=True)
    write("models/court-sounds.wav", RATE, np.concatenate(demo))


if __name__ == "__main__":
    main()
