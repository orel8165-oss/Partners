"""Synthesises every sound and the music from maths, so nothing is licensed from anyone. Run: python3 build.py"""
import os, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
import numpy as np
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/audio/")
R = np.random.default_rng(42)
tt = lambda s: np.arange(int(s * SR)) / SR


def noise(s, lo, hi, slope=0., loop=True):
    """Noise shaped in the frequency domain. It wraps round without a click."""
    n = int(s * SR); f = np.fft.rfftfreq(n, 1 / SR); g = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4) * np.maximum(f, 20) ** slope
    x = np.fft.irfft(g * np.exp(2j * np.pi * R.random(len(f))), n); return x / np.abs(x).max()


def env(n, a, d, p=3.):
    t = np.arange(n) / SR; return np.minimum(t / max(a, 1e-4), 1) * np.exp(-np.maximum(t - a, 0) * p / d)


def add(buf, at, x, g=1., wrap=True):
    i = int(at * SR)
    if wrap: np.add.at(buf, (np.arange(len(x)) + i) % len(buf), x * g)
    else: x = x[:max(0, len(buf) - i)]; buf[i:i + len(x)] += x * g


def reverb(x, sec=1.8, mix=.3, hi=5000, wrap=False):
    n = int(sec * SR); t = np.arange(n) / SR; out = []
    X = x if x.ndim == 2 else np.stack([x, x], 1)
    for c in range(2):
        ir = R.standard_normal(n) * np.exp(-t * 5.5 / sec); F = np.fft.rfftfreq(n, 1 / SR); ir = np.fft.irfft(np.fft.rfft(ir) / (1 + (F / hi) ** 2), n); ir /= np.sqrt((ir ** 2).sum())
        m = len(X) + n; y = np.fft.irfft(np.fft.rfft(X[:, c], m) * np.fft.rfft(ir, m), m)
        w = y[:len(X)].copy()
        if wrap: w[:n] += y[len(X):len(X) + n][:len(w[:n])]
        out.append(w)
    return X * (1 - mix) + np.stack(out, 1) * mix


def save(name, x, peak=.85, q=4):
    x = x / max(np.abs(x).max(), 1e-9) * peak; x = x if x.ndim == 2 else x[:, None]
    p = tempfile.mktemp(".raw"); (x * 32767).astype("<i2").tofile(p)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", str(x.shape[1]), "-i", p, "-c:a", "libvorbis", "-q:a", str(q), OUT + name + ".ogg"], check=True); os.remove(p)


hz = lambda m: 440 * 2 ** ((m - 69) / 12)


def pad(ms, dur, bright=3., vib=.15):
    t = tt(dur + 2.5); x = np.zeros((len(t), 2))
    for m in ms:
        for side, det in ((0, -.07), (1, .07), (0, .03), (1, -.03)):
            f = hz(m + det); ph = 2 * np.pi * f * t + vib * np.sin(2 * np.pi * (.17 + .05 * side) * t + m)
            for h in range(1, 9): x[:, side] += np.sin(ph * h + h * m) * h ** -1. * np.exp(-h / bright)
    e = np.minimum(t / 1.6, 1) * np.minimum(np.maximum(dur + 2.5 - t, 0) / 2.5, 1); return x * (np.sin(e * np.pi / 2) ** 2)[:, None] / len(ms)


def piano(m, dur=3., v=1.):
    t = tt(dur); f = hz(m); x = sum(np.sin(2 * np.pi * f * h * np.sqrt(1 + .0004 * h * h) * t + h) * h ** -1.25 * np.exp(-t * (1.1 + .55 * h) * (f / 220) ** .35) for h in range(1, 10))
    k = R.standard_normal(len(t)) * np.exp(-t * 160) * .12; return (x + k) * np.minimum(t / .004, 1) * np.minimum((dur - t) / .3, 1) * v


