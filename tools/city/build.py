"""Builds Mercy Avenue, Central Exchange and Mercy Bridge as GLB blocks for Godot. Run: python3 build.py
Units are metres. The avenue runs towards -Z. Everything is seeded, so the same city comes out each time."""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../characters"))
from glb import Glb
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/city/")
ROAD, FRONT, CROSS, CFRONT = 7., 12., 6., 10.
JUNCTIONS = [0., -115., -230., -345., -460., -575., -690.]
BRIDGE = (-712., -862.)
R = np.random.default_rng(1030)


def bend(z):
    t = np.clip((np.asarray(z) + 60) / -600, 0, 1)
    return 16 * np.sin(t * 2 * np.pi) * np.sin(t * np.pi) ** .5 if np.ndim(t) else float(16 * np.sin(t * 2 * np.pi) * np.sin(t * np.pi) ** .5)


def rise(z):
    t = np.clip((np.asarray(z) - BRIDGE[0]) / (BRIDGE[1] - BRIDGE[0]), 0, 1)
    return 3.2 * np.sin(t * np.pi)


def lin(h, k=1.):
    c = np.array([int(h[i:i+2], 16) for i in (1, 3, 5)]) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4) * k


SPILL = []  # every light source: position, colour, strength, facing (None shines all round)


def spill(p, c, k, n=None):
    SPILL.append((np.array(p, float), np.array(c, float) * k, None if n is None else np.array(n, float)))


