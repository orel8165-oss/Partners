"""Builds all of Nova City: Mercy Avenue from build.py, four more avenues, and the districts around them.
Writes the GLB blocks, collision, baked lamp light, layout.json and the picture for the map. Run: python3 city.py
Every street meets Mercy Avenue at one of its seven junctions, so nothing the mission depends on moves."""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build as B
from build import Mesh, Facade, lin, spill, lamp, furniture, tree, far_walls, shopfront, next_sign, STYLES, SIGNC, METAL_DARK, OUT, ROAD, FRONT, CROSS, CFRONT, bend, hold, rise

AV = [-300., -160., 0., 160., 300.]
ST = [115., 0., -115., -230., -345., -460., -575., -690.]
HALO = -61.5            # the elevated line runs along this z
SEA = -3.0
SHORE, QUAY, EAST = -352., 173., 312.
R = np.random.default_rng(77)
PARK, TOWER, PLANET = (1, 4), (2, 2), (0, 6)      # column and row of the open blocks
LAMPS, POSTS, PARKED, FLAT = [], [], [], []       # lamps, things a car can hit, parked cars, and ground shapes for the map
WALLS = []                                        # closed outlines nobody can walk through

WEST = ["#d98f5f", "#c96f5c", "#e3c9a0", "#7fa3b5", "#d9b48a", "#c98a78", "#b8c4bd"]
NEON = ["#2b2f3a", "#3a2f45", "#23343d", "#453036", "#50483f", "#2d2a33"]
DOCK = ["#7a4a35", "#5c666b", "#80694a", "#4b5a60"]
GRASS, SAND = lin("#7c8c45") * 2.2, lin("#e0c594") * 2.6
GLOWS = ["#ff4f9a", "#45c4e6", "#ffb45a", "#c59bff", "#ff6a4a"]
# wall kinds in front.gdshader: bay width, floor height
KIND = {0: (3.2, 3.2), 1: (3.0, 3.6), 2: (1.6, 3.9), 3: (4.5, 3.3), 4: (6., 5.), 5: (3.1, 3.7), 6: (1.5, 4.)}


def pick(a): return a[int(R.integers(0, len(a)))]


class Part:
    """One city block: big shapes, and small things that are only drawn up close."""
    def __init__(self): self.sh, self.dt = Mesh(), Mesh()


def wall(F, u0, v0, u1, v1, kind, col):
    """A whole wall as one shape. The shader cuts the windows. uv counts windows across and floors up."""
    bw, fl = KIND[kind]; n = max(1, round((u1 - u0) / bw)); m = max(1, round((v1 - v0) / fl))
    F.s.quad("front", F.f([(u0, v0, 0), (u1, v0, 0), (u1, v1, 0), (u0, v1, 0)]), uv=((0, 0), (n, 0), (n, m), (0, m)), col=col, ao=(R.integers(0, 255) / 255.,) * 4, kind=kind)


def home(F, W, g, st):
    """Ground floor of a house: doors with steps, and low planting."""
    wall(F, 0, 0, W, g, st["kind"], st["col"])
    for u in np.arange(3.2, W - 2, 8.):
        F.box("metal", (u - .7, 0, 0), (u + .7, 2.5, .12), lin(pick(["#27485a", "#7a2f2a", "#3c4a3a", "#5a3b28"]))); F.box("stone", (u - 1, 0, 0), (u + 1, .22, 1.1), st["trim"]); F.box("stone", (u - 1, 2.6, 0), (u + 1, 2.78, .9), st["trim"])
        F.d.quad("glow", F.f([(u - .15, 2.55, .5), (u + .15, 2.55, .5), (u + .15, 2.55, .2), (u - .15, 2.55, .2)]), col=lin("#ffcf8a")); spill(F.f([(u, 2.5, .6)])[0], lin("#ffc98a"), 5., F.n)


def building(p, x0, x1, zn, zs, H, st, faces, where, shops=.9, face_kind=None):
    """A box of a building. zn is its north side (smaller z). faces lists the sides that look at a street."""
    k = st["kind"]; g = 4.5 if k != 4 else 0.; fl = KIND[k][1]; top = g + max(1, round((H - g) / fl)) * fl; W_ = dict(x=zs - zn, X=zs - zn, z=x1 - x0, Z=x1 - x0)
    for f in faces:
        W = W_[f]; org, al, out = dict(x=((x1, 0, zs), (0, 0, -1), (1, 0, 0)), X=((x0, 0, zn), (0, 0, 1), (-1, 0, 0)), z=((x0, 0, zs), (1, 0, 0), (0, 0, 1)), Z=((x1, 0, zn), (-1, 0, 0), (0, 0, -1)))[f]
        F = Facade(p.sh, p.dt, org, al, out); wall(F, 0, g, W, top, k, st["col"])
        if g:
            if R.random() < shops:
                n = max(1, int(round(W / 10.5)))
                for i in range(n): shopfront(F, W * i / n, W * (i + 1) / n, g, st, next_sign() if R.random() < .85 else None)
            else: home(F, W, g, st)
            F.box("stone", (-.05, g - .1, 0), (W + .05, g + .22, .32), st["trim"])
        c = .5 if k in (0, 1, 5) else .2
        F.box("stone", (-.1, top, -.35), (W + .1, top + (.45 if k != 0 else .9), c), st["trim"])
        if k in (1, 5):
            for j in range(3, int((top - g) / fl), 4): F.box("stone", (0, g + j * fl - .16, 0), (W, g + j * fl + .1, .2), st["trim"])
        if k == 0:  # balconies
            for u in np.arange(KIND[0][0] * 1.5, W - 2, KIND[0][0] * 2):
                for j in range(int((top - g) / fl)):
                    if R.random() < .45:
                        y = g + j * fl; F.box("stone", (u - 1.3, y + .1, 0), (u + 1.3, y + .24, 1.1), st["trim"]); F.box("metal", (u - 1.3, y + .95, 1.02), (u + 1.3, y + 1.02, 1.1), METAL_DARK, True)
                        for q in np.linspace(-1.27, 1.27, 8): F.box("metal", (u + q - .015, y + .24, 1.04), (u + q + .015, y + .95, 1.07), METAL_DARK, True)
        if where == "neon":
            for _ in range(max(1, int(W / 8))):  # upright signs, and tubes along the floors
                if R.random() < .75:
                    s = next_sign(); u = R.uniform(1, W - 1); h = R.uniform(4.2, 6.5); y = R.uniform(5.2, max(5.3, min(top - h - .5, 12))); w = h / 8 * 1.25; u_, v_ = s % 2 * .5, s // 2 / 8.; UV = ((u_, v_ + .125), (u_, v_), (u_ + .5, v_), (u_ + .5, v_ + .125))
                    F.box("metal", (u - .09, y - .1, .25), (u + .09, y + h + .1, .35 + w), METAL_DARK, False, "")
                    F.s.quad("sign", F.f([(u + .1, y, .3 + w), (u + .1, y, .3), (u + .1, y + h, .3), (u + .1, y + h, .3 + w)]), uv=(UV[1], UV[0], UV[3], UV[2])); F.s.quad("sign", F.f([(u - .1, y, .3), (u - .1, y, .3 + w), (u - .1, y + h, .3 + w), (u - .1, y + h, .3)]), uv=(UV[1], UV[0], UV[3], UV[2]))
                    spill(F.f([(u, y + 1, .8)])[0], lin(SIGNC[s]), 14.)
            if R.random() < .6: y = g + int(R.integers(1, 3)) * fl; F.s.quad("glow", F.f([(0, y, .06), (W, y, .06), (W, y + .09, .06), (0, y + .09, .06)]), col=lin(pick(GLOWS)) * 1.4)
            if R.random() < .3 and W > 12:
                s = next_sign(); u_, v_ = s % 2 * .5, s // 2 / 8.; w = W * .7; u = W * .15; h = w / 8
                F.s.quad("sign", F.f([(u, top + 1, -.5), (u + w, top + 1, -.5), (u + w, top + 1 + h, -.5), (u, top + 1 + h, -.5)]), uv=((u_, v_ + .125), (u_ + .5, v_ + .125), (u_ + .5, v_), (u_, v_)))
                for q in (.1, .9): F.box("metal", (u + w * q - .08, top, -.7), (u + w * q + .08, top + 1 + h, -.55), METAL_DARK)
    far_walls(p.sh, x0 + .02, x1 - .02, zn + .02, zs - .02, top, st["col"], "".join(f for f in "xXzZ" if f not in faces))
    for _ in range(int(R.integers(1, 3))):
        a, b, s = R.uniform(x0 + 2, max(x0 + 2.1, x1 - 4)), R.uniform(zn + 2, max(zn + 2.1, zs - 5)), R.uniform(1.4, 2.8); p.dt.box("metal", (a, top, b), (a + s, top + R.uniform(1, 2.2), b + s * 1.3), lin("#5c6266"), "Y")
    B.BUILT.append((x0, x1, zn, zs, top, st["col"], where))
    return top


