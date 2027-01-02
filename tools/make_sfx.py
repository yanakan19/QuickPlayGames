#!/usr/bin/env python3
"""Synthesises the game sound effects into docs/audio/sfx/*.ogg.

Everything is made from sine waves and noise here: no recordings, so nothing to license.
Needs numpy, scipy and soundfile (pip). The same input gives the same waveform.

    python3 tools/make_sfx.py           write the files
    python3 tools/make_sfx.py --check   measure what is on disk
"""
import pathlib
import re
import sys
import zlib

import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

SR = 44100
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/audio/sfx"
PEAK = 0.85  # about -1.4 dBFS, leaving room for the encoder's overshoot
rng = np.random.default_rng(0)


def t(d):
    return np.arange(int(d * SR)) / SR


def decay(d, tau, attack=0.001):
    x = t(d)
    return np.exp(-x / tau) * np.minimum(1, x / attack)


def modes(d, *parts):
    """Damped sine waves, each (frequency, loudness, decay time)."""
    return sum(a * np.sin(2 * np.pi * f * t(d)) * decay(d, tau) for f, a, tau in parts)


def sweep(d, f0, f1):
    f = f0 * (f1 / f0) ** (t(d) / d)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def noise(d, lo=None, hi=None):
    x = rng.uniform(-1, 1, int(d * SR))
    if lo and hi:
        return sosfilt(butter(2, [lo, hi], "bandpass", fs=SR, output="sos"), x)
    if hi:
        return sosfilt(butter(2, hi, "lowpass", fs=SR, output="sos"), x)
    if lo:
        return sosfilt(butter(2, lo, "highpass", fs=SR, output="sos"), x)
    return x


def burst(d, tau, lo=None, hi=None, attack=0.001):
    return noise(d, lo, hi) * decay(d, tau, attack)


def hump(d, power=2.0):
    return np.sin(np.pi * t(d) / d) ** power


def mix(*layers):
    """Layers as (start seconds, samples), added into one."""
    n = max(int(at * SR) + len(x) for at, x in layers)
    out = np.zeros(n)
    for at, x in layers:
        i = int(at * SR)
        out[i : i + len(x)] += x
    return out


def phone(x, amount=1.0):
    """Phone speakers lose what is under 300 Hz: add overtones of the low notes so thuds still carry."""
    x = x / np.max(np.abs(x))
    return x + amount * sosfilt(butter(2, 450, "highpass", fs=SR, output="sos"), np.tanh(6 * x))


def wood():
    return mix((0, modes(0.14, (420, 1, 0.025), (1130, 0.55, 0.014), (2270, 0.25, 0.007))),
               (0, 0.6 * burst(0.03, 0.004, 800, 5000)))


def stone():
    return mix((0, modes(0.1, (1750, 1, 0.012), (3100, 0.6, 0.007), (690, 0.4, 0.016))),
               (0, 0.8 * burst(0.02, 0.002, 2000, 9000)))


def plastic():
    return mix((0, modes(0.09, (960, 1, 0.014), (1980, 0.45, 0.009), (3350, 0.2, 0.004))),
               (0, 0.45 * burst(0.02, 0.003, 1500, 7000)))


def pencil():
    d = 0.22
    grain = 0.6 + 0.4 * np.sin(2 * np.pi * 55 * t(d))
    return noise(d, 2500, 7500) * grain * hump(d, 0.8)


def cardFlip():
    return mix((0, noise(0.09, 1800, 8000) * hump(0.09, 3) * 0.6),
               (0.075, burst(0.05, 0.008, 900, 6000)))


def cardShuffle():
    return mix(*[(i * 0.028 + rng.uniform(0, 0.008), rng.uniform(0.5, 1) * burst(0.035, 0.006, 1200, 7500))
                 for i in range(16)])


def dice():
    at = [0, 0.07, 0.125, 0.19, 0.235, 0.3, 0.39]
    return mix(*[(s, (1 - i * 0.09) * mix((0, modes(0.06, (rng.uniform(1100, 1900), 0.6, 0.008))),
                                          (0, burst(0.03, 0.004, 1500, 7000))))
                 for i, s in enumerate(at)])


def bars(notes, gap, tau=0.06):
    return mix(*[(i * gap, modes(0.18, (f, 1, tau), (f * 3.93, 0.2, tau / 3))) for i, f in enumerate(notes)])


def ladder():
    return bars([523, 659, 784, 988, 1175], 0.07)


def snake():
    d = 0.55
    wobble = np.cumsum(520 * (0.32 ** (t(d) / d)) * (1 + 0.09 * np.sin(2 * np.pi * 14 * t(d)))) / SR
    return (np.sin(2 * np.pi * wobble) + 0.12 * noise(d, 3000, 8000)) * hump(d, 0.6)


def letterTap():
    return mix((0, modes(0.05, (1250, 1, 0.007), (2600, 0.3, 0.004))),
               (0, 0.25 * burst(0.012, 0.0015, 3000, 9000)))


