#!/usr/bin/env python3
"""Make the reel sound effects from maths: nothing downloaded, no licence to track. Needs numpy.

    python3 reels/make_sfx.py <folder>
"""
import os, sys, wave
import numpy as np

SR = 48000
rng = np.random.default_rng(7)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def noise(sec, smooth=1):
    return np.convolve(rng.uniform(-1, 1, len(t(sec))), np.ones(smooth) / smooth, "same")


def sweep(f0, f1, sec):
    return np.sin(2 * np.pi * np.cumsum(np.linspace(f0, f1, len(t(sec)))) / SR)


def hit(f, sec, decay):
    return sweep(f, f * 0.5, sec) * np.exp(-t(sec) * decay)


def steps():
    out = np.zeros(len(t(1.2)))
    for start in (0.0, 0.4, 0.8):
        s = hit(110, 0.18, 28) + noise(0.18, 40) * np.exp(-t(0.18) * 40)
        i = int(start * SR)
        out[i : i + len(s)] += s
    return out


CUES = {
    "whoosh": noise(0.35, 12) * np.sin(np.pi * t(0.35) / 0.35) ** 2,
    "poof": noise(0.4, 30) * np.exp(-t(0.4) * 10),
    "boom": hit(70, 1.0, 4) + noise(1.0, 60) * np.exp(-t(1.0) * 8),
    "thud": hit(120, 0.3, 18),
    "rise": sweep(150, 900, 1.5) * (t(1.5) / 1.5) ** 2,
    "ding": np.sin(2 * np.pi * 1320 * t(0.8)) * np.exp(-t(0.8) * 6),
    "sparkle": sum(np.sin(2 * np.pi * f * t(0.7)) * np.exp(-t(0.7) * d) for f, d in ((2093, 7), (2637, 5), (3136, 4))),
    "alarm": np.sign(np.sin(2 * np.pi * np.cumsum(700 + 250 * np.sign(np.sin(2 * np.pi * 3 * t(1.2)))) / SR)),
    "click": noise(0.03, 3) * np.exp(-t(0.03) * 150),
    "pop": sweep(400, 900, 0.08) * np.exp(-t(0.08) * 30),
    "footsteps": steps(),
}

if len(sys.argv) != 2:
    sys.exit(__doc__)
os.makedirs(sys.argv[1], exist_ok=True)
for name, x in CUES.items():
    pcm = (x / np.max(np.abs(x)) * 0.8 * 32767).astype("<i2")
    with wave.open(os.path.join(sys.argv[1], name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
print(f"{len(CUES)} sounds in {sys.argv[1]}")