def style(where):
    if where == "west": c = lin(pick(WEST)); return dict(kind=0, mat="stone", col=c, base=c * .8, trim=lin("#e6dac2"), frame=lin("#3a2b22"))
    if where == "neon":
        c = lin(pick(NEON)) * 1.5; return dict(kind=pick([3, 3, 1, 2]), mat="stone", col=c, base=c * .8, trim=c * 1.35, frame=METAL_DARK)
    if where == "dock": c = lin(pick(DOCK)); return dict(kind=4, mat="stone", col=c, base=c, trim=c * .7, frame=METAL_DARK)
    s = dict(pick(STYLES)); s["kind"] = 2 if s["kind"] == "glass" else (1 if s["mat"] == "brick" else 5)
    if s["kind"] == 2: s["col"] = s["span"]
    return s


def height(where): return {"west": R.uniform(8, 17), "neon": R.uniform(13, 31), "downtown": R.uniform(20, 48), "dock": R.uniform(9, 13)}[where]


def split(a, b, lo, hi, gap=None):
    """Cuts a to b into lots. gap is a (from, to) that stays open."""
    if gap and a < gap[0] and gap[1] < b: return split(a, gap[0], lo, hi) + split(gap[1], b, lo, hi)
    n = max(1, round((b - a) / R.uniform(lo, hi))); w = R.uniform(.8, 1.2, n); q = a + np.concatenate([[0], np.cumsum(w / w.sum())]) * (b - a)
    return list(zip(q, q[1:]))


def light(p, x, z, dx, dz, tall=1.):
    """A street lamp whose arm reaches along dx, dz."""
    c = lin("#23282d"); b = np.array([x, .15, z]); H = 6.7 * tall
    p.sh.cyl("metal", b, .13, .1, .7, 6, c, ao=(.6, 1)); p.sh.cyl("metal", b + [0, .7, 0], .07, .05, H - .6, 5, c, cap=False)
    hx, hz = x + dx * 2., z + dz * 2.; p.sh.box("metal", (min(x, hx) - .04, H + .08, min(z, hz) - .04), (max(x, hx) + .04, H + .18, max(z, hz) + .04), c)
    p.sh.box("glow", (hx - .3, H + .0, hz - .3), (hx + .3, H + .04, hz + .3), lin("#ffc078") * 2.2); p.dt.box("metal", (hx - .36, H + .04, hz - .36), (hx + .36, H + .16, hz + .36), c)
    LAMPS.append([float(hx), 6.4 * tall, float(hz)]); spill((hx, H, hz), lin("#ffb870"), 26. * tall, (0, -1, 0)); POSTS.append((x, z, .13))


def leafy(p, x, z, s=1., y=.15):
    """A cheaper tree for streets and parks."""
    c = lin("#4a3b2e"); b = np.array([x, y, z]); h = R.uniform(2.3, 3.) * s; p.sh.cyl("metal", b, .14 * s, .09 * s, h + .5, 5, c, cap=False); ce = b + [0, h + 1.3 * s, 0]; tone = lin(pick(["#77713a", "#6a6c35", "#8a7434"]))
    for _ in range(26):
        v = R.standard_normal(3); v /= np.linalg.norm(v); q = ce + v * [1.5 * s, 1.2 * s, 1.5 * s] * R.uniform(.5, 1); t = np.cross(v, [0, 1, .01]); t /= np.linalg.norm(t); u = np.cross(t, v); r = R.uniform(.62, .95) * s
        k = v[1] * .5 + .5; p.dt.quad("leaf", [q - t * r - u * r, q + t * r - u * r, q + t * r + u * r, q - t * r + u * r], col=tone * R.uniform(.7, 1.15) * (.6 + .4 * k), ao=(.5 + .5 * k,) * 4)
    # a plain crown that is still there when the leaves are too far away to draw
    for a in range(5):
        t0, t1 = a * 1.2566, (a + 1) * 1.2566; P = lambda t, r, yy: ce + [np.cos(t) * r * s, yy * s, np.sin(t) * r * s]
        p.sh.quad("front", [P(t1, .75, -.7), P(t0, .75, -.7), P(t0, 1.0, .25), P(t1, 1.0, .25)], col=tone * .55, kind=7); p.sh.quad("front", [P(t1, 1.0, .25), P(t0, 1.0, .25), P(t0, .2, .95), P(t1, .2, .95)], col=tone * .8, kind=7)
    FLAT.append(("tree", x, z, 1.7 * s)); POSTS.append((x, z, .16))


def palm(p, x, z):
    c = lin("#7a6248"); h = R.uniform(6.5, 9); a = R.uniform(0, 6.28); lean = np.array([np.cos(a), 0, np.sin(a)]) * .6; b = np.array([x, .15, z])
    for i in range(4): t0, t1 = i / 4, (i + 1) / 4; p.sh.cyl("metal", b + lean * t0 ** 2 + [0, h * t0, 0], .19 - .06 * t0, .19 - .06 * t1, h / 4 + .05, 6, c, cap=False)
    top = b + lean + [0, h, 0]
    for i in range(10):
        t = i * .628 + R.uniform(-.2, .2); d = np.array([np.cos(t), 0, np.sin(t)]); s = np.array([-d[2], 0, d[0]]) * .42; q = [top, top + d * 1.3 + [0, .55, 0], top + d * 2.5 + [0, .1, 0], top + d * 3.2 + [0, -1.1, 0]]; w = [.25, 1, .85, .1]; col = lin("#5f6b35") * R.uniform(.75, 1.2)
        for j in range(3):
            P = [q[j] - s * w[j], q[j] + s * w[j], q[j+1] + s * w[j+1], q[j+1] - s * w[j+1]]; p.sh.quad("front", P, col=col, kind=7); p.sh.quad("front", P[::-1], col=col * .8, kind=7)
    FLAT.append(("tree", x, z, 2.4)); POSTS.append((x, z, .2))


def bench(p, x, z, along="z"):
    f = (lambda P: P) if along == "z" else (lambda P: np.asarray(P, float)[:, [2, 1, 0]] * [1, 1, 1])
    for s in (-.7, .7): p.dt.box("metal", (x - .22, .15, z + s - .04), (x + .22, .6, z + s + .04), METAL_DARK)
    p.dt.box("metal", (x - .25, .58, z - .95), (x + .25, .64, z + .95), lin("#7a5538")); p.dt.box("metal", (x + .24, .7, z - .95), (x + .28, 1.1, z + .95), lin("#7a5538"))


def where_is(c): return ["west", "downtown", "downtown", "neon", "neon"][c]


def kerb_side(p, x, z0, z1, s, where):
    """Lamps, trees and street things along one side of an avenue. s is -1 on its west side."""
    n = 0
    for z in np.arange(z0 - 8.5, z1 + 7, -7.6):
        if abs(z - HALO) < 5: n += 1; continue
        if n % 3 == 0: light(p, x + s * 7.75, z, -s, 0)
        elif n % 3 == 1: palm(p, x + s * 8.3, z) if where == "west" else (leafy(p, x + s * 8.3, z) if where != "neon" or R.random() < .3 else furniture(p.sh, p.dt, x + s * 8.1, z, s))
        elif R.random() < .6: furniture(p.sh, p.dt, x + s * 8.1, z, s)
        if R.random() < .24 and z < z0 - 14 and z > z1 + 14: PARKED.append([float(x + s * 5.75), float(z), 0 if s < 0 else 1])
        n += 1


def street_side(p, x0, x1, c, t, where):
    """The same along a cross street. t is 1 on the south side."""
    n = 0
    for x in np.arange(x0 + 7, x1 - 5, 8.6):
        if n % 3 == 1: light(p, x, c + t * 6.8, 0, -t)
        elif n % 3 == 2 and where != "neon": leafy(p, x, c + t * 7.2, .85)
        elif n % 3 == 0 and R.random() < .4: p.dt.cyl("metal", np.array([x, .15, c + t * 7.2]), .26, .29, .95, 8, METAL_DARK)
        n += 1


