#!/usr/bin/env python3
"""Cuts the recorded takes into one file per line. Usage: python3 tools/voice/split.py <folder with the takes>

takes.json lists, for every take, its ElevenLabs id and where each line starts and ends, in seconds, from the word timings.
Each cut is moved to the quietest spot between two lines. Lines are trimmed and brought to the same loudness.
Needs ffmpeg and numpy.
"""
import json, pathlib, subprocess, sys
import numpy as np

SR = 44100
LOUD = -20.0  # dB, over the parts with speech
PEAK = 10 ** (-1.5 / 20)
here = pathlib.Path(__file__).resolve().parent
out = here.parent.parent / "game/assets/voice/he"
out.mkdir(parents=True, exist_ok=True)


def level(x, w=int(SR * 0.02), hop=int(SR * 0.005)):
    p = np.concatenate([[0], np.cumsum(x.astype(np.float64) ** 2)])
    i = np.arange(0, max(1, len(x) - w), hop)
    return i, np.sqrt((p[np.minimum(i + w, len(x))] - p[i]) / w) + 1e-9


for name, take in json.load(open(here / "takes.json"))["takes"].items():
    src = pathlib.Path(sys.argv[1]) / f"{name}.mp3"
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", src, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                                     capture_output=True, check=True).stdout, np.float32)
    at, lev = level(x)
    lines = list(take["lines"].items())
    cuts = [0]
    for (_, a), (_, b) in zip(lines, lines[1:]):
        m = (at > (a[1] - 0.16) * SR) & (at < (b[0] + 0.16) * SR)
        i = np.flatnonzero(m)[np.argmin(lev[m])]
        cuts.append(int(at[i] + SR * 0.01))
        if lev[i] > 0.01:
            print(f"CHECK {name}: no clean gap after {_} ({20 * np.log10(lev[i]):.0f} dB)")
    cuts.append(len(x))
    for (key, t), a, b in zip(lines, cuts, cuts[1:]):
        y = x[a:b]
        i, l = level(y)
        loud = np.flatnonzero(l > l.max() * 0.022)
        y = y[max(0, i[loud[0]] - int(SR * 0.02)):i[loud[-1]] + int(SR * 0.07)].copy()
        f = int(SR * 0.012)
        y[:f] *= np.linspace(0, 1, f)
        y[-f:] *= np.linspace(1, 0, f)
        _, l = level(y)
        y *= 10 ** (LOUD / 20) / np.sqrt(np.mean(l[l > l.max() * 0.1] ** 2))
        over = np.abs(y).max() / PEAK
        if over > 1:  # soften the few highest peaks instead of turning the whole line down
            k = PEAK * 0.6
            m = np.abs(y) > k
            y[m] = np.sign(y[m]) * (k + (PEAK - k) * np.tanh((np.abs(y[m]) - k) / (PEAK - k)))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                        out / f"{key}.ogg"], input=y.astype(np.float32).tobytes(), check=True)
        print(f"{key:28} {len(y) / SR:5.2f} s, timed {t[1] - t[0]:.2f}, peak over by {20 * np.log10(over):.1f} dB")