def letterReveal():
    return mix((0, 0.5 * burst(0.04, 0.008, 700, 4000)),
               (0.01, modes(0.22, (880, 1, 0.06), (1320, 0.5, 0.05), (1760, 0.2, 0.03))))


def wrong():
    def buzz(f):
        x = t(0.1)
        wave = sum(np.sin(2 * np.pi * f * k * x) / k for k in (1, 3, 5, 7))
        return wave * hump(0.1, 0.3)

    return mix((0, buzz(196)), (0.12, buzz(147)))


def billiard():
    return mix((0, modes(0.07, (2650, 1, 0.007), (4300, 0.5, 0.005), (1400, 0.35, 0.01))),
               (0, 0.7 * burst(0.015, 0.0015, 2500, 10000)))


def pocket():
    return mix((0, modes(0.12, (230, 1, 0.035), (610, 0.4, 0.02))),
               (0, 0.4 * burst(0.03, 0.006, 300, 2500)),
               (0.1, 0.6 * modes(0.14, (150, 1, 0.04), (390, 0.3, 0.02))),
               (0.17, 0.3 * burst(0.12, 0.04, 150, 900)))


def puck():
    return mix((0, modes(0.09, (720, 1, 0.012), (1650, 0.8, 0.009), (3900, 0.35, 0.005))),
               (0, 0.8 * burst(0.02, 0.0025, 1000, 8000)))


def rail():
    return mix((0, modes(0.13, (175, 1, 0.03), (340, 0.45, 0.018))),
               (0, 0.5 * burst(0.035, 0.007, 200, 2000)))


def clang():
    ring = (523, 1, 0.22), (1318, 0.7, 0.17), (2093, 0.55, 0.12), (2960, 0.4, 0.08), (531, 0.5, 0.2)
    return mix((0, modes(0.65, *ring)), (0, 0.5 * burst(0.02, 0.003, 2000, 9000)))


def swish():
    d = 0.34
    return noise(d, 2200, 9000) * hump(d, 2) * (1 + 0.3 * np.sin(2 * np.pi * 31 * t(d)))


def bounce():
    return mix((0, sweep(0.14, 260, 110) * decay(0.14, 0.045)), (0, 0.3 * burst(0.03, 0.005, 300, 3000)))


def whoosh():
    d = 0.28
    low, high = noise(d, 300, 1400), noise(d, 1200, 5000)
    x = t(d) / d
    return (low * (1 - x) + high * x) * hump(d, 2.2)


def dartThud():
    return mix((0, modes(0.1, (190, 1, 0.025), (880, 0.25, 0.008))),
               (0, 0.6 * burst(0.025, 0.004, 1000, 6000)))


def arrowThud():
    d = 0.3
    quiver = 1 + 0.8 * np.sin(2 * np.pi * 34 * t(d))
    return mix((0, modes(0.12, (130, 1, 0.035), (410, 0.4, 0.018))),
               (0, 0.5 * burst(0.03, 0.005, 700, 4500)),
               (0.02, 0.35 * np.sin(2 * np.pi * 245 * t(d)) * quiver * decay(d, 0.08)))


def pins():
    hits = [(0.0, 1.0)] + [(rng.uniform(0.02, 0.3), rng.uniform(0.3, 0.8)) for _ in range(11)]
    out = []
    for at, a in hits:
        f = rng.uniform(650, 1250)
        out.append((at, a * modes(0.1, (f, 1, 0.022), (f * 2.7, 0.5, 0.01))))
        out.append((at, a * 0.5 * burst(0.025, 0.004, 1000, 7000)))
    out.append((0, 0.5 * burst(0.4, 0.12, 80, 500)))
    return mix(*out)


def putt():
    return mix((0, modes(0.12, (1480, 1, 0.018), (2900, 0.3, 0.009), (520, 0.3, 0.02))),
               (0, 0.3 * burst(0.012, 0.002, 2000, 8000)))


def kick():
    return mix((0, sweep(0.18, 190, 62) * decay(0.18, 0.055)), (0, 0.7 * burst(0.05, 0.01, 150, 2500)))


def save():
    return mix((0, sweep(0.14, 160, 80) * decay(0.14, 0.04)),
               (0, 1.2 * burst(0.09, 0.022, 500, 3500)),
               (0.05, 0.4 * burst(0.08, 0.02, 300, 1500)))


def splash():
    body = burst(0.45, 0.11, 500, 6000, attack=0.012)
    drops = [(rng.uniform(0.05, 0.35), 0.25 * sweep(0.035, f, f * 2.2) * hump(0.035))
             for f in rng.uniform(350, 1100, 9)]
    return mix((0, body), (0, 0.7 * sweep(0.09, 500, 160) * decay(0.09, 0.03)), *drops)