def lanterns(p, x0, x1, z, y=7.2):
    """Paper lanterns on a sagging line across the street."""
    q = np.linspace(x0, x1, 9)
    Y = lambda x: y - 1.1 * np.sin((x - x0) / (x1 - x0) * np.pi)
    for a, b in zip(q, q[1:]):
        for o in (np.array([0, .02, 0]), np.array([0, 0, .02])):
            A, C = np.array([a, Y(a), z]), np.array([b, Y(b), z]); p.sh.quad("metal", [A - o, C - o, C + o, A + o], col=METAL_DARK); p.sh.quad("metal", [C - o, A - o, A + o, C + o], col=METAL_DARK)
    for i, a in enumerate(q[1:-1]):
        c = lin(["#ff6a4a", "#ffb45a", "#ff4f9a"][i % 3]); p.sh.cyl("glow", np.array([a, Y(a) - .62, z]), .2, .3, .3, 6, c * 1.5, cap=False); p.sh.cyl("glow", np.array([a, Y(a) - .32, z]), .3, .16, .28, 6, c * 1.5, cap=False); spill((a, Y(a) - .5, z), c, 7.)


def perimeter(p, c, r):
    """Buildings around the edge of a block, and taller ones inside it."""
    x0, x1, zs, zn = AV[c] + FRONT, AV[c+1] - FRONT, ST[r] - CFRONT, ST[r+1] + CFRONT; w = where_is(c); D = 17.; gap = (HALO - 4.5, HALO + 4.5) if r == 1 else None; sides = []
    for left in (True, False):
        if AV[c if left else c + 1] == 0: continue
        for a, b in split(zn, zs, 15, 25, gap):
            x = (x0, x0 + D) if left else (x1 - D, x1); f = "X" if left else "x"
            building(p, *x, a, b, height(w), style(w), f + ("z" if b > zs - .1 else "") + ("Z" if a < zn + .1 else ""), w, .92 if w != "west" else .5)
    lo = x0 + (20.5 if AV[c] == 0 else D); hi = x1 - (20.5 if AV[c+1] == 0 else D)
    for f, z in (("z", (zs - 15, zs)), ("Z", (zn, zn + 15))):
        for a, b in split(lo, hi, 15, 24): building(p, a, b, *z, height(w), style(w), f, w, .8 if w != "west" else .35)
    if w != "west":
        for a, b in split(lo + 4, hi - 4, 26, 34):
            z = (zs + zn) / 2 + R.uniform(-6, 6)
            if r == 1: z = zs - 33 if R.random() < .5 else zn + 30
            s = style(w); h = R.uniform(48, 105) if w == "downtown" else R.uniform(30, 52); d = R.uniform(18, 26) if r != 1 else 15
            far_walls(p.sh, a + 2, b - 2, z - d / 2, z + d / 2, h, s["col"], "xXzZ"); B.BUILT.append((a + 2, b - 2, z - d / 2, z + d / 2, h, s["col"], w))
            if R.random() < .5: p.sh.box("glow", ((a + b) / 2 - .2, h + 6, z - .2), ((a + b) / 2 + .2, h + 6.4, z + .2), lin("#ff3a30") * 2, ""); p.sh.cyl("metal", np.array([(a + b) / 2, h, z]), .2, .06, 6, 5, METAL_DARK, cap=False)
    if w == "west" and r != 1:  # a shared garden behind the houses
        lawn(p, lo + 3, hi - 3, zn + 19, zs - 19)
        for _ in range(7): leafy(p, R.uniform(lo + 6, hi - 6), R.uniform(zn + 23, zs - 23), R.uniform(1., 1.6))
    WALLS.append((x0, x1, zn, zs))


def lawn(p, x0, x1, zn, zs, y=.17):
    p.g.quad("grass", [(x0, y, zs), (x1, y, zs), (x1, y, zn), (x0, y, zn)], col=GRASS); FLAT.append(("lawn", x0, x1, zn, zs))


def park(p, c, r):
    """Fountain Park: lawns, paths, a round pond with jets, and a bandstand."""
    x0, x1, zs, zn = AV[c] + FRONT, AV[c+1] - 33., ST[r] - CFRONT, ST[r+1] + CFRONT; mx, mz = (x0 + x1) / 2, (zs + zn) / 2
    for a, b in ((x0 + 1, mx - 3), (mx + 3, x1)):
        for e, f in ((zn + 1, mz - 3), (mz + 3, zs - 1)): lawn(p, a, b, e, f)
    s = lin("#b9ad99")
    def disc(m, r0, r1, y, col, n=28):
        for i in range(n):
            a, b = i * 2 * np.pi / n, (i + 1) * 2 * np.pi / n; P = lambda t, r: (mx + np.cos(t) * r, y, mz + np.sin(t) * r)
            p.g.quad(m, [P(b, r0), P(a, r0), P(a, r1), P(b, r1)][::-1] if r0 > 0 else [P(a, 0), P(b, r1), P((a + b) / 2, r1), P(a, r1)], uv=((0, 0),) * 4, col=col)
    disc("walk", 9, 15, .18, (1, 1, 1)); p.sh.cyl("stone", np.array([mx, .15, mz]), 9.4, 9.4, .6, 28, s, cap=False); p.sh.cyl("stone", np.array([mx, .15, mz]), 8.9, 8.9, .6, 28, s * .7, cap=False, f=lambda P: P[::-1]); disc("stone", 8.9, 9.4, .75, s)
    disc("pool", .9, 8.95, .55, (1, 1, 1))
    for rr, y0, h in ((1.0, .15, 2.2), (.5, 2.3, 1.7)): p.sh.cyl("stone", np.array([mx, y0, mz]), rr * .7, rr * .45, h, 12, s, cap=False)
    for rr, y0 in ((2.6, 2.1), (1.4, 3.8)): p.sh.cyl("stone", np.array([mx, y0, mz]), .5, rr, .35, 16, s); p.sh.cyl("glow", np.array([mx, y0 - .03, mz]), rr * .8, rr * .9, .06, 16, lin("#9fd4e8") * .5, cap=False)
    spill((mx, 3, mz), lin("#a8d8ee"), 40.); FLAT.append(("pool", mx, mz, 9.)); WALLS.append(("disc", mx, mz, 9.5))
    for a in np.arange(0, 6.28, .785): bench(p, mx + np.cos(a) * 12.5, mz + np.sin(a) * 12.5); light(p, mx + np.cos(a + .39) * 14.2, mz + np.sin(a + .39) * 14.2, 0, 0, .62)
    bx, bz = x0 + 22, zn + 20; p.sh.cyl("stone", np.array([bx, .15, bz]), 4.6, 4.6, .7, 8, s)
    for a in np.arange(0, 6.28, .785): p.sh.cyl("metal", np.array([bx + np.cos(a) * 4.1, .85, bz + np.sin(a) * 4.1]), .1, .1, 3.2, 6, lin("#dcd2bd"), cap=False)
    p.sh.cyl("metal", np.array([bx, 4.05, bz]), 5.2, .3, 1.9, 8, lin("#47675f") * .8); spill((bx, 3.6, bz), lin("#ffc98a"), 24.); p.sh.cyl("glow", np.array([bx, 3.9, bz]), .5, .5, .12, 8, lin("#ffcf8a") * 2); WALLS.append(("disc", bx, bz, 4.7)); FLAT.append(("round", bx, bz, 5., "#47675f"))
    for _ in range(46):
        x, z = R.uniform(x0 + 3, x1 - 3), R.uniform(zn + 3, zs - 3)
        if abs(x - mx) > 5 and abs(z - mz) > 5 and np.hypot(x - mx, z - mz) > 17 and np.hypot(x - bx, z - bz) > 8: leafy(p, x, z, R.uniform(1., 1.7))
    WALLS.append((x1, AV[c+1] - FRONT, zn, zs))


