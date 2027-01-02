"""Neutral floor boards, plaster and tiles for the story's indoor places. The colour comes from the shape, the texture only adds grain. Run: python3 settex.py"""
import os
import numpy as np
from scipy.ndimage import gaussian_filter as G
from PIL import Image
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/sets/"); N = 512; R = np.random.default_rng(4)
def n(a, b=None): x = G(R.standard_normal((N, N)), (a, b or a), mode="wrap"); return x / x.std()
def out(name, a, h, k):
    big = np.clip(.5 + .16 * n(60), 0, 1); a = np.clip(a, 0, 1); a = a if a.ndim == 3 else np.repeat(a[..., None], 3, 2); Image.fromarray((np.concatenate([a, big[..., None]], 2) * 255).astype("u1")).save(O + name + ".png")
    gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; v = np.stack([-gx, gy, np.ones_like(h)], 2); v /= np.linalg.norm(v, axis=2, keepdims=True); Image.fromarray(((v * .5 + .5) * 255).astype("u1")).save(O + name + "_n.png")
# eight boards side by side, each cut once, running along v
g = .8 + .035 * n(14, 1.2) + .03 * n(40, 2.5); h = .02 * n(14, 1.2); W = N // 8
for i in range(8):
    c = int(R.integers(40, N - 40)); s = slice(i * W, (i + 1) * W)
    for a, b in ((0, c), (c, N)): g[a:b, s] *= R.uniform(.82, 1.08)
    g[:, i * W:i * W + 2] *= .45; h[:, i * W:i * W + 3] -= .8; g[c:c + 2, s] *= .5; h[c:c + 2, s] -= .8
t = np.stack([g, g * .985, g * .96], 2); out("wood", t, G(h, .8, mode="wrap"), 1.2)
out("plaster", .86 + .012 * n(1.2) + .018 * n(22), .05 * n(3) + .12 * n(9), .8)
a = .86 + .015 * n(8); h = .02 * n(4); q = N // 4; m = np.minimum(np.arange(N) % q, q - np.arange(N) % q); e = np.minimum(m[:, None], m[None]); a *= np.repeat(np.repeat(R.uniform(.93, 1.05, (4, 4)), q, 0), q, 1); a = np.where(e < 2.5, a * .6, a); out("tile", a, h + np.clip(e / 4, 0, 1), 1.)