def boom(d, tau):
    return mix((0, 1.6 * burst(d, tau, hi=420, attack=0.003)),
               (0, 0.9 * sweep(d, 110, 34) * decay(d, tau * 0.9, 0.003)),
               (0, 0.5 * burst(d, tau / 4, 500, 5000)))


def cannon():
    return mix((0, boom(0.55, 0.13)), (0, 0.9 * burst(0.03, 0.006, 900, 9000)))


def explosion():
    crackle = [(rng.uniform(0.08, 0.6), rng.uniform(0.1, 0.35) * burst(0.03, 0.006, 600, 5000))
               for _ in range(18)]
    return mix((0, boom(0.95, 0.24)), *crackle)


def crash():
    glass = [(rng.uniform(0.02, 0.3), rng.uniform(0.08, 0.2) * modes(0.12, (f, 1, 0.025)))
             for f in rng.uniform(2800, 7500, 14)]
    metal = modes(0.45, (233, 0.8, 0.09), (617, 0.6, 0.07), (1043, 0.45, 0.06), (1710, 0.3, 0.05))
    return mix((0, metal), (0, 1.4 * burst(0.4, 0.07, 200, 4500)),
               (0, sweep(0.2, 130, 45) * decay(0.2, 0.06)), *glass)


def squish():
    d = 0.2
    wet = noise(d, 300, 2800) * (1 + 0.9 * np.sin(2 * np.pi * 42 * t(d))) * decay(d, 0.055, 0.006)
    return mix((0, wet), (0, 0.6 * sweep(0.1, 420, 130) * decay(0.1, 0.03)))


def brick():
    return mix((0, modes(0.11, (680, 1, 0.018), (1510, 0.6, 0.012))),
               (0, 0.9 * burst(0.1, 0.02, 900, 6500)))


def flap():
    d = 0.11
    return noise(d, 150, 1600) * hump(d, 2) + 0.3 * sweep(d, 260, 420) * hump(d, 2)


def clockStop():
    click = burst(0.018, 0.002, 1500, 8000)
    return mix((0, click), (0.055, click * 0.7), (0.055, 0.8 * modes(0.35, (1568, 1, 0.09), (3136, 0.2, 0.05))))


# Most important first: the order to upload in if the month's quota is short.
EFFECTS = [
    wood, explosion, letterTap, letterReveal, billiard, splash, cannon, pencil, crash, cardFlip,
    plastic, puck, stone, wrong, pins, squish, pocket, dartThud, arrowThud, kick,
    swish, dice, ladder, snake, whoosh, putt, rail, clang, save, brick,
    cardShuffle, bounce, clockStop, flap,
]


# Mostly low notes, which a phone would not play without help.
THUDS = {"pocket", "rail", "bounce", "dartThud", "arrowThud", "kick", "save", "cannon", "explosion", "crash"}


def finish(x, name=""):
    if name in THUDS:
        x = phone(x)
    x = x - np.mean(x)
    head, tail = int(0.0015 * SR), int(0.012 * SR)
    x[:head] *= np.linspace(0, 1, head)
    x[-tail:] *= np.linspace(1, 0, tail) ** 2
    # a few silent milliseconds keep the encoder from smearing a sharp start into sample 0
    x = np.concatenate([np.zeros(int(0.004 * SR)), x / np.max(np.abs(x)) * PEAK])
    return x.astype(np.float32)


def write():
    global rng
    OUT.mkdir(parents=True, exist_ok=True)
    for make in EFFECTS:
        name = make.__name__
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        sf.write(OUT / f"{name}.ogg", finish(make(), name), SR, format="OGG", subtype="VORBIS")
    check()


def check():
    bad = 0
    print("name          secs  peak  first  last  centroid_Hz  bytes")
    for make in EFFECTS:
        path = OUT / f"{make.__name__}.ogg"
        x, sr = sf.read(path)
        spec = np.abs(np.fft.rfft(x))
        centre = np.sum(spec * np.fft.rfftfreq(len(x), 1 / sr)) / np.sum(spec)
        secs, peak = len(x) / sr, np.max(np.abs(x))
        ok = x.ndim == 1 and 0.02 < secs < 1.2 and 0.6 < peak < 1 and abs(x[0]) < 0.03 and abs(x[-1]) < 0.03
        bad += not ok
        print(f"{path.stem:12} {secs:5.2f} {peak:5.2f} {abs(x[0]):6.3f} {abs(x[-1]):5.3f} {centre:9.0f} "
              f"{path.stat().st_size:8}{'' if ok else '  BAD'}")
    table = (ROOT / "src/client/Ui/Sound.luau").read_text().split("local IDS")[1].split("\n}")[0]
    named = set(re.findall(r"^\t(\w+) = ", table, re.M))
    for name in sorted(named ^ {make.__name__ for make in EFFECTS}):
        print(f"{name}: in only one of Sound.luau and this script")
        bad += 1
    print(f"{len(EFFECTS)} files, {bad} bad")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    check() if "--check" in sys.argv else write()