def tower(p, c, r):
    """VANTAGE Tower on its own square: a glass needle with cold white edges that can be seen from all over the city."""
    x0, x1, zs, zn = 33., AV[c+1] - FRONT, ST[r] - CFRONT, ST[r+1] + CFRONT; mx, mz = 98., (zs + zn) / 2; col = lin("#3a4b5a"); ice = lin("#e6f0f5"); st = dict(kind=6, mat="metal", col=col, base=col, trim=lin("#8d98a1"), frame=METAL_DARK)
    y = 0.
    for w, h in ((34., 16.), (27., 64.), (21., 44.), (14., 32.)):
        a = w / 2
        for org, al, out in (((mx + a, y, mz + a), (0, 0, -1), (1, 0, 0)), ((mx - a, y, mz - a), (0, 0, 1), (-1, 0, 0)), ((mx - a, y, mz + a), (1, 0, 0), (0, 0, 1)), ((mx + a, y, mz - a), (-1, 0, 0), (0, 0, -1))):
            F = Facade(p.sh, p.dt, org, al, out)
            if y == 0:
                for i in range(6): F.glass(w * i / 6 + .1, .2, w * (i + 1) / 6 - .1, 7.5, .05, .95, 2); F.box("metal", (w * i / 6 - .12, 0, 0), (w * i / 6 + .12, h, .5), st["trim"])
                wall(F, 0, 7.6, w, h, 6, col); spill(F.f([(w / 2, 5, 2)])[0], ice, 60.)
                sg = 15; u_, v_ = .5, 7 / 8.; F.s.quad("sign", F.f([(w/2 - 8, 8.2, .6), (w/2 + 8, 8.2, .6), (w/2 + 8, 10.2, .6), (w/2 - 8, 10.2, .6)]), uv=((u_, v_ + .125), (u_ + .5, v_ + .125), (u_ + .5, v_), (u_, v_)))
            else: wall(F, 0, 0, w, h, 6, col)
            F.s.quad("glow", F.f([(0, 0, .05), (.35, 0, .05), (.35, h, .05), (0, h, .05)]), col=ice * 1.1); F.s.quad("glow", F.f([(w - .35, 0, .05), (w, 0, .05), (w, h, .05), (w - .35, h, .05)]), col=ice * 1.1)
            F.box("metal", (-.2, h - .4, -.2), (w + .2, h + .2, .3), st["trim"])
        p.sh.quad("roof", [(mx - a, y + h, mz + a), (mx + a, y + h, mz + a), (mx + a, y + h, mz - a), (mx - a, y + h, mz - a)], col=lin("#2a2c30")); y += h
    p.sh.cyl("metal", np.array([mx, y, mz]), .8, .1, 24, 8, lin("#8d98a1"), cap=False); p.sh.box("glow", (mx - .4, y + 24, mz - .4), (mx + .4, y + 24.8, mz + .4), ice * 3, "")
    B.BUILT.append((mx - 17, mx + 17, mz - 17, mz + 17, y, col, "tower")); WALLS.append((mx - 17, mx + 17, mz - 17, mz + 17)); WALLS.append((FRONT, x0, zn, zs)); FLAT.append(("plaza", x0, x1, zn, zs))
    for sx in (-1, 1):
        for sz in (-1, 1): lawn(p, *sorted((mx + sx * 24, mx + sx * 46)), *sorted((mz + sz * 24, mz + sz * 44)))
    for x in np.arange(x0 + 8, x1 - 2, 11.):
        for z in (zs - 6, zn + 6):
            if abs(x - mx) > 7: leafy(p, x, z, 1.1)
    for z in np.arange(zn + 12, zs - 8, 13.): light(p, x1 - 7, z, 0, 0, .7); light(p, x0 + 6, z, 0, 0, .7); bench(p, x1 - 9, z + 5)


def planetarium(p, c, r):
    """The planetarium on Observatory Hill, with a copper dome."""
    x0, x1, zs, zn = AV[c] + FRONT, AV[c+1] - FRONT, ST[r] - CFRONT, ST[r+1] + CFRONT; mx, mz = (x0 + x1) / 2, (zs + zn) / 2; s = lin("#d8cbb6"); cu = lin("#47776b")
    for a, b in ((x0 + 1, mx - 4), (mx + 4, x1 - 1)): lawn(p, a, b, zn + 1, zs - 1)
    p.sh.cyl("stone", np.array([mx, .1, mz]), 24, 23, 1.2, 32, s * .8); p.sh.cyl("stone", np.array([mx, 1.3, mz]), 17, 17, 8, 32, s, cap=False); p.sh.cyl("stone", np.array([mx, 9.3, mz]), 17.8, 17.8, 1.2, 32, s * 1.05)
    for a in np.arange(0, 6.28, 2 * np.pi / 16):
        p.sh.cyl("stone", np.array([mx + np.cos(a) * 19.5, 1.3, mz + np.sin(a) * 19.5]), .55, .48, 7.4, 10, s, cap=False)
        q = a + np.pi / 16; d = np.array([np.cos(q), 0, np.sin(q)]); t = np.array([d[2], 0, -d[0]]); C = np.array([mx, 0, mz]) + d * 17.06; p.sh.quad("glow", [C - t * 1.1 + [0, 2, 0], C + t * 1.1 + [0, 2, 0], C + t * 1.1 + [0, 7, 0], C - t * 1.1 + [0, 7, 0]], col=lin("#ffcf8a") * .55); spill(C + d * 2 + [0, 4, 0], lin("#ffc98a"), 24.)
    p.sh.cyl("stone", np.array([mx, 8.7, mz]), 20.4, 20.4, .9, 32, s)
    q = np.linspace(0, np.pi / 2, 8)
    for a, b in zip(q, q[1:]): p.sh.cyl("metal", np.array([mx, 10.5 + np.sin(a) * 15, mz]), np.cos(a) * 16, max(np.cos(b) * 16, .05), (np.sin(b) - np.sin(a)) * 15, 28, cu * (1 if int(a * 9) % 2 else .88), cap=False)
    p.sh.box("glow", (mx - .5, 15, mz + 13.2), (mx + .5, 24, mz + 13.6), lin("#45c4e6"), ""); B.BUILT.append((mx - 15, mx + 15, mz - 15, mz + 15, 24., cu, "planet")); WALLS.append(("disc", mx, mz, 24.2)); FLAT.append(("round", mx, mz, 24., "#d8cbb6")); FLAT.append(("dome", mx, mz, 16.5))
    for _ in range(40):
        x, z = R.uniform(x0 + 4, x1 - 4), R.uniform(zn + 4, zs - 4)
        if np.hypot(x - mx, z - mz) > 29 and abs(x - mx) > 7: leafy(p, x, z, R.uniform(1.1, 1.8))
    for z in np.arange(zn + 8, zs - 4, 12.):
        if abs(z - mz) > 26: light(p, mx - 4.6, z, 0, 0, .62); light(p, mx + 4.6, z, 0, 0, .62)