def pluck(m, dur=1.2, v=1.):
    t = tt(dur); f = hz(m); return sum(np.sin(2 * np.pi * f * h * t) * (1 / h if h % 2 else .35 / h) * np.exp(-t * (4 + 2.2 * h)) for h in range(1, 8)) * np.minimum(t / .003, 1) * v


def kick(v=1.): t = tt(.35); return np.sin(2 * np.pi * (48 * t + 5.5 * (1 - np.exp(-t * 32)))) * np.exp(-t * 11) * v
def hat(v=1.): x = noise(.09, 6000, 14000); return x * np.exp(-np.arange(len(x)) / SR * 55) * v
def bass(m, dur, v=1.): t = tt(dur); f = hz(m); return sum(np.sin(2 * np.pi * f * h * t) / h ** 1.2 * np.exp(-t * h * .9) for h in range(1, 7)) * np.minimum(t / .008, 1) * np.minimum((dur - t) / .05, 1) * v


def song(name, bpm, bars, chords, melody, drums=0, arp=0, pulse=False, bright=3., melody_i=piano):
    beat = 60 / bpm; L = bars * 4 * beat; out = np.zeros((int(L * SR), 2))
    def put(at, x, g=1., pan=0.):
        x = x if x.ndim == 2 else np.stack([x * (1 - pan) ** .5, x * (1 + pan) ** .5], 1)
        for c in (0, 1): add(out[:, c], at, x[:, c], g)
    per = bars / len(chords) * 4 * beat
    for i, ch in enumerate(chords):
        put(i * per, pad(ch, per, bright), .85); root = ch[0] - 12 if ch[0] > 44 else ch[0]
        n = int(round(per / beat))
        if pulse:
            for k in range(n * 2): put(i * per + k * beat / 2, bass(root, beat * .46), .34 if k % 2 else .46)
        else: put(i * per, bass(root, min(per, 3.5)), .35)
        if arp:
            for k in range(n * arp): m = ch[1:][[0, 1, 2, 1, 2, 0][k % 6] % (len(ch) - 1)] + 12; put(i * per + k * beat / arp, pluck(m, .9), .13 + .05 * (k % arp == 0), .5 * np.sin(k * .7))
    for b, m, v in melody: put(b * beat, melody_i(m, 3.2), .3 * v, -.15)
    for k in range(bars * 4):
        if drums >= 1 and k % (2 if drums == 1 else 1) == 0: put(k * beat, kick(), .55)
        if drums >= 2:
            for h in (0, .5): put((k + h) * beat, hat(), .10 if h else .05, .3)
            if k % 4 == 3: put((k + .75) * beat, kick(), .3)
    save(name, reverb(out, 2.4, .3, 4200, wrap=True), .7, 3)


def mel(s):
    """'beat:note' pairs. Notes are midi numbers."""
    return [(float(a), int(b), .8 + .3 * R.random()) for a, b in (p.split(":") for p in s.split())]


Dm, Bb, F, C, Gm, A = [38, 57, 62, 65], [34, 58, 62, 65], [41, 57, 60, 65], [36, 55, 60, 64], [43, 58, 62, 67], [33, 57, 61, 64]
# Ethan: four slow falling notes. Noah: the same notes, turned upside down and quick.
ETHAN = "0:69 2:65 3:64 4:62 8:65 10:62 11:60 12:57 16:69 18:65 19:67 20:69 24:72 26:69 28:65"
NOAH = "0:62 .5:64 1:65 2.5:69 4:72 4.5:69 5:65 8:62 8.5:64 9:65 10.5:67 12:69 16:74 16.5:72 17:69 18.5:65 20:67 24:65 24.5:64 25:62 28:57"


