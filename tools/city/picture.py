"""Draws the picture behind the map: every building, street, tree and pier of the real city, seen from slightly south.
North is up. Called by city.py, so the map always matches the world."""
import colorsys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import build as B

X0, X1, Z0, Z1, S, K = -470., 390., -940., 240., 2.5, 2      # metres covered, pixels for a metre, and drawn this many times larger
LIFT = .17                                                    # how far a roof is moved up for each metre of height
TINT = dict(west=(226, 164, 108), downtown=(128, 158, 186), civic=(222, 200, 150), neon=(178, 122, 206), dock=(186, 120, 92), tower=(150, 196, 220), kiosk=(226, 164, 108), box=(150, 110, 90), crane=(226, 156, 60), planet=(0, 0, 0))


def draw(built, flat):
    s = S * K; W, H = int((X1 - X0) * s), int((Z1 - Z0) * s); R = np.random.default_rng(5)
    P = lambda x, z, y=0.: ((x + B.bend(z) * float(B.hold(x)) - X0) * s, (z - Z0) * s - y * LIFT * s)
    poly = lambda x0, x1, z0, z1, y=0.: [P(x0, z0, y), P(x1, z0, y), P(x1, z1, y), P(x0, z1, y)]
    # water: deeper away from the shore
    im = Image.new("RGB", (W, H), (20, 50, 72)); d = ImageDraw.Draw(im)
    land = [(-352, -712, 330 + 60, 174)]
    sh = Image.new("L", (W, H), 0); q = ImageDraw.Draw(sh); q.rectangle([*P(-356, -716), *P(400, 178)], fill=255); q.rectangle([0, 0, W, P(0, -900)[1]], fill=255); sh = sh.resize((W // 16, H // 16)).filter(ImageFilter.GaussianBlur(9)).resize((W, H)); im = Image.composite(Image.new("RGB", (W, H), (52, 112, 132)), im, sh); d = ImageDraw.Draw(im)
    for _ in range(900):  # small waves
        x, z = R.uniform(X0, X1), R.uniform(Z0, Z1); a, b = P(x, z) if abs(x) > 60 else P(x, z); l = R.uniform(3, 9) * s; d.line((a, b, a + l, b), fill=(64, 122, 142), width=K)
    d.rectangle([0, 0, W, P(0, -902)[1]], fill=(66, 74, 66)); d.rectangle([*P(-352, -712), *P(400, 173)], fill=(58, 66, 76))
    ease = [P(-352, z) for z in np.arange(-712, 174, 6)]; wave = [(x - (6 + 5 * np.sin(i * .5)) * s, y) for i, (x, y) in enumerate(ease)]; d.polygon(wave + ease[::-1], fill=(206, 184, 140)); d.line(wave, fill=(226, 238, 236), width=3 * K)
    for f in flat:
        if f[0] == "sand": d.polygon(poly(f[1], f[2], f[3], f[4]), fill=(214, 190, 142))
        if f[0] in ("dock", "walk", "plaza"): d.polygon(poly(*f[1:5]), fill=dict(dock=(92, 90, 92), walk=(122, 120, 114), plaza=(118, 126, 134))[f[0]])
    AV, ST = B.JUNCTIONS and [-300., -160., 0., 160., 300.], [115.] + B.JUNCTIONS
    # pavement of every block, tinted by district
    for c, (a, b) in enumerate(zip(AV, AV[1:])):
        for n, m in zip(ST, ST[1:]):
            zz = np.linspace(m + 6, n - 6, 20); d.polygon([P(a + 7, z) for z in zz] + [P(b - 7, z) for z in zz[::-1]], fill=[(104, 92, 82), (84, 92, 102), (84, 92, 102), (90, 78, 104)][c])
    # streets, with pale edges and centre lines
    road, edge, line = (196, 200, 204), (40, 46, 54), (128, 134, 140)
    paths = [([P(X, z) for z in np.arange(121, -697 if X else -900, -5.)], 14) for X in AV] + [([P(-307, z), P(307, z)], 12) for z in ST]
    for w, c in ((3.2, edge), (0, road)):
        for p, k in paths: d.line(p, fill=c, width=int((k + w) * s), joint="curve")
    for p, k in paths:
        L = [p[0]]
        for a, b in zip(p, p[1:]): n = max(1, int(np.hypot(b[0] - a[0], b[1] - a[1]) / (3 * s))); L += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(1, n + 1)]
        for i in range(0, len(L) - 1, 2): d.line((*L[i], *L[i + 1]), fill=line, width=max(1, int(.45 * s)))
    for X in AV:  # crossings
        for z in ST:
            for t in (-1, 1):
                for u in np.arange(-6, 6.1, 1.9):
                    if not (z == 115 and t > 0) and not (z == -690 and t < 0 and X): d.polygon(poly(X + u - .45, X + u + .45, z + t * 8.5 - 1.3, z + t * 8.5 + 1.3), fill=(238, 240, 240))
                for u in np.arange(-5, 5.1, 1.9):
                    if not (X == -300 and t < 0) and not (X == 300 and t > 0): d.polygon(poly(X + t * 9.4 - 1.3, X + t * 9.4 + 1.3, z + u - .45, z + u + .45), fill=(238, 240, 240))
    a = P(-9.6, -862)[1]; b = P(0, -712)[1]; d.rectangle([P(-9.6, -780)[0], a, P(-7, -780)[0], b], fill=(150, 156, 160)); d.rectangle([P(7, -780)[0], a, P(9.6, -780)[0], b], fill=(150, 156, 160))
    for t in (-750., -824.): d.polygon(poly(-13, 13, t - 2, t + 2), fill=(226, 228, 228)); [d.line((*P(s_ * 10.5, t), *P(s_ * 10.5, t + e * 35)), fill=(226, 228, 228), width=K * 2) for s_ in (-1, 1) for e in (-1, 1)]
    for f in flat:
        if f[0] == "lawn": d.polygon(poly(*f[1:5]), fill=(98, 130, 78))
        if f[0] == "plank":
            d.polygon(poly(*f[1:5]), fill=(168, 128, 88))
            for x in np.arange(f[1], f[2], 2.): d.line((*P(x, f[3]), *P(x, f[4])), fill=(146, 108, 72), width=K)
        if f[0] == "ship": x0, x1, a, b = f[1:5]; d.polygon([P(x0, a), P(x1, a), P(x1 + 13, (a + b) / 2), P(x1, b), P(x0, b)], fill=(150, 66, 48), outline=(40, 34, 38)); [d.polygon(poly(x, x + 11, a + 2.5, b - 2.5), fill=c) for x, c in zip(np.arange(x0 + 20, x1 - 8, 13.), [(176, 96, 62), (70, 110, 140), (196, 156, 76), (110, 130, 124)] * 4)]
    circ = lambda x, z, r, c, o=None: d.ellipse([P(x, z)[0] - r * s, P(x, z)[1] - r * s, P(x, z)[0] + r * s, P(x, z)[1] + r * s], fill=c, outline=o, width=K)
    for f in flat:
        if f[0] == "round": circ(f[1], f[2], f[3], tuple(int(f[4][i:i+2], 16) for i in (1, 3, 5)), (70, 72, 74))
        if f[0] == "pool": circ(f[1], f[2], f[3] + 5, (172, 166, 152)); circ(f[1], f[2], f[3], (92, 176, 204), (220, 216, 204)); circ(f[1], f[2], 2.4, (226, 240, 244))
        if f[0] == "dot": circ(f[1], f[2], f[3], tuple(int(f[4][i:i+2], 16) for i in (1, 3, 5)))
    # shadows fall to the north east, in one soft layer
    sh = Image.new("L", (W, H), 0); q = ImageDraw.Draw(sh)
    for x0, x1, z0, z1, h, _, w in built:
        if w == "planet": continue
        k = min(h, 60) * .22; c = [P(x0, z0), P(x1, z0), P(x1, z1), P(x0, z1)]; m = [(a + k * s, b - k * .35 * s) for a, b in c]
        for i in range(4): q.polygon([c[i], c[(i + 1) % 4], m[(i + 1) % 4], m[i]], fill=120)
        q.polygon(m, fill=120)
    for f in flat:
        if f[0] == "tree": a, b = P(f[1] + 1., f[2] - .3); r = f[3] * s; q.ellipse([a - r, b - r, a + r, b + r], fill=100)
    im = Image.composite(Image.new("RGB", (W, H), (14, 18, 26)), im, sh.filter(ImageFilter.GaussianBlur(1.2 * K))); d = ImageDraw.Draw(im)
    for f in flat:
        if f[0] == "tree":
            a, b = P(f[1], f[2], 2); r = f[3] * s; g = R.uniform(.85, 1.15); d.ellipse([a - r, b - r, a + r, b + r], fill=tuple(int(v * g) for v in (74, 104, 58))); r2 = r * .55; d.ellipse([a - r * .6, b - r * .7, a - r * .6 + r2 * 1.5, b - r * .7 + r2 * 1.5], fill=tuple(int(v * g) for v in (108, 138, 78)))
    things = [(z1, "b", (x0, x1, z0, z1, h, c, w)) for x0, x1, z0, z1, h, c, w in built] + [(-61.5 + 2, "r", f) for f in flat if f[0] == "rail"] + [(f[2], "d", f) for f in flat if f[0] == "dome"]
    for _, kind, t in sorted(things, key=lambda v: v[0]):
        if kind == "r": d.polygon(poly(t[1], t[2], t[3], t[4], 10), fill=(232, 238, 242), outline=(70, 80, 90)); [d.line((*P(t[1], z, 10), *P(t[2], z, 10)), fill=(120, 130, 140), width=K) for z in (-62.6, -60.4)]; continue
        if kind == "d":
            a, b = P(t[1], t[2], 12)
            for i in range(10): r = t[3] * s * (1 - i / 10); d.ellipse([a - r - i * .5 * K, b - r - i * 1.1 * K, a + r - i * .5 * K, b + r - i * 1.1 * K], fill=tuple(int(v + i * 7) for v in (62, 118, 106)))
            continue
        x0, x1, z0, z1, h, c, w = t
        if w == "planet": continue
        n = np.array(TINT[w]) * .72 + np.clip(np.asarray(c, float), 0, 1) ** .45 * 255 * .28; n = n * R.uniform(.9, 1.1); hi = .86 + min(h, 90) / 90 * .3
        col = lambda k: tuple(int(v) for v in np.clip(n * k, 0, 255))
        d.polygon([P(x0, z1), P(x1, z1), P(x1, z1, h), P(x0, z1, h)], fill=col(.5))
        if h > 9 and w not in ("dock", "crane"):  # lit windows on the side we see
            for y in np.arange(3, h - 1.5, 4.2):
                for x in np.arange(x0 + 1.5, x1 - 1.5, 2.6):
                    if R.random() < .4: a, b = P(x, z1, y); d.rectangle([a, b - 1.2 * LIFT * 2 * s, a + 1.1 * s, b], fill=(244, 206, 138))
        d.polygon(poly(x0, x1, z0, z1, h), fill=col(hi), outline=col(hi * 1.22)); i = 1.3
        d.polygon(poly(x0 + i, x1 - i, z0 + i, z1 - i, h), fill=col(hi * .9))
        if x1 - x0 > 10 and w not in ("box", "crane"):
            for _ in range(2): a, b = R.uniform(x0 + 2.5, x1 - 5.5), R.uniform(z0 + 2.5, z1 - 5.5); d.polygon(poly(a, a + 3, b, b + 3, h), fill=col(hi * 1.15))
        if w == "tower":
            for k in (.72, .45, .2): m = (x0 + x1) / 2, (z0 + z1) / 2; r = (x1 - x0) / 2 * k; d.polygon(poly(m[0] - r, m[0] + r, m[1] - r, m[1] + r, h * (1.05 - k * .1)), fill=col(hi * (1.3 - k * .3)), outline=(240, 248, 252))
    # the big wheel, lying on the pier so that it reads from above
    a, b = P(-414, -230, 18); r = 17 * s; d.ellipse([a - r * .45, b - r, a + r * .45, b + r], outline=(244, 246, 248), width=3 * K)
    for i in range(12): t = i * np.pi / 6; u, v = a + np.cos(t) * r * .45, b + np.sin(t) * r; d.line((a, b, u, v), fill=(226, 232, 236), width=K); d.ellipse([u - 2 * s, v - 2 * s, u + 2 * s, v + 2 * s], fill=[(210, 80, 60), (70, 150, 180), (232, 170, 70)][i % 3])
    im = im.resize((W // K, H // K), Image.LANCZOS); im.save(B.OUT + "map.png", optimize=True)
    open(B.OUT + "map.png.import", "w").write((B.IMPORT % ("map.png", 0)).replace("compress/mode=2", "compress/mode=2\ncompress/high_quality=true"))
    print("map", im.size)