def beach(p):
    """The Esplanade and its beach, and a pier with a big wheel (the wheel itself is wheel.glb)."""
    q = np.arange(QUAY, -712, -35.); wood = lin("#8a6a4c")
    for a, b in zip(q, q[1:]):
        p.g.quad("walk", [(-318, .15, a), (-312.4, .15, a), (-312.4, .15, b), (-318, .15, b)], uv=((-318, a), (-312, a), (-312, b), (-318, b)))
        for (xa, ya), (xb, yb) in (((-318, .12), (SHORE, -2.2)), ((SHORE, -2.2), (SHORE - 30, -4.5))): p.g.quad("sand", [(xb, yb, a), (xa, ya, a), (xa, ya, b), (xb, yb, b)], col=SAND * (1 if xb > SHORE - 1 else .6))
    FLAT.append(("sand", SHORE - 4, -318, -712, QUAY))
    for z in np.arange(QUAY - 12, -708, -15.):
        if abs(z + 230) > 14: palm(p, -315.5, z); 
        if int(z) % 2: light(p, -311, z - 7, 1, 0)
        else: bench(p, -314.5, z - 7)
    for i in range(44):  # sunshades and loungers
        x, z = R.uniform(-342, -324), R.uniform(-690, 160)
        if abs(z + 230) < 26: continue
        y = .12 - (-318 - x) / 34 * 2.32; c = lin(pick(["#d2503c", "#e9d9b8", "#3f86a0", "#e0a03c"])); p.sh.cyl("metal", np.array([x, y, z]), .03, .03, 2.1, 4, lin("#dcd2bd"), cap=False); p.sh.cyl("metal", np.array([x, y + 1.95, z]), 1.5, .05, .5, 8, c, cap=False); p.sh.cyl("metal", np.array([x, y + 1.95, z]), 1.5, .05, .5, 8, c * .5, cap=False, f=lambda P: P[::-1])
        for s in (-.8, .8): p.dt.box("metal", (x - .9, y + .2, z + s - .3), (x + .9, y + .3, z + s + .3), lin("#e9d9b8"))
        FLAT.append(("dot", x, z, 1.5, "#%02x%02x%02x" % tuple(int(255 * min(1, v) ** .45) for v in c)))
    for z in (-60., -420.):  # lifeguard huts
        p.sh.box("metal", (-335, .8, z - 1.5), (-332, 3.2, z + 1.5), lin("#c96f5c"), ""); p.sh.box("metal", (-335.5, 3.2, z - 2), (-331.5, 3.4, z + 2), lin("#e9d9b8"), "")
        for dx in (-334.8, -332.2):
            for dz in (-1.3, 1.3): p.sh.box("metal", (dx - .1, -1.6, z + dz - .1), (dx + .1, .8, z + dz + .1), wood)
    c = -230.
    for a, b, h in ((-318., -384., 9.), (-384., -428., 22.)):
        p.g.quad("plank", [(b, .16, c + h), (a, .16, c + h), (a, .16, c - h), (b, .16, c - h)], col=wood); FLAT.append(("plank", b, a, c - h, c + h))
        for s in (-1, 1):
            p.sh.box("metal", (b, -.35, c + s * h - .15), (a, .16, c + s * h + .15), wood * .6, "")
            for y in (.65, 1.15): p.sh.box("metal", (b, y, c + s * h - .04), (a, y + .07, c + s * h + .04), lin("#dcd2bd"), "")
            for x in np.arange(b + 2, a, 5.5): p.sh.cyl("metal", np.array([x, -5, c + s * (h - .4)]), .28, .28, 5, 6, wood * .5, cap=False); p.dt.box("metal", (x - .04, .16, c + s * h - .04), (x + .04, 1.2, c + s * h + .04), lin("#dcd2bd"))
    for s in (-1, 1): p.sh.box("metal", (-384.1, .65, c + s * 15.5 - 6.5), (-384, 1.22, c + s * 15.5 + 6.5), lin("#dcd2bd"), "")
    p.sh.box("metal", (-428.1, .65, c - 22), (-428, 1.22, c + 22), lin("#dcd2bd"), "")
    for x in np.arange(-326, -380, -13.):
        for s in (-1, 1): light(p, x, c + s * 8., 0, 0, .68)
    for i, x in enumerate((-392., -400.)):
        for s in (-1, 1):
            col = lin(["#d2503c", "#3f86a0", "#e0a03c", "#c98a78"][i * 2 + (s > 0)]); z = c + s * 17.; p.sh.box("metal", (x - 3, .16, z - 2), (x + 3, 3., z + 2), col, ""); p.sh.cyl("metal", np.array([x, 3., z]), 4., .1, 1.9, 4, lin("#e9d9b8")); F = Facade(p.sh, p.dt, (x - 3, .16, z - s * 2), (1, 0, 0), (0, 0, -s)) if s < 0 else Facade(p.sh, p.dt, (x + 3, .16, z - s * 2), (-1, 0, 0), (0, 0, -s)); F.glass(.4, 1, 5.6, 2.5, .03, .95, 2); spill((x, 2.5, z - s * 3), lin("#ffc98a"), 20.); WALLS.append((x - 3, x + 3, z - 2, z + 2)); B.BUILT.append((x - 3, x + 3, z - 2, z + 2, 4., col, "kiosk"))
    for s in (-1, 1):  # legs of the wheel
        for t in (-1, 1):
            for o in (np.array([.35, 0, 0]), np.array([0, 0, .35])): a, b = np.array([-414 + s * 3.4, .16, c + t * 9.]), np.array([-414 + s * 1.9, 25., c]); p.sh.quad("metal", [a - o, a + o, b + o * .6, b - o * .6], col=lin("#e6f0f5")); p.sh.quad("metal", [a + o, a - o, b - o * .6, b + o * .6], col=lin("#e6f0f5"))
    p.sh.cyl("metal", np.array([-416.4, 25, c]), .9, .9, 4.8, 10, lin("#8d98a1"), axis="x"); spill((-409, 12, c), lin("#ff9a6a"), 150.); WALLS.append((-419, -409, c - 10, c + 10))


def wheel():
    """The big wheel, built around its hub so the game can turn it."""
    m = Mesh(); n = 20; r = 21.; w = lin("#e6f0f5")
    for i in range(n):
        a, b = i * 2 * np.pi / n, (i + 1) * 2 * np.pi / n; P = lambda t, q, x: np.array([x, np.cos(t) * q, np.sin(t) * q])
        for x in (-1.5, 1.5):
            for q in (r, r - 2.2): m.quad("metal", [P(a, q - .2, x), P(b, q - .2, x), P(b, q + .2, x), P(a, q + .2, x)], col=w); m.quad("metal", [P(b, q - .2, x), P(a, q - .2, x), P(a, q + .2, x), P(b, q + .2, x)], col=w)
            d = P(a + np.pi / 2, .1, 0); m.quad("metal", [P(a, 0, x) - d, P(a, 0, x) + d, P(a, r, x) + d, P(a, r, x) - d], col=w); m.quad("metal", [P(a, 0, x) + d, P(a, 0, x) - d, P(a, r, x) - d, P(a, r, x) + d], col=w)
            c = lin(GLOWS[i % 5]) * 1.8; s = np.sign(x) * .06; Q = [P(a, r - 1.9, x + s), P(b, r - 1.9, x + s), P(b, r - .4, x + s), P(a, r - .4, x + s)]; m.quad("glow", Q, col=c); m.quad("glow", Q[::-1], col=c)
        g = P(a, r + .3, 0); m.box("metal", g - [1.2, 1.1, .9], g + [1.2, 1.1, .9], lin(["#d2503c", "#3f86a0", "#e0a03c"][i % 3]), "")
    return m