def jobs():
    song_jobs = [lambda: song("mus_walk", 66, 8, [Dm, Bb, F, C], mel(ETHAN), bright=2.2),
                 lambda: song("mus_vault", 84, 8, [Dm, Gm, Bb, A], mel(NOAH), arp=2, bright=1.8, melody_i=pluck),
                 lambda: song("mus_street", 92, 8, [Dm, Dm, Bb, A], [], drums=1, arp=2, pulse=True, bright=2.4),
                 lambda: song("mus_run", 128, 16, [Dm, Bb, F, C, Gm, Bb, A, A], mel(" ".join(f"{float(p.split(':')[0]) * 2}:{p.split(':')[1]}" for p in ETHAN.split())), drums=2, arp=4, pulse=True, bright=3.2),
                 lambda: song("mus_home", 60, 8, [F, C, Bb, F], mel("0:69 2:72 3:69 4:67 8:65 10:69 11:67 12:65 16:65 16.5:67 17:69 20:72 24:69 26:67 28:65"), bright=2.5)]
    for j in song_jobs: j()

    # places
    r = noise(12, 500, 9000, -.35); drops = np.zeros(12 * SR)
    for _ in range(1500): f = R.uniform(1800, 5200); n = int(.02 * SR); add(drops, R.uniform(0, 12), np.sin(2 * np.pi * f * np.arange(n) / SR) * np.exp(-np.arange(n) / SR * 300), R.uniform(.02, .2) ** 1.5)
    save("rain", np.stack([r + drops * .8, np.roll(r, 7777) + np.roll(drops, 99999) * .8], 1), .5)
    c = noise(16, 40, 420, -.6) + .25 * noise(16, 300, 1600, -.3) * (1 + .6 * np.sin(2 * np.pi * np.arange(16 * SR) / SR / 8)); save("city", np.stack([c, np.roll(c, SR * 5)], 1), .6)
    t = tt(8); h = sum(np.sin(2 * np.pi * 50 * k * t) / k ** 1.3 for k in (1, 2, 3, 4, 6)) + .5 * noise(8, 60, 300); dr = np.zeros(len(t))
    for k in range(9): f = R.uniform(700, 1500); n = int(.3 * SR); u = np.arange(n) / SR; add(dr, R.uniform(0, 8), np.sin(2 * np.pi * (f + 900 * u) * u) * np.exp(-u * 22), R.uniform(.5, 1.5))
    save("vault", reverb(h * .35 + dr, 2.5, .5, wrap=True), .5)
    # engine: one second of firing pulses. The game changes its pitch
    t = tt(2); e = sum(np.sin(2 * np.pi * 40 * k * t + k * k) * a for k, a in zip((1, 2, 3, 4, 5, 6, 8, 10, 12), (.5, 1, .35, .7, .2, .4, .3, .2, .15))); save("engine", np.tanh(e * .9 + .25 * noise(2, 80, 900)), .7)
    t = tt(4); f = 700 + 380 * np.sin(2 * np.pi * t / 4 - np.pi / 2); s = np.sin(2 * np.pi * np.cumsum(f) / SR); save("siren", np.tanh(s * 1.8 + .4 * np.sin(4 * np.pi * np.cumsum(f) / SR)), .5)
    save("tyres", noise(4, 200, 3000, -.3), .6)
    k = noise(2, 700, 2300); t = tt(2); save("skid", k * .5 + np.sin(2 * np.pi * 870 * t + 3 * np.sin(2 * np.pi * 31 * t)) * .25, .6)
    # one-shots
    for i in range(4):
        x = noise(.22, 90, 1700, -.3); n = len(x); save(f"step{i}", x * env(n, .004, .07) + .5 * np.roll(noise(.22, 600, 4000), 0) * env(n, .03, .05), .7)
        x = noise(.3, 300, 6500, -.1); u = np.arange(len(x)) / SR; save(f"splash{i}", x * env(len(x), .006, .11) + np.sin(2 * np.pi * (500 + 1500 * u) * u) * env(len(x), .03, .05) * .2, .7)
    for i, (a, b) in enumerate(((392, 494), (311, 370), (440, 554))): t = tt(.7); save(f"horn{i}", reverb(np.tanh(sum(np.sin(2 * np.pi * (a * k) * t) + np.sin(2 * np.pi * b * k * t) for k in (1, 2, 3)) * .5) * np.minimum(t / .02, 1) * np.minimum((.7 - t) / .06, 1), .9, .25), .6)
    x = noise(2.4, 50, 5000, -.45) * env(int(2.4 * SR), .002, .5); g = np.zeros(len(x))
    for _ in range(70): n = int(.12 * SR); u = np.arange(n) / SR; add(g, abs(R.normal(.1, .35)), np.sin(2 * np.pi * R.uniform(2200, 7800) * u) * np.exp(-u * 45), R.uniform(.02, .16), False)
    save("crash", reverb(np.tanh(x * 3) + g, 1.4, .3), .95)
    x = noise(6, 25, 260, -.7); save("thunder", reverb(x * env(len(x), .05, 3.2) * (1 + .6 * noise(6, 1, 5)), 3, .5), .9)
    t = tt(.09); save("tap", np.sin(2 * np.pi * 620 * t) * np.exp(-t * 60), .35)
    t = tt(.5); save("ok", np.sin(2 * np.pi * 587 * t) * np.exp(-t * 9) + np.sin(2 * np.pi * 880 * np.maximum(t - .09, 0)) * (t > .09) * np.exp(-np.maximum(t - .09, 0) * 9), .4)
    t = tt(.35); save("swap", noise(.35, 300, 2400) * np.sin(np.pi * t / .35) ** 2 * .6 + np.sin(2 * np.pi * (180 + 500 * t) * t) * np.sin(np.pi * t / .35), .4)
    x = noise(.35, 120, 3500, -.3); save("clunk", reverb(x * env(len(x), .001, .06) + .8 * np.sin(2 * np.pi * 95 * tt(.35)) * env(len(x), .001, .12), .8, .3), .8)
    t = tt(3.2); save("power", reverb(np.sin(2 * np.pi * np.cumsum(50 + 50 * np.minimum(t / 1.6, 1)) / SR) * np.minimum(t / 1.2, 1) * np.minimum((3.2 - t) / .8, 1) + .5 * sum(np.sin(2 * np.pi * f * t) * np.exp(-np.maximum(t - d, 0) * 3) * (t > d) for f, d in ((440, 1.5), (554, 1.65), (659, 1.8))), 1.5, .35), .7)
    t = tt(3); save("halo", reverb(sum(np.sin(2 * np.pi * hz(m) * np.maximum(t - d, 0)) * (t > d) * np.minimum(np.maximum(t - d, 0) / .01, 1) * np.exp(-np.maximum(t - d, 0) * 2.4) for m, d in ((74, 0), (81, .32), (78, .64))), 2, .4), .5)
    x = noise(.16, 900, 3200); save("radio", x * np.minimum(np.arange(len(x)) / 200, 1) * env(len(x), .01, .12), .3)
    t = tt(1.5); save("creak", np.tanh(np.sin(2 * np.pi * np.cumsum(140 + 50 * np.sin(2 * np.pi * 1.1 * t) + 22 * noise(1.5, 2, 20)) / SR) * 3) * noise(1.5, 300, 2600) * np.sin(np.pi * t / 1.5), .6)
    x = noise(.5, 1500, 12000); save("spark", x * (R.random(len(x)) > .6) * env(len(x), .001, .12) + x * np.roll(env(len(x), .001, .05), 7000), .5)
    x = noise(.5, 70, 1400, -.3); save("door", x * env(len(x), .002, .09) + np.roll(x * env(len(x), .002, .05), 3500) * .5, .8)
    t = tt(.5); save("bad", np.sin(2 * np.pi * 160 * t) * np.exp(-t * 8) + .5 * np.sin(2 * np.pi * 170 * t) * np.exp(-t * 8), .45)


if __name__ == "__main__":
    jobs()