class Mesh:
    """Collects quads for each material."""
    def __init__(self):
        self.q = {}

    def quad(self, m, P, uv=((0, 0), (1, 0), (1, 1), (0, 1)), col=(1, 1, 1), ao=(1, 1, 1, 1)):
        P = np.asarray(P, float)
        n = np.cross(P[1] - P[0], P[2] - P[0]); l = np.linalg.norm(n)
        if l < 1e-9: return
        self.q.setdefault(m, []).append((P, n / l, np.asarray(uv, float), np.concatenate([np.tile(np.asarray(col, float)[:3], (4, 1)), np.asarray(ao, float).reshape(4, 1)], 1)))

    def box(self, m, a, b, col=(1, 1, 1), skip="", f=None, ao=None):
        """Axis box from a to b. f maps points, so a wall can face any way."""
        x0, y0, z0 = a; x1, y1, z1 = b
        sides = {"z": [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], "Z": [(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)],
                 "x": [(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], "X": [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)],
                 "y": [(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], "Y": [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]}
        for k, P in sides.items():
            if k in skip: continue
            o = ao(np.array(P)) if ao else (1, 1, 1, 1)
            self.quad(m, f(P) if f else P, col=col, ao=o)

    def cyl(self, m, base, r0, r1, h, n=10, col=(1, 1, 1), f=None, cap=True, axis="y", ao=(1, 1)):
        a = np.linspace(0, 2 * np.pi, n + 1)
        for i in range(n):
            P = []
            for (r, y, t) in ((r0, 0, a[i+1]), (r0, 0, a[i]), (r1, h, a[i]), (r1, h, a[i+1])):
                v = np.array([np.cos(t) * r, y, np.sin(t) * r])
                if axis == "x": v = v[[1, 0, 2]] * [1, 1, -1]
                if axis == "z": v = v[[0, 2, 1]] * [1, 1, 1]
                P.append(v + base)
            self.quad(m, f(P) if f else P, col=col, ao=(ao[0], ao[0], ao[1], ao[1]))
        if cap and axis == "y":
            for i in range(0, n, 2):
                P = [np.array([np.cos(t) * r1, h, np.sin(t) * r1]) + base for t in (a[i+2 if i+2 <= n else n], a[i+1], a[i])] + [np.array(base) + [0, h, 0]]
                self.quad(m, f(P) if f else P, col=col)

    def prims(self, curve=True):
        out = {}
        for m, L in self.q.items():
            P = np.concatenate([q[0] for q in L]); N = np.repeat(np.array([q[1] for q in L]), 4, 0)
            U = np.concatenate([q[2] for q in L]); C = np.concatenate([q[3] for q in L])
            if curve:
                P = P.copy(); z = P[:, 2].copy(); P[:, 0] += bend(z); P[:, 1] += rise(z)
            i = np.arange(len(L))[:, None] * 4
            T = np.concatenate([i + [0, 1, 2], i + [0, 2, 3]])
            out[m] = (P, N, U, C, T)
        return out


def save(name, meshes):
    g = Glb(); mats = {}; nodes = []; tris = 0
    for n, me in meshes.items():
        ps = []
        for m, (P, N, U, C, T) in me.prims().items():
            if m not in mats: mats[m] = g.material(m)
            p = g.prim(P, N, U, T, mats[m]); p["attributes"]["COLOR_0"] = g.acc(C.astype("<f4"), "VEC4", 34962); ps.append(p); tris += len(T)
        if ps:
            g.j["meshes"].append(dict(name=n, primitives=ps)); nodes.append(g.node(name=n, mesh=len(g.j["meshes"]) - 1))
    g.j["scenes"][0]["nodes"] = nodes
    g.save(OUT + name + ".glb")
    return tris


GROUND_AO = lambda top: (lambda P: np.clip(.55 + .45 * P[:, 1] / 2.2, .55, 1))


class Facade:
    """One wall in local coordinates: u along it, v up, w out. Shell holds big shapes, detail holds small ones."""
    def __init__(self, shell, detail, origin, along, out):
        self.s, self.d = shell, detail
        self.o, self.a, self.n = np.array(origin, float), np.array(along, float), np.array(out, float)

    def f(self, P):
        P = np.asarray(P, float)
        return self.o + P[:, :1] * self.a + P[:, 1:2] * np.array([0, 1., 0]) + P[:, 2:] * self.n

    def box(self, m, a, b, col, fine=False, skip="Z"):
        (self.d if fine else self.s).box(m, a, b, col, skip, self.f, GROUND_AO(0))

    def wall(self, m, u0, v0, u1, v1, w, col):
        self.s.quad(m, self.f([(u0, v0, w), (u1, v0, w), (u1, v1, w), (u0, v1, w)]), col=col, ao=(np.clip(.55 + .45 * v0 / 2.2, 0, 1),) * 2 + (1, 1))

    def glass(self, u0, v0, u1, v1, w, lit, room):
        """uv in metres for interior mapping. Colour holds: seed, lit amount, room kind, pane height."""
        W, H = u1 - u0, v1 - v0
        if room == 2 and lit > 0 and v0 < 1: spill(self.f([((u0 + u1) / 2, 2.2, .3)])[0], lin("#ffc98a"), lit * W * H * .28, self.n)
        seed = R.random()
        if room == 2: seed = (getattr(self, "shop", 3) + .5) / 4  # all panes of one shop show the same kind of shop
        self.s.quad("glass", self.f([(u0, v0, w), (u1, v0, w), (u1, v1, w), (u0, v1, w)]), uv=((0, 0), (W, 0), (W, H), (0, H)), col=(seed, lit, room / 4. + .05), ao=(H / 8.,) * 4)


AWN = ["#8d2f2a", "#274a63", "#b0692c", "#3a3d44", "#6d2945"]
METAL_DARK = lin("#1f2327")


def window_lit(p=.42):
    return float(R.uniform(.55, 1)) if R.random() < p else 0.


def shopfront(F, u0, u1, h, style, sign):
    F.shop = 3 if sign is None else [1, 2, 0, 1, 3, 3, 2, 1, 1, 3, 0, 0, 3, 2, 1, 3][int(sign)]
    W = u1 - u0; frame = lin(R.choice(["#1c1f24", "#3a2a20", "#22303a", "#40342a"])); pier = .55
    F.wall("stone", u0, 0, u0 + pier, h, 0, style["base"]); F.wall("stone", u1 - pier, 0, u1, h, 0, style["base"])
    F.box("stone", (u0, 0, 0), (u0 + pier, h, .14), style["base"]); F.box("stone", (u1 - pier, 0, 0), (u1, h, .14), style["base"])
    a, b = u0 + pier, u1 - pier; door = a + (b - a) * R.choice([.18, .5, .8])
    sb = h - 1.15
    F.box("metal", (a, sb, -.02), (b, h, .1), frame)
    F.box("metal", (a, 0, -.3), (b, .5, -.06), frame)
    lit = window_lit(.86)
    n = max(2, int(round((b - a) / 2.3))); st = (b - a) / n
    di = int((door - a) / st); di = min(max(di, 0), n - 1)
    for i in range(n):
        x0, x1 = a + i * st, a + (i + 1) * st
        if i == di:
            F.glass(x0 + .08, .12, x1 - .08, 2.35, -.5, lit, 2); F.box("metal", (x0, 2.35, -.5), (x1, 2.5, -.05), frame, True)
            F.glass(x0 + .08, 2.5, x1 - .08, sb, -.2, lit, 2)
            F.box("metal", (x0 - .02, 0, -.5), (x0 + .06, 2.5, -.05), frame, True); F.box("metal", (x1 - .06, 0, -.5), (x1 + .02, 2.5, -.05), frame, True)
            F.box("metal", (x0 + st * .5 - .03, .9, -.5), (x0 + st * .5 + .03, 1.3, -.4), lin("#c9a35a"), True)
        else:
            F.glass(x0 + .05, .5, x1 - .05, sb, -.2, lit, 2)
        F.box("metal", (x0 - .05, .5, -.22), (x0 + .05, sb, -.02), frame, True)
    F.box("metal", (a, sb - .09, -.22), (b, sb, .02), frame, True)
    if sign is not None:
        w = min(b - a - .3, 7.2); c = (a + b) / 2; hh = w / 8.; hh = min(hh, .86); v = sb + (1.15 - hh) / 2
        u_, v_ = sign % 2 * .5, sign // 2 / 8.
        spill(F.f([(c, v, 1.0)])[0], lin(SIGNC[sign]), w * .7, F.n)
        F.box("metal", (c - w / 2 - .05, v - .05, .1), (c + w / 2 + .05, v + hh + .05, .2), METAL_DARK, False)
        F.s.quad("sign", F.f([(c - w / 2, v, .212), (c + w / 2, v, .212), (c + w / 2, v + hh, .212), (c - w / 2, v + hh, .212)]), uv=((u_, v_ + .125), (u_ + .5, v_ + .125), (u_ + .5, v_), (u_, v_)), ao=(1,) * 4)
    if R.random() < .55:
        c = lin(R.choice(AWN)); y = sb - .05; dpt = 1.35; k = max(3, int((b - a) / .6))
        for i in range(k):
            x0, x1 = a + (b - a) * i / k, a + (b - a) * (i + 1) / k; cc = c if i % 2 else c * .55 + lin("#d8cbb6") * .4
            F.s.quad("cloth", F.f([(x0, y - .5, dpt), (x1, y - .5, dpt), (x1, y, .1), (x0, y, .1)]), col=cc)
            F.s.quad("cloth", F.f([(x0, y - .72, dpt), (x1, y - .72, dpt), (x1, y - .5, dpt), (x0, y - .5, dpt)]), col=cc)
            F.s.quad("cloth", F.f([(x1, y - .5, dpt), (x0, y - .5, dpt), (x0, y, .1), (x1, y, .1)]), col=cc * .35)
        F.s.quad("glow", F.f([(a + .3, y - .12, .35), (b - .3, y - .12, .35), (b - .3, y - .12, .5), (a + .3, y - .12, .5)])[::-1], col=lin("#ffcf8a"))
    return h


def stone_building(F, W, H, style, shops=True, sign=None):
    fl = 3.7; g = 4.6; m = style["mat"]
    if shops:
        n = max(1, int(round(W / 9.5)))
        for i in range(n): shopfront(F, W * i / n, W * (i + 1) / n, g, style, sign() if sign else None)
    else:
        F.wall(m, 0, 0, W, g, 0, style["base"])
    F.box("stone", (-.05, g, 0), (W + .05, g + .35, .38), style["trim"]); F.box("stone", (-.02, g - .18, 0), (W + .02, g, .22), style["trim"], True)
    bays = max(2, int(round(W / style["bay"]))); bw = W / bays; v = g + .35; floors = int((H - v) / fl); ww = bw * style["win"]; top = v + floors * fl
    for i in range(bays + 1):
        u = bw * i; p = (bw - ww) / 2
        a, b = max(0, u - p), min(W, u + p)
        F.wall(m, a, v, b, top, 0, style["col"])
        if style["pil"]:
            F.box(m, (max(0, u - .34), v, 0), (min(W, u + .34), top, .2), style["trim"])
    for j in range(floors):
        y = v + j * fl; wy0, wy1 = y + .85, y + fl - .45
        for i in range(bays):
            u = bw * i + (bw - ww) / 2
            F.wall(m, u, y, u + ww, wy0, 0, style["col"]); F.wall(m, u, wy1, u + ww, y + fl, 0, style["col"])
            d = .26
            F.glass(u, wy0, u + ww, wy1, -d, window_lit(), R.integers(0, 2) if R.random() < .8 else 3)
            # reveals, sill, frame
            for P in ([(u, wy0, 0), (u, wy0, -d), (u, wy1, -d), (u, wy1, 0)][::-1], [(u + ww, wy0, 0), (u + ww, wy0, -d), (u + ww, wy1, -d), (u + ww, wy1, 0)], [(u, wy1, 0), (u, wy1, -d), (u + ww, wy1, -d), (u + ww, wy1, 0)][::-1]):
                F.s.quad(m, F.f(P), col=style["trim"] * .8, ao=(.9, .5, .5, .9))
            F.box("stone", (u - .1, wy0 - .14, -d), (u + ww + .1, wy0, .13), style["trim"], False, "ZY")
            F.box("metal", (u + ww / 2 - .035, wy0, -d), (u + ww / 2 + .035, wy1, -d + .06), style["frame"], True); F.box("metal", (u, (wy0 * .4 + wy1 * .6) - .035, -d), (u + ww, (wy0 * .4 + wy1 * .6) + .035, -d + .06), style["frame"], True)
            if style["lintel"]: F.box("stone", (u - .14, wy1, 0), (u + ww + .14, wy1 + .24, .1), style["trim"], True)
            if R.random() < .07: F.box("metal", (u + .1, wy0, -.05), (u + .9, wy0 + .55, .4), lin("#8a8f92"), True, "")
        if style["bands"] and j % style["bands"] == style["bands"] - 1: F.box("stone", (0, y + fl - .2, 0), (W, y + fl, .24), style["trim"])
    F.box("stone", (-.1, top, -.4), (W + .1, top + .5, .5), style["trim"]); F.box("stone", (-.02, top + .5, -.4), (W + .02, top + 1.3, .12), style["trim"])
    k = max(3, int(W / .9))
    for i in range(k): F.box("stone", (W * (i + .3) / k, top - .32, 0), (W * (i + .7) / k, top, .34), style["trim"], True, "ZY")
    return top + 1.3


def glass_building(F, W, H, style, shops=True, sign=None):
    fl = 3.9; g = 5.2; n = max(4, int(round(W / 1.55))); bw = W / n
    if shops:
        k = max(1, int(round(W / 12)))
        for i in range(k): shopfront(F, W * i / k, W * (i + 1) / k, g, style, sign() if sign else None)
    floors = int((H - g) / fl); top = g + floors * fl
    for j in range(floors):
        y = g + j * fl
        F.wall("metal", 0, y, W, y + .95, .02, style["span"]); F.box("metal", (0, y + .9, 0), (W, y + 1.0, .12), style["frame"], True)
        i = 0
        while i < n:
            k = min(n - i, int(R.integers(2, 5)))
            F.glass(bw * i, y + .95, bw * (i + k), y + fl, 0, window_lit(.36), 0 if R.random() < .85 else 3); i += k
    for i in range(n + 1):
        u = min(max(bw * i, .04), W - .04); F.box("metal", (u - .045, g, 0), (u + .045, top, .2 if i % 4 else .32), style["frame"], False, "ZyY")
    F.box("metal", (-.05, g - .1, 0), (W + .05, g + .25, .5), style["trim"]); F.box("metal", (-.05, top, -.4), (W + .05, top + 1.6, .3), style["trim"])
    if R.random() < .6: F.s.quad("glow", F.f([(0, top + .1, .31), (W, top + .1, .31), (W, top + .2, .31), (0, top + .2, .31)]), col=lin(R.choice(["#ffcf8a", "#e6f0f5", "#45c4e6"])) * .8)
    return top + 1.6


def civic(F, W, H):
    """Central Exchange: a colonnade, a clock and carved lettering."""
    c, t = lin("#cfc4ae"), lin("#dcd2bd"); g = 10.5; n = 7
    F.wall("stone", 0, 0, W, g, -2.4, c * .8)
    for i in range(3): F.box("stone", (-.2, 0, -2.4), (W + .2, .16 * (3 - i), .5 - .45 * (3 - i) + 1.2), t, False, "ZY")
    for i in range(n - 1):
        u0, u1 = W * i / (n - 1) + 1.1, W * (i + 1) / (n - 1) - 1.1
        F.glass(u0, .6, u1, 7.6, -2.3, .95, 2); F.box("metal", (u0 - .1, 7.6, -2.3), (u1 + .1, 7.8, -2.1), lin("#8a6a32"), True)
        for q in (1/3, 2/3): F.box("metal", (u0 + (u1 - u0) * q - .05, .5, -2.3), (u0 + (u1 - u0) * q + .05, 7.6, -2.18), lin("#8a6a32"), True)
        spill(F.f([((u0 + u1) / 2, 6, .6)])[0], lin("#ffc98a"), 16)
        F.s.quad("glow", F.f([(u0 + .4, 9.4, -1.2), (u1 - .4, 9.4, -1.2), (u1 - .4, 9.4, -.8), (u0 + .4, 9.4, -.8)])[::-1], col=lin("#ffcf8a") * 1.2)
    for i in range(n):
        u = np.clip(W * i / (n - 1), .75, W - .75)
        b = np.array([u, .48, -.35]); ff = F.f
        F.box("stone", (u - .7, .4, -1.05), (u + .7, .8, .35), t); F.s.cyl("stone", b + [0, .3, 0], .56, .47, 8.3, 16, t, lambda P: ff(np.array(P)), False, ao=(.6, 1)); F.box("stone", (u - .7, 9.0, -1.05), (u + .7, 9.5, .35), t)
    F.box("stone", (-.3, 9.5, -2.4), (W + .3, 12.2, .45), t); F.box("stone", (-.5, 12.2, -2.4), (W + .5, 12.7, .9), t)
    sg = 12; w = 13.; u_, v_ = sg % 2 * .5, sg // 2 / 8.
    F.s.quad("sign", F.f([(W/2 - w/2, 10.1, .47), (W/2 + w/2, 10.1, .47), (W/2 + w/2, 11.7, .47), (W/2 - w/2, 11.7, .47)]), uv=((u_, v_ + .125), (u_ + .5, v_ + .125), (u_ + .5, v_), (u_, v_)))
    st = dict(mat="stone", base=c, col=c, trim=t, frame=lin("#5a4a2e"), bay=3.1, win=.5, pil=True, lintel=True, bands=2)
    G = Facade(F.s, F.d, F.f([(0, 12.7, -1.2)])[0], F.a, F.n); G2 = G
    fl = 3.9
    bays = 9; bw = W / bays
    for j in range(3):
        for i in range(bays):
            u = bw * i + bw * .22; ww = bw * .56; y = j * fl
            G.wall("stone", bw * i, y, u, y + fl, 0, c); G.wall("stone", u + ww, y, bw * (i + 1), y + fl, 0, c); G.wall("stone", u, y, u + ww, y + .8, 0, c); G.wall("stone", u, y + 3.3, u + ww, y + fl, 0, c)
            G.glass(u, y + .8, u + ww, y + 3.3, -.3, window_lit(.6), 0); G.box("stone", (u - .12, y + .66, -.3), (u + ww + .12, y + .8, .15), t, False, "ZY"); G.box("metal", (u + ww / 2 - .04, y + .8, -.3), (u + ww / 2 + .04, y + 3.3, -.22), lin("#5a4a2e"), True)
    G.box("stone", (-.2, 3 * fl, -1), (W + .2, 3 * fl + 1, .6), t)
    # clock tower
    cu = W / 2; y0 = 3 * fl + 1
    G.box("stone", (cu - 3.2, y0, -7), (cu + 3.2, y0 + 8, -.4), c, False, ""); G.box("stone", (cu - 3.5, y0 + 8, -7.3), (cu + 3.5, y0 + 8.7, -.1), t, False, ""); G.box("metal", (cu - 2.2, y0 + 8.7, -5.9), (cu + 2.2, y0 + 10.4, -1.5), lin("#47675f") * .6, False, "")
    a = np.linspace(0, 2 * np.pi, 25); cc = np.array([cu, y0 + 4.2, -.36])
    for i in range(24):
        P = [cc, cc + [np.cos(a[i]) * 2.1, np.sin(a[i]) * 2.1, 0], cc + [np.cos((a[i] + a[i+1]) / 2) * 2.1, np.sin((a[i] + a[i+1]) / 2) * 2.1, 0], cc + [np.cos(a[i+1]) * 2.1, np.sin(a[i+1]) * 2.1, 0]]
        F.s.quad("glow", G.f(P), col=lin("#ffe9c0") * .8)
    for k in range(12):
        an = k * np.pi / 6; p = cc + [np.sin(an) * 1.75, np.cos(an) * 1.75, 0]; G.box("metal", (p[0] - .07, p[1] - .14, -.36), (p[0] + .07, p[1] + .14, -.3), METAL_DARK)
    G.box("metal", (cu - .07, cc[1] - .2, -.34), (cu + .07, cc[1] + 1.6, -.28), METAL_DARK); G.box("metal", (cu - 1.1, cc[1] - .09, -.34), (cu + .2, cc[1] + .09, -.28), METAL_DARK)
    return 12.7 + y0


def far_walls(sh, x0, x1, z0, z1, h, col, sides):
    """Plain sides that are only seen at an angle or far away. Windows come from the shader."""
    for s, P in dict(x=[(x1, 0, z1), (x1, 0, z0), (x1, h, z0), (x1, h, z1)], X=[(x0, 0, z0), (x0, 0, z1), (x0, h, z1), (x0, h, z0)], z=[(x0, 0, z1), (x1, 0, z1), (x1, h, z1), (x0, h, z1)], Z=[(x1, 0, z0), (x0, 0, z0), (x0, h, z0), (x1, h, z0)]).items():
        if s in sides:
            w = np.linalg.norm(np.array(P[1]) - P[0])
            sh.quad("far", P, uv=((0, 0), (w, 0), (w, h), (0, h)), col=col, ao=(R.random(),) * 4)
    sh.quad("roof", [(x0, h, z1), (x1, h, z1), (x1, h, z0), (x0, h, z0)], col=lin("#2a2c30"))


STYLES = [dict(kind="stone", mat="stone", col="#b9ad99", base="#8e867a", trim="#cbbfa9", frame="#2c2620", bay=3.3, win=.52, pil=True, lintel=True, bands=3),
          dict(kind="stone", mat="brick", col="#8a4a38", base="#5b4a42", trim="#b7a78f", frame="#e2d9c8", bay=3.0, win=.46, pil=False, lintel=True, bands=0),
          dict(kind="stone", mat="brick", col="#a58262", base="#6a5c50", trim="#8f7f6d", frame="#1f2a30", bay=3.5, win=.6, pil=True, lintel=False, bands=2),
          dict(kind="stone", mat="stone", col="#8d98a1", base="#59636b", trim="#a9b2b8", frame="#1d2328", bay=2.9, win=.62, pil=True, lintel=False, bands=4),
          dict(kind="glass", mat="metal", col="#56646f", base="#4b535b", trim="#39424a", frame="#252b31", span="#2f3f4d"),
          dict(kind="glass", mat="metal", col="#7d7361", base="#6a6256", trim="#8b6f3e", frame="#6b5430", span="#3a342b"),
          dict(kind="stone", mat="stone", col="#c9a98a", base="#86705d", trim="#dcc6a8", frame="#3a2b22", bay=3.1, win=.5, pil=False, lintel=True, bands=2)]
for s in STYLES:
    for k in ("col", "base", "trim", "frame", "span"):
        if k in s: s[k] = lin(s[k])
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from textures import SIGNS, IMPORT
SIGNC = [x[1] for x in SIGNS]
_signs = []


def next_sign():
    global _signs
    if not _signs: _signs = [int(i) for i in R.permutation([i for i in range(15) if i not in (9, 12)])]
    return _signs.pop()


def lamp(sh, dt, x, z, side, lights):
    c = lin("#23282d"); b = np.array([x, .15, z])
    sh.cyl("metal", b, .13, .1, .7, 8, c, ao=(.6, 1)); sh.cyl("metal", b + [0, .7, 0], .065, .05, 6.1, 7, c)
    sh.box("metal", (min(x, x - side * 2.1), 6.78, z - .04), (max(x, x - side * 2.1), 6.88, z + .04), c); hx = x - side * 2.0
    sh.box("metal", (hx - .42, 6.72, z - .15), (hx + .42, 6.84, z + .15), c)
    sh.box("glow", (hx - .36, 6.69, z - .11), (hx + .36, 6.72, z + .11), lin("#ffc078") * 2.2)
    lights.append([float(hx), 6.4, float(z)]); spill((hx, 6.6, z), lin("#ffb870"), 26., (0, -1, 0))


def tree(sh, dt, x, z):
    sh.box("bark", (x - .7, .15, z - .7), (x + .7, .17, z + .7), lin("#2b231c"), "Y")
    c = lin("#4a3b2e"); b = np.array([x, .15, z]); h = R.uniform(2.3, 3.)
    sh.cyl("bark", b, .13, .09, h, 7, c, cap=False, ao=(.6, 1))
    for i in range(4):
        a = R.uniform(0, 6.28); d = np.array([np.cos(a) * .9, 1.2, np.sin(a) * .9]); p0 = b + [0, h - .1, 0]
        w = np.array([.04, 0, .04]); sh.quad("bark", [p0 - w, p0 + w, p0 + d + w * .4, p0 + d - w * .4], col=c); sh.quad("bark", [p0 + w, p0 - w, p0 + d - w * .4, p0 + d + w * .4], col=c)
    ce = b + [0, h + 1.35, 0]
    for i in range(54):
        v = R.standard_normal(3); v /= np.linalg.norm(v); p = ce + v * [1.45, 1.15, 1.45] * R.uniform(.55, 1)
        t = np.cross(v, [0, 1, .01]); t /= np.linalg.norm(t); u = np.cross(t, v); s = R.uniform(.42, .68); an = R.uniform(0, 3); t, u = t * np.cos(an) + u * np.sin(an), u * np.cos(an) - t * np.sin(an)
        k = lin("#77713a") * R.uniform(.7, 1.15) * (.65 + .35 * (v[1] * .5 + .5)); dt.quad("leaf", [p - t * s - u * s, p + t * s - u * s, p + t * s + u * s, p - t * s + u * s], col=k, ao=(.5 + .5 * (v[1] * .5 + .5),) * 4)


def furniture(sh, dt, x, z, side):
    k = R.integers(0, 6); c = lin("#2a2f34")
    if k == 0:
        for s in (-.7, .7): dt.box("metal", (x - .22, .15, z + s - .04), (x + .22, .6, z + s + .04), c)
        for i in range(4): dt.box("bark", (x - .24 + i * .125, .6, z - .95), (x - .14 + i * .125, .64, z + .95), lin("#7a5538"))
        for i in range(3): dt.box("bark", (x + side * .26 - .02, .75 + i * .13, z - .95), (x + side * .26 + .02, .85 + i * .13, z + .95), lin("#7a5538"))
    elif k == 1:
        dt.cyl("metal", np.array([x, .15, z]), .26, .29, .95, 12, c, ao=(.6, 1)); dt.cyl("metal", np.array([x, 1.1, z]), .31, .22, .1, 12, c)
    elif k == 2:
        dt.box("stone", (x - .45, .15, z - 1.1), (x + .45, .68, z + 1.1), lin("#7d7a74"))
        for i in range(22):
            p = np.array([x + R.uniform(-.35, .35), .8 + R.uniform(0, .25), z + R.uniform(-1, 1)]); a = R.uniform(0, 3.1); t = np.array([np.cos(a), 0, np.sin(a)]) * .28
            dt.quad("leaf", [p - t - [0, .25, 0], p + t - [0, .25, 0], p + t + [0, .25, 0], p - t + [0, .25, 0]], col=lin("#6b6a38") * R.uniform(.7, 1.2))
    elif k == 3:
        for i in range(2): dt.box("metal", (x - .25, .15, z - .5 + i * .55), (x + .25, 1.2, z - .02 + i * .55), lin(["#a8482f", "#2f5a73"][i])); dt.box("glass_dark", (x - side * .252 - .004, .7, z - .42 + i * .55), (x - side * .252 + .004, 1.1, z - .1 + i * .55), c)
    elif k == 4:
        dt.cyl("metal", np.array([x, .15, z]), .12, .1, .55, 10, lin("#a33a22")); dt.cyl("metal", np.array([x, .7, z]), .15, .06, .2, 10, lin("#a33a22")); dt.cyl("metal", np.array([x - .22, .52, z]), .06, .06, .44, 8, lin("#a33a22"), axis="x")
    else:
        for i in range(4): dt.cyl("metal", np.array([x, .15, z - 1.5 + i]), .07, .07, .85, 8, c); dt.cyl("glow", np.array([x, .86, z - 1.5 + i]), .072, .072, .05, 8, lin("#ffc078") * .35, cap=False)


def ground_block(g, z0, z1):
    n = max(1, int(round((z0 - z1) / 5)))
    zs = np.linspace(z0, z1, n + 1); J = np.array(JUNCTIONS)
    def strip(m, x0, x1, y, uvx=None, za=z0, zb=z1, tag=0.):
        q = np.linspace(za, zb, max(1, int(round(abs(za - zb) / 5))) + 1)
        for a, b in zip(q, q[1:]):
            g.quad(m, [(x0, y, a), (x1, y, a), (x1, y, b), (x0, y, b)], uv=((x0, a), (x1, a), (x1, b), (x0, b)), col=(tag, 0, 0))
    strip("road", -ROAD, 0, 0); strip("road", 0, ROAD, 0)
    def walks(za, zb):
        for s in (-1, 1):
            a, b = sorted((s * ROAD, s * (FRONT + .6))); strip("walk", a, b, .15, za=za, zb=zb)
            q = np.linspace(za, zb, max(1, int(round(abs(za - zb) / 5))) + 1)
            for i, j in zip(q, q[1:]):
                P = [(s * ROAD, 0, i), (s * ROAD, 0, j), (s * ROAD, .15, j), (s * ROAD, .15, i)]; g.quad("curb", P if s > 0 else P[::-1], col=lin("#8b8780"), ao=(.6, .6, 1, 1))
                P = [(s * ROAD, .151, i), (s * ROAD, .151, j), (s * (ROAD + .22), .151, j), (s * (ROAD + .22), .151, i)]; g.quad("curb", P if s > 0 else P[::-1], col=lin("#a39e95"))
    cur = z0
    for c in [c for c in JUNCTIONS if z1 < c < z0]:
        walks(cur, c + CROSS); cur = c - CROSS; E = 112 if c == 0 else 76
        for s in (-1, 1):
            q = np.linspace(ROAD, E, 15)
            for a, b in zip(q, q[1:]):
                x0, x1 = sorted((s * a, s * b))
                g.quad("road", [(x0, 0, c + CROSS), (x1, 0, c + CROSS), (x1, 0, c - CROSS), (x0, 0, c - CROSS)], uv=((-CROSS, x0), (-CROSS, x1), (CROSS, x1), (CROSS, x0)), col=(1, 0, 0))
                for t in (-1, 1):
                    zz = sorted((c + t * CROSS, c + t * (CFRONT + .6)))[::-1]
                    g.quad("walk", [(x0, .15, zz[0]), (x1, .15, zz[0]), (x1, .15, zz[1]), (x0, .15, zz[1])], uv=((x0, zz[0]), (x1, zz[0]), (x1, zz[1]), (x0, zz[1])))
                    P = [(x0, 0, c + t * CROSS), (x1, 0, c + t * CROSS), (x1, .15, c + t * CROSS), (x0, .15, c + t * CROSS)]; g.quad("curb", P if t < 0 else P[::-1], col=lin("#8b8780"), ao=(.6, .6, 1, 1))
    walks(cur, z1)


def block(i, z0, z1, side, sh, dt, lights):
    """Fills one side of the avenue between two cross streets with buildings."""
    L = z0 - z1; x = side * FRONT; z = z0; first = True
    lots = []
    while L > .1:
        w = min(L, R.uniform(15, 25)); w = L if L - w < 13 else w
        lots.append(w); L -= w
    if i == 1 and side < 0: lots = [34.] + [(z0 - z1 - 34 - 9) / 2] * 1 + [-9.] + [(z0 - z1 - 34 - 9) / 2]
    if i == 1 and side > 0: lots = [34 + (z0 - z1 - 34 - 9) / 2 - 20, 20, -9., (z0 - z1 - 34 - 9) / 2]
    prev = None
    for n, w in enumerate(lots):
        if w < 0: z += w; continue
        za, zb = z, z - w; z = zb; H = R.uniform(17, 46) * (1 + .25 * (R.random() < .3)); D = R.uniform(15, 20)
        k = prev
        while k == prev: k = int(R.integers(0, len(STYLES)))
        prev = k; st = STYLES[k]; fn = glass_building if st["kind"] == "glass" else stone_building
        if st["kind"] == "glass": H = max(H, 34)
        org, al, out = ((x, 0, za), (0, 0, -1), (1, 0, 0)) if side < 0 else ((x, 0, zb), (0, 0, 1), (-1, 0, 0))
        F = Facade(sh, dt, org, al, out)
        if i == 1 and side < 0 and n == 0:
            top = civic(F, w, H); D = 20; st = dict(st, col=lin("#cfc4ae"))
        else: top = fn(F, w, H, st, True, next_sign)
        x0, x1 = sorted((x, x + side * D)); corner0, corner1 = n == 0, n == len(lots) - 1
        sides = "X" if side < 0 else "x"
        if corner0 and i > 0:
            f2 = Facade(sh, dt, (x0, 0, za) if 1 else 0, (1, 0, 0), (0, 0, 1)); fn(f2, D, H, st, True, next_sign) if not (i == 1 and side < 0) else stone_building(f2, D, 24, dict(STYLES[0]), True, None)
        else: sides += "z"
        if corner1 and i < len(JUNCTIONS):
            f2 = Facade(sh, dt, (x1, 0, zb), (-1, 0, 0), (0, 0, -1)); fn(f2, D, H, st, True, next_sign)
        else: sides += "Z"
        rt = top if not (i == 1 and side < 0 and n == 0) else 24.
        far_walls(sh, x0 + .02, x1 - .02, zb + .02, za - .02, rt - .9, st["col"], sides)
        # rooftop things
        for q in range(int(R.integers(1, 4))):
            a, b = R.uniform(x0 + 3, x1 - 4), R.uniform(zb + 3, za - 4); s = R.uniform(1.5, 3); dt.box("metal", (a, rt - .9, b), (a + s, rt + R.uniform(.6, 2), b + s * 1.3), lin("#5c6266"), "Y")
        if R.random() < .35:
            cx, cz = (x0 + x1) / 2, (za + zb) / 2; sh.cyl("bark", np.array([cx, rt + 1, cz]), 1.5, 1.5, 2.6, 12, lin("#5d4431")); sh.cyl("metal", np.array([cx, rt + 3.6, cz]), 1.65, .1, 1, 12, lin("#3d3a38"), cap=False)
            for a in (0, 1.57, 3.14, 4.71): sh.box("metal", (cx + np.cos(a) * 1.1 - .07, rt - .9, cz + np.sin(a) * 1.1 - .07), (cx + np.cos(a) * 1.1 + .07, rt + 1, cz + np.sin(a) * 1.1 + .07), METAL_DARK)
        # blade sign
        if R.random() < .5 and not (i == 1 and side < 0 and n == 0):
            s = next_sign(); u_, v_ = s % 2 * .5, s // 2 / 8.; zz = za - w * R.uniform(.25, .75); h = 5.6; y = 6.6; X = x - side * .25; X2 = X - side * h / 8 * 1.25
            sh.box("metal", (min(X, X2) - .05, y - .1, zz - .09), (max(X, X2) + .05, y + h + .1, zz + .09), METAL_DARK)
            spill((X2, y + h / 2, zz), lin(SIGNC[s]), 9.)
            lo, hi = min(X, X2), max(X, X2); UV = ((u_, v_ + .125), (u_, v_), (u_ + .5, v_), (u_ + .5, v_ + .125))
            sh.quad("sign", [(lo, y, zz + .1), (hi, y, zz + .1), (hi, y + h, zz + .1), (lo, y + h, zz + .1)], uv=(UV[1], UV[0], UV[3], UV[2])); sh.quad("sign", [(hi, y, zz - .1), (lo, y, zz - .1), (lo, y + h, zz - .1), (hi, y + h, zz - .1)], uv=(UV[1], UV[0], UV[3], UV[2]))
    # street furniture
    zz = z0 - 9; n = 0
    while zz > z1 + 8:
        if not (i == 1 and abs(zz + 62) < 6):
            if n % 3 == 0: lamp(sh, dt, side * 7.75, zz, side, lights)
            elif n % 3 == 1: tree(sh, dt, side * 8.1, zz)
            elif R.random() < .8: furniture(sh, dt, side * 8.0, zz, side)
        zz -= 7.4; n += 1
    # ends of the cross streets
    if i < len(JUNCTIONS):
        c = z1 - CFRONT; E = 112 if i == 0 else 76
        for t in (1, -1):
            q = FRONT + 20.5
            while q < E - 4:
                w = min(E - q, R.uniform(16, 24)); h = R.uniform(16, 40); st = STYLES[int(R.integers(0, len(STYLES)))]
                a, b = sorted((side * q, side * (q + w))); za = c + t * CFRONT; lo, hi = sorted((za, za + t * 15))
                if t > 0: F = Facade(sh, dt, (b, 0, za), (-1, 0, 0), (0, 0, -1))
                else: F = Facade(sh, dt, (a, 0, za), (1, 0, 0), (0, 0, 1))
                if i <= 1: top = (glass_building if st["kind"] == "glass" else stone_building)(F, w, max(h, 20), st, True, next_sign) - .9
                else: top = h; F.s.quad("far", F.f([(0, 0, 0), (w, 0, 0), (w, h, 0), (0, h, 0)]), uv=((0, 0), (w, 0), (w, h), (0, h)), col=st["col"], ao=(R.random(),) * 4)
                far_walls(sh, a + .02, b - .02, lo + .02, hi - .02, top, st["col"], "xXzZ".replace("Z" if t > 0 else "z", "")); q += w
            for zz in (FRONT + 14, FRONT + 34, FRONT + 54):
                if zz < E - 6 and i <= 1: lamp(sh, dt, side * zz, c + t * (CROSS + .8), 0.0001, lights) if t > 0 else None
        h = R.uniform(30, 55); st = STYLES[int(R.integers(0, 4))]; a, b = sorted((side * E, side * (E + 16)))
        sh.quad("far", [(a, 0, c - 14), (a, 0, c + 14), (a, h, c + 14), (a, h, c - 14)] if side > 0 else [(b, 0, c + 14), (b, 0, c - 14), (b, h, c - 14), (b, h, c + 14)], uv=((0, 0), (28, 0), (28, h), (0, h)), col=st["col"], ao=(R.random(),) * 4)


def viaduct(sh, dt):
    z = -61.5; c = lin("#6d757b"); d = lin("#3c4348")
    sh.box("stone", (-95, 8.2, z - 2.6), (95, 9.1, z + 2.6), c, ""); sh.box("metal", (-95, 9.1, z - 2.75), (95, 10, z - 2.5), d, ""); sh.box("metal", (-95, 9.1, z + 2.5), (95, 10, z + 2.75), d, "")
    for x in np.arange(-94, 95, 3.1): sh.box("stone", (x, 7.7, z - 2.3), (x + .5, 8.2, z + 2.3), c * .8, "y")
    for s in (-1, 1):
        sh.quad("glow", [(-95, 8.75, z + s * 2.61), (95, 8.75, z + s * 2.61), (95, 8.85, z + s * 2.61), (-95, 8.85, z + s * 2.61)][::s], col=lin("#e6f0f5") * .9)
        for x in (s * 9.6, s * 42, s * 72):
            sh.cyl("stone", np.array([x, .1, z]), .8, .7, 6.4, 16, c, cap=False, ao=(.5, 1)); sh.box("stone", (x - 1.1, 6.5, z - 2.4), (x + 1.1, 7.7, z + 2.4), c, "")
    w = 7.; u_, v_ = .5, 4 / 8.
    for s in (-1, 1):
        x = -w / 2 if s > 0 else w / 2
        sh.quad("sign", [(x, 7.75, z + s * 2.66), (-x, 7.75, z + s * 2.66), (-x, 8.62, z + s * 2.66), (x, 8.62, z + s * 2.66)], uv=((u_, v_ + .125), (u_ + .5, v_ + .125), (u_ + .5, v_), (u_, v_)))


def bridge(sh, dt, g, lights):
    z0, z1 = BRIDGE; c = lin("#9aa3a8"); d = lin("#4a5259"); q = np.linspace(z0, z1, 46)
    for a, b in zip(q, q[1:]):
        for s in (-1, 1):
            for x0, x1, h in ((ROAD, ROAD + 2.6, .15),):
                lo, hi = sorted((s * x0, s * x1)); g.quad("walk", [(lo, h, a), (hi, h, a), (hi, h, b), (lo, h, b)], uv=((lo, a), (hi, a), (hi, b), (lo, b))); P = [(s * ROAD, 0, a), (s * ROAD, 0, b), (s * ROAD, .15, b), (s * ROAD, .15, a)]; g.quad("curb", P if s > 0 else P[::-1], col=c)
            X = s * 9.6; sh.box("metal", (X - .05, .15, a - .08), (X + .05, 1.25, a + .08), d)
            for y in (.5, .85, 1.25): sh.box("metal", (X - .035, y - .03, b), (X + .035, y + .03, a), d)
            sh.box("stone", (min(s * 9.5, s * 10.2), -1.2, b), (max(s * 9.5, s * 10.2), .15, a), c)
        for s in (-1, 1): g.quad("road", [(min(0, s * ROAD), 0, a), (max(0, s * ROAD), 0, a), (max(0, s * ROAD), 0, b), (min(0, s * ROAD), 0, b)], uv=((min(0, s * ROAD), a), (max(0, s * ROAD), a), (max(0, s * ROAD), b), (min(0, s * ROAD), b)), col=(.5, 0, 0))
    for t in (-750., -824.):
        for s in (-1, 1):
            sh.box("stone", (s * 11.4 - 1.1, -12, t - 1.5), (s * 11.4 + 1.1, 34, t + 1.5), c, ""); sh.box("glow", (s * 11.4 - s * 1.12 - .02, 2, t - .12), (s * 11.4 - s * 1.12 + .02, 32, t + .12), lin("#ffc078") * 1.1, "")
        sh.box("stone", (-12.5, 24, t - 1.2), (12.5, 26.5, t + 1.2), c, ""); sh.box("stone", (-12.5, 32, t - 1.3), (12.5, 34.4, t + 1.3), c, "")
        for s in (-1, 1):
            for k in range(1, 8):
                for e in (-1, 1):
                    a = np.array([s * 11.3, 33 - k * 1.3, t]); b = np.array([s * 9.9, .3, t + e * k * 5.0]); w = np.array([.05, 0, 0]); v = np.array([0, .05, .05])
                    for o in (w, v): sh.quad("metal", [a - o, a + o, b + o, b - o], col=c); sh.quad("metal", [a + o, a - o, b - o, b + o], col=c)
    for zz in np.arange(z0 - 8, z1, -22):
        for s in (-1, 1): lamp(sh, dt, s * 9.0, zz, s, lights)


def skyline(sh):
    """Towers behind the street, and the far bank."""
    for k in range(70):
        s = -1 if k % 2 else 1; z = R.uniform(-700, 70); x = s * R.uniform(48, 150); w, d, h = R.uniform(14, 30), R.uniform(14, 30), R.uniform(35, 120) * (1.3 if abs(x) < 90 else 1)
        if any(abs(z - c) < 12 + d / 2 for c in JUNCTIONS) and abs(x) < 118 + w: continue
        col = STYLES[int(R.integers(0, len(STYLES)))]["col"]; far_walls(sh, x - w / 2, x + w / 2, z - d / 2, z + d / 2, h, col, "xXzZ")
        if R.random() < .3: sh.box("glow", (x - .15, h + 8, z - .15), (x + .15, h + 8.3, z + .15), lin("#ff3a30") * 2, ""); sh.cyl("metal", np.array([x, h, z]), .2, .06, 8, 5, METAL_DARK, cap=False)
    for k in range(46):
        x = R.uniform(-330, 330); z = R.uniform(-1060, -960); w, h = R.uniform(18, 40), R.uniform(18, 110); far_walls(sh, x - w / 2, x + w / 2, z - 12, z + 12, h, STYLES[k % len(STYLES)]["col"], "xXz")
    for s in (-1, 1): sh.quad("far", [(s * 12, 0, 84), (s * 46, 0, 84), (s * 46, 30, 84), (s * 12, 30, 84)][::-s], uv=((0, 0), (34, 0), (34, 30), (0, 30)), col=lin("#8a7a68"), ao=(.3,) * 4)
    sh.quad("far", [(40, 0, 92), (-40, 0, 92), (-40, 44, 92), (40, 44, 92)], uv=((0, 0), (80, 0), (80, 44), (0, 44)), col=lin("#7d7468"), ao=(.7,) * 4)


X0, X1, Z0, Z1, PX = -120., 120., 100., -900., 2.


def lightmap():
    """Light from lamps, signs and shop windows, baked from above: one map for the ground, one for walls."""
    from PIL import Image
    w, h = int((X1 - X0) * PX), int((Z0 - Z1) * PX); G = np.zeros((h, w, 3)); V = np.zeros((h, w, 3))
    for p, c, n in SPILL:
        q = p + [bend(p[2]), float(rise(p[2])) , 0]; r = 17
        i, j = int((q[0] - X0) * PX), int((Z0 - q[2]) * PX); k = int(r * PX)
        a, b, e, f = max(i - k, 0), min(i + k, w), max(j - k, 0), min(j + k, h)
        if b <= a or f <= e: continue
        X = X0 + (np.arange(a, b) + .5) / PX - q[0]; Z = Z0 - (np.arange(e, f) + .5) / PX - q[2]; X, Z = np.meshgrid(X, Z)
        win = np.clip(1 - (X**2 + Z**2) / r**2, 0, 1) ** 2
        for M, y in ((G, 0.), (V, 2.2)):
            D = np.stack([X, np.full_like(X, y - p[1]), Z], 2); d2 = (D**2).sum(2) + .6; d = np.sqrt(d2)
            e_ = win / d2 * (np.abs(D[..., 1]) / d * .85 + .15 if y == 0. else .75)
            if n is not None: e_ = e_ * np.clip((D @ n) / d * 1.15 + .1, 0, 1)
            M[e:f, a:b] += e_[..., None] * c
    for n, M in (("light_ground.png", G), ("light_wall.png", V)):
        Image.fromarray((np.sqrt(np.clip(M / 4., 0, 1)) * 255).astype("u1")).save(OUT + n)
        open(OUT + n + ".import", "w").write((IMPORT % (n, 0)).replace("compress/mode=2", "compress/mode=0").replace("mipmaps/generate=true", "mipmaps/generate=false"))
    print("lightmap", w, h, "sources", len(SPILL), "peak", G.max(), V.max())


def collision():
    """Simple shapes to walk and drive on. Kerbs are ramps so nobody trips on them."""
    m = Mesh(); J = JUNCTIONS
    def floor(x0, x1, z0, z1, y0=0., y1=0.): m.quad("c", [(x0, y0, z0), (x1, y1, z0), (x1, y1, z1), (x0, y0, z1)])
    def walk(a, b, z0, z1):
        for s in (-1, 1):
            n = max(1, int(abs(z1 - z0) / 5)); q = np.linspace(z0, z1, n + 1)
            for u, v in zip(q, q[1:]):
                if s > 0: floor(a - .35, a + .1, u, v, 0, .15); floor(a + .1, b, u, v, .15, .15)
                else: floor(-a - .1, -a + .35, u, v, .15, 0); floor(-b, -a - .1, u, v, .15, .15)
    def wall(P, Q, h=12): m.quad("c", [(P[0], -1, P[1]), (Q[0], -1, Q[1]), (Q[0], h, Q[1]), (P[0], h, P[1])]); m.quad("c", [(Q[0], -1, Q[1]), (P[0], -1, P[1]), (P[0], h, P[1]), (Q[0], h, Q[1])])
    q = np.linspace(88, -900, 200)
    for a, b in zip(q, q[1:]): floor(-ROAD, ROAD, a, b)
    e = [88.] + [v for c in J for v in (c + CROSS, c - CROSS)] + [-900.]
    for a, b in zip(e[::2], e[1::2]): walk(ROAD, FRONT if b > -860 else 9.5, a, b)
    for c in J:
        E = 110 if c == 0 else 74
        for s in (-1, 1):
            x0, x1 = sorted((s * ROAD, s * E)); floor(x0, x1, c + CROSS, c - CROSS)
            for t in (-1, 1):
                z0, z1 = sorted((c + t * CROSS, c + t * CFRONT))[::-1]; a = s * (ROAD + .1); x0, x1 = sorted((a, s * E)); floor(x0, x1, z0, z1, .15, .15)
                P = [(x0, .15, c + t * (CROSS + .1)), (x1, .15, c + t * (CROSS + .1)), (x1, 0, c + t * (CROSS - .35)), (x0, 0, c + t * (CROSS - .35))]; m.quad("c", P if t < 0 else P[::-1])
                wall((s * FRONT, c + t * CFRONT), (s * E, c + t * CFRONT))
            wall((s * E, c + 12), (s * E, c - 12))
    f = [88.] + [v for c in J for v in (c + CFRONT, c - CFRONT)] + [BRIDGE[0]]
    for a, b in zip(f[::2], f[1::2]):
        n = max(1, int((a - b) / 5)); q = np.linspace(a, b, n + 1)
        for u, v in zip(q, q[1:]):
            for s in (-1, 1): wall((s * FRONT, u), (s * FRONT, v))
    q = np.linspace(BRIDGE[0], -890, 36)
    for u, v in zip(q, q[1:]):
        for s in (-1, 1): wall((s * 9.5, u), (s * 9.5, v), 2)
    for z in (80, -885): wall((-14, z), (14, z))
    for s in (-1, 1): wall((s * 9.4, BRIDGE[0]), (s * 12, BRIDGE[0]), 2)
    for s in (-1, 1): m.cyl("c", np.array([s * 9.6, 0, -61.5]), .85, .85, 3, 10)
    save("collision", dict(collision=m))


if __name__ == "__main__":
    lights = []; total = 0
    edges = [(88., 10.)] + [(a - CFRONT, b + CFRONT) for a, b in zip(JUNCTIONS, JUNCTIONS[1:])]
    for i, (z0, z1) in enumerate(edges):
        ms = dict(ground=Mesh())
        ground_block(ms["ground"], z0 if i == 0 else z0, z1 - 2 * CFRONT)
        for s in (-1, 1):
            k = "L" if s < 0 else "R"; ms["shell" + k], ms["detail" + k] = Mesh(), Mesh(); block(i, z0, z1, s, ms["shell" + k], ms["detail" + k], lights)
        if i == 1: viaduct(ms["shellL"], ms["detailL"])
        t = save(f"block{i}", ms); total += t; print("block", i, t)
    sh, dt, g = Mesh(), Mesh(), Mesh()
    n = np.linspace(-700, BRIDGE[0], 4)
    for a, b in zip(n, n[1:]):
        for s in (-1, 1):
            x0, x1 = sorted((0, s * ROAD)); g.quad("road", [(x0, 0, a), (x1, 0, a), (x1, 0, b), (x0, 0, b)], uv=((x0, a), (x1, a), (x1, b), (x0, b))); x0, x1 = sorted((s * ROAD, s * 30)); g.quad("walk", [(x0, .15, a), (x1, .15, a), (x1, .15, b), (x0, .15, b)], uv=((x0, a), (x1, a), (x1, b), (x0, b)))
    sh.box("stone", (-60, -12, BRIDGE[0] - 1), (60, .14, -700), lin("#7c7f80"), "y")
    bridge(sh, dt, g, lights)
    sh.box("stone", (-60, -12, -900), (60, -.02, BRIDGE[1]), lin("#7c7f80")); g.quad("road", [(-ROAD, 0, BRIDGE[1]), (ROAD, 0, BRIDGE[1]), (ROAD, 0, -900), (-ROAD, 0, -900)], uv=((-ROAD, BRIDGE[1]), (ROAD, BRIDGE[1]), (ROAD, -900), (-ROAD, -900)), col=(.5, 0, 0))
    t = save("bridge", dict(ground=g, shellL=sh, detailL=dt)); print("bridge", t); total += t
    sk = Mesh(); skyline(sk); t = save("skyline", dict(shellL=sk)); print("skyline", t); total += t
    L = [[round(x + bend(z), 2), round(y + float(rise(z)), 2), z] for x, y, z in lights]
    json.dump(dict(lamps=L, junctions=JUNCTIONS, bend=[round(float(bend(z)), 3) for z in np.arange(0, -901, -5)]), open(OUT + "layout.json", "w"))
    lightmap(); collision()
    print("total", total, "lamps", len(L))