def docks(p):
    """South of the last street: warehouses, stacks of containers, two cranes, a ship and the lighthouse."""
    z0, z1 = 125.6, QUAY; con = lin("#6f7274")
    p.g.quad("slab", [(-318, .15, z1), (330, .15, z1), (330, .15, z0), (-318, .15, z0)], col=lin("#8d8e90") * 2.2); p.sh.box("stone", (-318, -6, z1), (330, .15, z1 + .6), con, "Z"); FLAT.append(("dock", -318, 330, z0, z1))
    for x0, x1 in ((-128, -84), (-62, -20), (196, 246)):
        building(p, x0, x1, 127.5, 150, 11.5, style("dock"), "xXzZ", "dock"); WALLS.append((x0, x1, 127.5, 150))
        for x in np.arange(x0 + 7, x1 - 4, 12.): p.sh.box("metal", (x - 2.6, 0, 150), (x + 2.6, 4.6, 150.15), lin("#39424a")); p.sh.box("glow", (x - .5, 5.2, 150), (x + .5, 5.4, 150.6), lin("#ffb060") * 2); spill((x, 5, 151.5), lin("#ffa850"), 22.)
    cols = [lin(c) for c in ("#a8482f", "#2f5a73", "#b0863e", "#6d7579", "#7c3a30", "#3e5f58")]
    for bx in (36, 58, 80, 124, 146, 168):
        for k in range(3):
            n = int(R.integers(1, 5)); z = 131 + k * 3.
            for j in range(n): c = pick(cols); p.sh.box("ribs", (bx - 6.1, .15 + j * 2.6, z), (bx + 6.1, .15 + j * 2.6 + 2.55, z + 2.45), c, "Y" if j else "Y"); B.BUILT.append((bx - 6.1, bx + 6.1, z, z + 2.45, j * 2.6 + 2.6, c, "box")) if j == n - 1 else None
        WALLS.append((bx - 6.1, bx + 6.1, 131, 139.5))
    y = lin("#d08a2e")
    for cx in (70., 150.):  # gantry cranes
        for x in (cx - 8, cx + 8):
            for z in (154., 170.): p.sh.box("metal", (x - .6, .15, z - .6), (x + .6, 27, z + .6), y, ""); WALLS.append((x - .8, x + .8, z - .8, z + .8))
            p.sh.box("metal", (x - .5, 26, 150), (x + .5, 27.6, 174), y, ""); p.sh.box("metal", (x - .4, 13, 154), (x + .4, 14, 170), y, "")
        p.sh.box("metal", (cx - 8, 26.2, 161), (cx + 8, 27.4, 163), y, ""); p.sh.box("metal", (cx - 2, 28, 140), (cx + 2, 30, 212), y, ""); p.sh.box("metal", (cx - 1, 30, 160), (cx + 1, 41, 162), y, ""); p.sh.box("metal", (cx - 2, 24.5, 176), (cx + 2, 27, 181), lin("#e9d9b8"), "")
        for e in (142, 210):
            a, b = np.array([cx, 41, 161]), np.array([cx, 30, e]); o = np.array([.18, 0, 0]); p.sh.quad("metal", [a - o, a + o, b + o, b - o], col=y); p.sh.quad("metal", [a + o, a - o, b - o, b + o], col=y)
        p.sh.box("glow", (cx - .3, 41, 160.7), (cx + .3, 41.6, 161.3), lin("#ff3a30") * 2.4, ""); B.BUILT.append((cx - 2, cx + 2, 142, 205, 30., y, "crane")); spill((cx, 20, 168), lin("#ffb060"), 200., (0, -1, 0))
    hull = lin("#39333a"); x0, x1, za, zb = 44., 178., 181., 203.  # the ship
    p.sh.box("metal", (x0, -4, za), (x1, 5, zb), hull); p.sh.box("metal", (x0, 5, za), (x1, 5.5, zb), lin("#a8482f")); p.sh.quad("metal", [(x1, -4, za), (x1, 5.5, za), (x1 + 14, 6.5, (za + zb) / 2), (x1 + 9, -4, (za + zb) / 2)], col=hull); p.sh.quad("metal", [(x1, -4, zb), (x1 + 9, -4, (za + zb) / 2), (x1 + 14, 6.5, (za + zb) / 2), (x1, 5.5, zb)], col=hull)
    F = Facade(p.sh, p.dt, (x0 + 4, 5.5, za + 2), (0, 0, 1), (-1, 0, 0)); far_walls(p.sh, x0 + 4, x0 + 16, za + 2, zb - 2, 20., lin("#d8dadc"), "xXzZ"); FLAT.append(("ship", x0, x1, za, zb))
    for bx in np.arange(x0 + 26, x1 - 6, 13.):
        for k in range(6): n = int(R.integers(1, 4)); c = pick(cols); p.sh.box("ribs", (bx - 6.1, 5.5, za + 2.4 + k * 2.9), (bx + 6.1, 5.5 + n * 2.6, za + 4.9 + k * 2.9), c)
    for x in np.arange(-300, 325, 27.):
        light(p, x, 168., 0, 0, 1.25)
        if x < -135: palm(p, x + 9, 150); leafy(p, x + 16, 140, 1.2); bench(p, x + 4, 166)
    for a, b in ((-312, -232), (-226, -140)): lawn(p, a, b, 129, 158)
    for x in np.arange(-130, 322, 11.): p.dt.cyl("metal", np.array([x, .15, z1 - 1.2]), .3, .22, .6, 8, METAL_DARK)
    for x in np.arange(-316, -132, 3.): p.dt.box("metal", (x - .04, .15, z1 - .3), (x + .04, 1.2, z1 - .2), lin("#dcd2bd"))
    p.sh.box("metal", (-318, 1.15, z1 - .3), (-132, 1.22, z1 - .2), lin("#dcd2bd"), "")
    # Pier 9 memorial: a stone finger with a row of tall lights
    p.sh.box("stone", (-46, -6, z1), (-34, .15, 214), con, ""); FLAT.append(("dock", -46, -34, z1, 214))
    for z in np.arange(180, 212, 8.):
        for x in (-45, -35): p.sh.box("stone", (x - .35, .15, z - .35), (x + .35, 3.2, z + .35), lin("#cfc4ae"), ""); p.sh.box("glow", (x - .36, 2.6, z - .36), (x + .36, 2.9, z + .36), lin("#ffcf8a"), ""); spill((x, 2.8, z), lin("#ffc98a"), 9.); POSTS.append((x, z, .4))
    p.sh.box("stone", (-43, .15, 209), (-37, 4.2, 210), lin("#59636b"), ""); WALLS.append((-43, -37, 209, 210))
    # the lighthouse on its breakwater
    for i in range(16): t = i / 15; x, z = -318 + 12 * t, QUAY + 40 * t; s = R.uniform(4.5, 6); p.sh.box("stone", (x - s, -6, z - 3), (x + s, .2 + R.uniform(-.5, .3), z + 3), con * R.uniform(.6, .9), "")
    L = np.array([-306., 0., 214.]); p.sh.cyl("stone", L + [0, -6, 0], 8, 7, 6.6, 14, con * .8); FLAT.append(("round", L[0], L[2], 7., "#8b8780"))
    for i in range(5): p.sh.cyl("stone", L + [0, .6 + i * 4.4, 0], 3.1 - i * .25, 2.85 - i * .25, 4.4, 14, lin("#e6dac2") if i % 2 == 0 else lin("#a33a22"), cap=False)
    p.sh.cyl("metal", L + [0, 22.6, 0], 2.9, 2.9, .4, 14, METAL_DARK); p.sh.cyl("glow", L + [0, 23, 0], 1.3, 1.3, 2.4, 12, lin("#ffe2a8") * 4, cap=False); p.sh.cyl("metal", L + [0, 25.4, 0], 2., .1, 1.6, 12, lin("#a33a22")); spill(L + [0, 8, 0], lin("#ffe2a8"), 60.); FLAT.append(("dome", L[0], L[2], 3.))


def east(p, r):
    """Buildings along the far side of the last avenue, with the city rising behind them."""
    zs, zn = ST[r] - CFRONT, ST[r+1] + CFRONT
    if r == 0: zs = QUAY - 46
    zs, zn = ST[r] - (0 if r else 0), ST[r+1]
    for a, b in split(zn, zs, 15, 24, (HALO - 4.5, HALO + 4.5) if r == 1 else None): building(p, EAST, EAST + 18, a, b, height("neon"), style("neon"), "X", "neon")
    for a, b in split(zn, zs, 26, 36, (HALO - 9, HALO + 9) if r == 1 else None): s = style("neon"); far_walls(p.sh, 336 + R.uniform(0, 8), 360, a + 2, b - 2, R.uniform(34, 62), s["col"], "XzZ")
    if r == 1: p.sh.quad("glow", [(EAST + 24, 0, HALO - 6), (EAST + 24, 0, HALO + 6), (EAST + 24, 22, HALO + 6), (EAST + 24, 22, HALO - 6)][::1], col=(0, 0, 0)); p.sh.box("stone", (EAST + 4, 10, HALO - 4.6), (EAST + 23, 20, HALO + 4.6), lin("#3a3d44"), "Y")


def riverside(p):
    """The walk along the river north of the last street."""
    for xa, xb in ((-352., -30.), (30., 330.)):
        q = np.linspace(xa, xb, 8)
        for a, b in zip(q, q[1:]): p.g.quad("walk", [(a, .149, -700), (b, .149, -700), (b, .149, -712), (a, .149, -712)], uv=((a, -700), (b, -700), (b, -712), (a, -712)))
        p.sh.box("stone", (xa, -6, -713), (xb, .14, -712), lin("#7c7f80"), "y"); p.sh.quad("stone", [(xa, .14, -712), (xb, .14, -712), (xb, .14, -713), (xa, .14, -713)], col=lin("#9aa3a8")); p.sh.box("metal", (xa, 1.15, -712.3), (xb, 1.22, -712.2), METAL_DARK, "")
        for x in np.arange(xa + 1, xb, 3.): p.dt.box("metal", (x - .04, .15, -712.3), (x + .04, 1.2, -712.2), METAL_DARK)
        for k, x in enumerate(np.arange(xa + 8, xb - 4, 12.)):
            if abs(x + 300) < 8: continue
            light(p, x, -708.5, 0, 1) if k % 2 else leafy(p, x, -706.5, 1.2)
            if k % 2 == 0: bench(p, x + 5, -708)
    FLAT.append(("walk", -318, 330, -712, -700))


def viaduct(p):
    """The Halo Line, from the station hall in Westside to the last row of towers in the east."""
    z = HALO; c = lin("#6d757b"); d = lin("#3c4348"); q = np.linspace(-180, 330, 9)
    for a, b in zip(q, q[1:]):
        p.sh.box("stone", (a, 8.2, z - 2.6), (b, 9.1, z + 2.6), c, "xX"); p.sh.box("metal", (a, 9.1, z - 2.75), (b, 10, z - 2.5), d, "xX"); p.sh.box("metal", (a, 9.1, z + 2.5), (b, 10, z + 2.75), d, "xX")
        for s in (-1, 1): p.sh.quad("glow", [(a, 8.75, z + s * 2.61), (b, 8.75, z + s * 2.61), (b, 8.85, z + s * 2.61), (a, 8.85, z + s * 2.61)][::s], col=lin("#e6f0f5") * .9)
    for x in np.arange(-178, 328, 3.1):
        if min(abs(x - a) for a in AV) < 34: p.dt.box("stone", (x, 7.7, z - 2.3), (x + .5, 8.2, z + 2.3), c * .8, "y")
    for x in (-169.6, -150.4, -120, -90, -60, -34, -9.6, 9.6, 34, 60, 90, 120, 150.4, 169.6, 200, 230, 260, 290.4, 309.6):
        p.sh.cyl("stone", np.array([x, .1, z]), .8, .7, 6.4, 12, c, cap=False, ao=(.5, 1)); p.sh.box("stone", (x - 1.1, 6.5, z - 2.4), (x + 1.1, 7.7, z + 2.4), c, "")
        if min(abs(abs(x - a) - 9.6) for a in AV) < .1: POSTS.append((x, z, .85)); WALLS.append(("disc", x, z, .85))
    for X in (-160, 0, 160, 300):
        w = 7.; u_, v_ = .5, 4 / 8.
        for s in (-1, 1):
            x = -w / 2 if s > 0 else w / 2; p.sh.quad("sign", [(X + x, 7.75, z + s * 2.66), (X - x, 7.75, z + s * 2.66), (X - x, 8.62, z + s * 2.66), (X + x, 8.62, z + s * 2.66)], uv=((u_, v_ + .125), (u_ + .5, v_ + .125), (u_ + .5, v_), (u_, v_)))
    FLAT.append(("rail", -180, 330, z - 2.6, z + 2.6))


def far_land(sh):
    """The far bank, and hills behind it."""
    for k in range(60):
        x = R.uniform(-560, 620); z = R.uniform(-1060, -930); w, h = R.uniform(18, 40), R.uniform(14, 90) * (1 if abs(x) < 300 else .5)
        if abs(x) < 24: continue
        far_walls(sh, x - w / 2, x + w / 2, z - 12, z + 12, h, STYLES[k % len(STYLES)]["col"], "xXz")
    sh.box("stone", (-700, -6, -1100), (-60, .1, -902), lin("#5c5f45"), "XxZY"); sh.box("stone", (60, -6, -1100), (700, .1, -902), lin("#5c5f45"), "XxZY")
    q = np.linspace(-760, 900, 34); h = 60 + 70 * np.abs(np.sin(q * .006 + 1)) + R.uniform(-12, 12, 34)
    for i in range(33): sh.quad("front", [(q[i], -4, -1180), (q[i+1], -4, -1180), (q[i+1], h[i+1], -1260), (q[i], h[i], -1260)], col=lin("#3f4a3a"), kind=7)
    for k in range(40): z = R.uniform(-720, 190); w, d, h = R.uniform(18, 34), R.uniform(18, 34), R.uniform(40, 110); x = R.uniform(385, 470); far_walls(sh, x - w / 2, x + w / 2, z - d / 2, z + d / 2, h, style("neon")["col"], "XzZ")


def roads(g):
    """Every avenue but Mercy, and every street piece that does not touch it."""
    def strip(m, x0, x1, za, zb, y, X):
        q = np.linspace(za, zb, max(1, round(abs(za - zb) / 38)) + 1)
        for a, b in zip(q, q[1:]): g.quad(m, [(x0, y, a), (x1, y, a), (x1, y, b), (x0, y, b)], uv=((x0 - X, a), (x1 - X, a), (x1 - X, b), (x0 - X, b)), col=(0, 0, 0))
    def kerb(x, za, zb, s): P = [(x, 0, za), (x, 0, zb), (x, .15, zb), (x, .15, za)]; g.quad("curb", P if s > 0 else P[::-1], col=lin("#8b8780"), ao=(.6, .6, 1, 1))
    for X in AV:
        zt = ST[0] + CROSS; 
        if X: strip("road", X - ROAD, X, zt, ST[-1] - CROSS, 0, X); strip("road", X, X + ROAD, zt, ST[-1] - CROSS, 0, X)
        for s in (-1, 1):
            if not X: continue
            a, b = sorted((X + s * ROAD, X + s * (FRONT + .6)))
            if (X == AV[0] and s < 0) or (X == AV[-1] and s > 0): strip("walk", a, b, zt + 5, ST[-1] - 10.6, .15, X); kerb(X + s * ROAD, zt, ST[-1] - CROSS, s)
            else:
                for c, d in zip(ST, ST[1:]): strip("walk", a, b, c - CROSS, d + CROSS, .15, X); kerb(X + s * ROAD, c - CROSS, d + CROSS, s)
    for c in ST:
        for xa, xb in zip(AV, AV[1:]):
            if c != ST[0] and 0. in (xa, xb): continue
            B.street(g, xa + ROAD, xb - ROAD, c, xa, xb, (-1,) if c == ST[0] else (-1, 1))
    for X in AV:  # closed sides of the junctions on the edge of the city
        for c, t in ((ST[0], 1), (ST[-1], -1)):
            if c == ST[-1] and X == 0: continue
    c = ST[0] + CROSS; q = np.linspace(AV[0] - ROAD, AV[-1] + ROAD, 17)
    for a, b in zip(q, q[1:]): g.quad("walk", [(a, .15, c + 4.7), (b, .15, c + 4.7), (b, .15, c), (a, .15, c)], uv=((a, c + 5), (b, c + 5), (b, c), (a, c))); P = [(a, 0, c), (b, 0, c), (b, .15, c), (a, .15, c)]; g.quad("curb", P[::-1], col=lin("#8b8780"), ao=(.6, .6, 1, 1))
    c = ST[-1] - CROSS
    for X in AV:
        if X: a, b = X - ROAD, X + ROAD; g.quad("walk", [(a, .15, c), (b, .15, c), (b, .15, c - 4.6), (a, .15, c - 4.6)], uv=((a, c), (b, c), (b, c - 5), (a, c - 5))); P = [(a, 0, c), (b, 0, c), (b, .15, c), (a, .15, c)]; g.quad("curb", P, col=lin("#8b8780"), ao=(.6, .6, 1, 1))


def collision():
    """Simple shapes to walk and drive on. Kerbs are ramps so nobody trips on them."""
    m = Mesh(); zc = lambda a, b: np.linspace(a, b, max(1, int(abs(b - a) / 6)) + 1)
    def floor(P): m.quad("c", P)
    for a, b in zip(*(lambda q: (q, q[1:]))(zc(ST[0] + CROSS, -900))):
        if a > -701: floor([(-312, 0, a), (312, 0, a), (312, 0, b), (-312, 0, b)])
        else: floor([(-ROAD, 0, a), (ROAD, 0, a), (ROAD, 0, b), (-ROAD, 0, b)])
    def island(x0, x1, zs, zn):  # raised ground with a ramp all around
        i, o = .1, -.35
        for a, b in zip(*(lambda q: (q, q[1:]))(zc(zs - i, zn + i))):
            floor([(x0 + i, .15, a), (x1 - i, .15, a), (x1 - i, .15, b), (x0 + i, .15, b)]); floor([(x0 + o, 0, a), (x0 + i, .15, a), (x0 + i, .15, b), (x0 + o, 0, b)]); floor([(x1 - i, .15, a), (x1 - o, 0, a), (x1 - o, 0, b), (x1 - i, .15, b)])
        floor([(x0 + o, 0, zs - o), (x1 - o, 0, zs - o), (x1 - i, .15, zs - i), (x0 + i, .15, zs - i)]); floor([(x0 + i, .15, zn + i), (x1 - i, .15, zn + i), (x1 - o, 0, zn + o), (x0 + o, 0, zn + o)])
    def wall_(P, Q, h=14.):
        n = max(1, int(abs(P[1] - Q[1]) / 6)); q = [np.array(P, float) + (np.array(Q, float) - P) * k / n for k in range(n + 1)]
        for A, C in zip(q, q[1:]): W = [(A[0], -4, A[1]), (C[0], -4, C[1]), (C[0], h, C[1]), (A[0], h, A[1])]; m.quad("c", W); m.quad("c", W[::-1])
    for xa, xb in zip(AV, AV[1:]):
        for c, d in zip(ST, ST[1:]): island(xa + ROAD, xb - ROAD, c - CROSS, d + CROSS)
    for w in WALLS:
        if w[0] == "disc":
            _, x, z, r = w; a = np.linspace(0, 2 * np.pi, 15)
            for s, t in zip(a, a[1:]): wall_((x + np.cos(s) * r, z + np.sin(s) * r), (x + np.cos(t) * r, z + np.sin(t) * r), 9)
        else: x0, x1, zn, zs = w; wall_((x0, zs), (x1, zs)); wall_((x1, zs), (x1, zn)); wall_((x1, zn), (x0, zn)); wall_((x0, zn), (x0, zs))
    for z0, z1 in zip(ST, ST[1:]): wall_((FRONT, z0 - CFRONT), (FRONT, z1 + CFRONT)); wall_((-FRONT, z0 - CFRONT), (-FRONT, z1 + CFRONT))
    # edges: the docks in the south, the promenade and beach in the west, the last row in the east, the river in the north
    flat = lambda x0, x1, zs, zn, y=.15: floor([(x0, y, zs), (x1, y, zs), (x1, y, zn), (x0, y, zn)])
    s0 = ST[0] + CROSS; flat(-352, 330, QUAY + 1, s0 + .1); floor([(-307, .15, s0 + .1), (312, .15, s0 + .1), (312, 0, s0 - .35), (-307, 0, s0 - .35)]); w = AV[0] - ROAD; e = AV[-1] + ROAD
    flat(-318, w - .1, s0 + 1, -712); floor([(w - .1, .15, s0), (w + .35, 0, s0), (w + .35, 0, -700), (w - .1, .15, -700)]); flat(e + .1, EAST, s0 + 1, -712); floor([(e - .35, 0, s0), (e + .1, .15, s0), (e + .1, .15, -700), (e - .35, 0, -700)])
    n0 = ST[-1] - CROSS
    for a, b in ((-318, -ROAD), (ROAD, EAST)): flat(a, b, n0 - .1, -713); floor([(a, 0, n0 + .35), (b, 0, n0 + .35), (b, .15, n0 - .1), (a, .15, n0 - .1)])
    floor([(-352, -2.2, QUAY), (-318, .13, QUAY), (-318, .13, -712), (-352, -2.2, -712)]); c = -230.
    flat(-384, -318, c + 9, c - 9, .17); flat(-428, -384, c + 22, c - 22, .17); flat(-46, -34, 214, QUAY)
    wall_((SHORE, QUAY), (SHORE, c + 9), 5); wall_((SHORE, c - 9), (SHORE, -712), 5)
    for s in (-1, 1): wall_((-384, c + s * 9), (-322, c + s * 9), 3); wall_((-384, c + s * 9), (-384, c + s * 22), 3); wall_((-428, c + s * 22), (-384, c + s * 22), 3)
    wall_((-428, c - 22), (-428, c + 22), 3); z = QUAY - .25
    wall_((-352, z), (-46, z), 5); wall_((-34, z), (EAST, z), 5); wall_((-46, z), (-46, 214), 3); wall_((-34, z), (-34, 214), 3); wall_((-46, 214), (-34, 214), 3)
    wall_((EAST, QUAY), (EAST, -712)); wall_((-352, -712.1), (-9.4, -712.1), 5); wall_((9.4, -712.1), (EAST, -712.1), 5)
    for s in (-1, 1):  # the bridge
        q = np.linspace(-712, -890, 36)
        for u, v in zip(q, q[1:]):
            wall_((s * 9.5, u), (s * 9.5, v), 2); a, b = s * (ROAD - .35), s * (ROAD + .1); x = s * 9.6
            P = [(a, 0, u), (b, .15, u), (b, .15, v), (a, 0, v)]; floor(P if s > 0 else P[::-1]); P = [(b, .15, u), (x, .15, u), (x, .15, v), (b, .15, v)]; floor(P if s > 0 else P[::-1])
    wall_((-14, -885), (14, -885)); B.save("collision", dict(collision=m))
    # lamps and trees stop cars only
    t = Mesh()
    for x, z, r in POSTS:
        r = max(r, .2); P = [(x - r, z - r), (x + r, z - r), (x + r, z + r), (x - r, z + r)]
        for A, C in zip(P, P[1:] + P[:1]): W = [(A[0], -.2, A[1]), (C[0], -.2, C[1]), (C[0], 2.5, C[1]), (A[0], 2.5, A[1])]; t.quad("c", W); t.quad("c", W[::-1])
    B.save("posts", dict(posts=t))


def main():
    from picture import draw
    total = 0; lights = []; J = B.JUNCTIONS
    edges = [(ST[0] - CFRONT, 10.)] + [(a - CFRONT, b + CFRONT) for a, b in zip(J, J[1:])]
    for i, (z0, z1) in enumerate(edges):
        ms = dict(ground=Mesh()); B.ground_block(ms["ground"], z0 + 2 * CFRONT - 4 if i == 0 else z0, z1 - 2 * CFRONT)
        for s in (-1, 1): k = "L" if s < 0 else "R"; ms["shell" + k], ms["detail" + k] = Mesh(), Mesh(); B.block(i, z0, z1, s, ms["shell" + k], ms["detail" + k], lights)
        t = B.save(f"block{i}", ms); total += t; print("block", i, t)
    sh, dt, g = Mesh(), Mesh(), Mesh(); BR = B.BRIDGE; n = np.linspace(-700, BR[0], 4)
    for a, b in zip(n, n[1:]):
        for s in (-1, 1):
            x0, x1 = sorted((0, s * ROAD)); g.quad("road", [(x0, 0, a), (x1, 0, a), (x1, 0, b), (x0, 0, b)], uv=((x0, a), (x1, a), (x1, b), (x0, b))); x0, x1 = sorted((s * ROAD, s * 30)); g.quad("walk", [(x0, .15, a), (x1, .15, a), (x1, .15, b), (x0, .15, b)], uv=((x0, a), (x1, a), (x1, b), (x0, b)))
    sh.box("stone", (-60, -12, BR[0] - 1), (60, .14, -700), lin("#7c7f80"), "y"); B.bridge(sh, dt, g, lights)
    sh.box("stone", (-60, -12, -900), (60, -.02, BR[1]), lin("#7c7f80")); g.quad("road", [(-ROAD, 0, BR[1]), (ROAD, 0, BR[1]), (ROAD, 0, -900), (-ROAD, 0, -900)], uv=((-ROAD, BR[1]), (ROAD, BR[1]), (ROAD, -900), (-ROAD, -900)), col=(.5, 0, 0))
    t = B.save("bridge", dict(ground=g, shellL=sh, detailL=dt)); print("bridge", t); total += t
    for x, y, z in lights: POSTS.append((x + np.sign(x) * 2.0, z, .13))
    B.R = np.random.default_rng(99); ground = Mesh(); roads(ground); new = {}
    for c in range(4):
        for r in range(7):
            p = Part(); p.g = ground; x0, x1, zs, zn = AV[c] + FRONT, AV[c+1] - FRONT, ST[r] - CFRONT, ST[r+1] + CFRONT; w = where_is(c)
            ground.quad("slab" if (c, r) not in (PARK, TOWER, PLANET) else "walk", [(x0, .145, zs), (x1, .145, zs), (x1, .145, zn), (x0, .145, zn)], uv=((x0, zs), (x1, zs), (x1, zn), (x0, zn)), col=lin("#6a6c70") * 2.)
            {PARK: park, TOWER: tower, PLANET: planetarium}.get((c, r), perimeter)(p, c, r)
            if AV[c]: kerb_side(p, AV[c], ST[r] - CFRONT + 2, ST[r+1] + CFRONT - 2, 1, w)
            if AV[c+1]: kerb_side(p, AV[c+1], ST[r] - CFRONT + 2, ST[r+1] + CFRONT - 2, -1, w)
            street_side(p, x0 + (20 if AV[c] == 0 else 2), x1 - (20 if AV[c+1] == 0 else 2), ST[r], -1, w); street_side(p, x0 + (20 if AV[c] == 0 else 2), x1 - (20 if AV[c+1] == 0 else 2), ST[r+1], 1, w)
            if c == 3:
                for z in np.arange(zs - 9, zn + 4, -24.):
                    if abs(z - HALO) > 7: lanterns(p, AV[3] - 11.8, AV[3] + 11.8, z)
            new[f"c{c}{r}"] = p
    for r in range(7):
        p = Part(); p.g = ground; east(p, r); kerb_side(p, AV[4], ST[r] - 8, ST[r+1] + 8, 1, "neon"); new[f"c4{r}"] = p
    for n, f in (("beach", beach), ("docks", docks), ("river", riverside), ("halo", viaduct)): p = Part(); p.g = ground; f(p); new[n] = p
    hall = new["halo"]; st = style("west"); building(hall, -262, -180, HALO - 9, HALO + 9, 17, st, "zZ", "west", 0.); hall.sh.quad("glow", [(-179.9, 8.9, HALO + 3.2), (-179.9, 8.9, HALO - 3.2), (-179.9, 14, HALO - 3.2), (-179.9, 14, HALO + 3.2)], col=(0, 0, 0))
    files = []
    for n, p in new.items():
        t = B.save(n, dict(shell=p.sh, detail=p.dt)); total += t; files.append(n); print(n, t, "shell", sum(len(v) for v in p.sh.q.values()) * 2)
    t = B.save("streets", dict(ground=ground)); total += t; print("streets", t); sk = Mesh(); far_land(sk); total += B.save("skyline", dict(shell=sk)); B.save("wheel", dict(shell=wheel()))
    L = [[round(float(x + bend(z) * hold(x)), 2), round(float(y + (rise(z) if abs(x) < 14 else 0)), 2), float(z)] for x, y, z in lights + LAMPS]
    json.dump(dict(lamps=L, junctions=J, avenues=AV, streets=ST, blocks=files, parked=PARKED,
                   hide=[[round(float(v), 1) for v in b[:5]] for b in B.BUILT if b[6] not in ("box", "crane", "kiosk", "planet") and b[4] > 9]), open(OUT + "layout.json", "w"))
    B.lightmap(); collision(); draw(B.BUILT, FLAT); print("total", total, "lamps", len(L), "posts", len(POSTS), "parked", len(PARKED))


if __name__ == "__main__": main()
