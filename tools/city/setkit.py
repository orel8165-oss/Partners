"""Parts for building the indoor places of the story: rooms with doors and windows, furniture, light and baked corner shadows.
A Set collects shapes, solid boxes, lights and named places, and writes game/assets/sets/<name>.glb and .json."""
import json, os
import numpy as np
import build as B
from build import Mesh, lin, Glb
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh
B.bend = lambda z: np.zeros_like(np.asarray(z, float)); B.rise = B.bend
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/sets/")
BRASS, STEEL, DARK, BLACK, PAPER, WOOD, WOOD2, CREAM = (lin(c) for c in ("#b08a4a", "#8a929a", "#3a4148", "#17191c", "#e9e0cc", "#7c5536", "#4f3524", "#e6dcc4"))
ORACLE = lin("#35ff9a")
FINE = 0.8


def hue(*c): return lin(c[0]) * (c[1] if len(c) > 1 else 1)



def soft(m, c):
    """Wood keeps less colour than its swatch, or warm lamps turn it red."""
    c = np.asarray(c, float); return c * .62 + c.mean() * .5 if m == "wood" else c * .45 + .42 if m == "brick" else c * 2.2 if m in ("slab", "sand") else c


class Set:
    def __init__(s, name, seed=1, **env):
        s.name, s.R = name, np.random.default_rng(seed)
        s.m = Mesh(); s.far = Mesh(); s.solid, s.marks, s.lights = [], {}, []
        s.env = dict(amb="#8d93a8", amb_e=.55, exp=1.5, bg="#05070b", fog=0, sky=-1, wet=0); s.env.update(env); s.x = s.z = s.y = 0.; s.a = 0.

    # placing
    def at(s, x, z, turn=0, y=0.): s.x, s.z, s.a, s.y = x, z, np.radians(turn), y; return s

    def f(s, P):
        P = np.asarray(P, float); c, n = np.cos(s.a), np.sin(s.a)
        return np.stack([s.x + P[:, 0] * c + P[:, 2] * n, s.y + P[:, 1], s.z - P[:, 0] * n + P[:, 2] * c], 1)

    def box(s, m, a, b, col, skip="", solid=False, mesh=None):
        (mesh or s.m).box(m, a, b, soft(m, col), skip, f=s.f)
        if solid: s.wall(a, b)
        return s

    def wall(s, a, b):
        q = s.f([(x, y, z) for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])]); s.solid.append([q.min(0).round(3).tolist(), q.max(0).round(3).tolist()])

    def cyl(s, m, p, r0, r1, h, col, n=12, axis="y", cap=True): s.m.cyl(m, np.array(p, float), r0, r1, h, n, soft(m, col), f=s.f, axis=axis, cap=cap); return s

    def quad(s, m, P, col, mesh=None): col = soft(m, col); (mesh or s.m).quad(m, s.f(P), col=col); return s

    def mark(s, n, x, z, turn=180, y=0.): s.marks[n] = [x, y, z, round(float(np.radians(turn)), 3)]; return s

    def light(s, x, y, z, col="#ffd9a8", e=1.6, r=8., shadow=0): s.lights.append([x, y, z, *[round(float(v) ** (1 / 2.2), 3) for v in lin(col)], e, r, shadow]); return s

    # the shell
    def room(s, x0, z0, x1, z1, h=3.1, floor=("wood", "#8a6a4a"), wall=("plaster", "#c9bda6"), ceil="#d8d2c4", open=(), win=(), skirt="#4a3a2c", dado=None, view="city"):
        """open: (side, middle, width, height) gaps; win: (side, middle, width, low, high). Sides n e s w. n is -z."""
        s.at(0, 0); fm, fc = floor[0], lin(floor[1]); wm, wc = wall[0], lin(wall[1])
        s.quad(fm, [(x0, 0, z1), (x1, 0, z1), (x1, 0, z0), (x0, 0, z0)], fc); s.solid.append([[x0, -1, z0], [x1, 0, z1]])
        if ceil: s.quad("plaster", [(x0, h, z0), (x1, h, z0), (x1, h, z1), (x0, h, z1)], lin(ceil)); s.solid.append([[x0, h, z0], [x1, h + .3, z1]])
        for side in "nesw":
            lo, hi = (x0, x1) if side in "ns" else (z0, z1); gaps = sorted([(c - w / 2, c + w / 2, 0, t) for d, c, w, t in open if d == side] + [(c - w / 2, c + w / 2, a, b) for d, c, w, a, b in win if d == side]); u = lo
            def piece(a, b, y0, y1, solid=True):
                if b - a < .01 or y1 - y0 < .01: return
                T = .16; s.at(0, 0)
                A, Z = {"n": ((a, y0, z0 - T), (b, y1, z0)), "s": ((a, y0, z1), (b, y1, z1 + T)), "w": ((x0 - T, y0, a), (x0, y1, b)), "e": ((x1, y0, a), (x1 + T, y1, b))}[side]
                out = {"n": "Z", "s": "z", "w": "X", "e": "x"}[side]; s.box(wm, A, Z, wc, skip=out, solid=solid)
                if y0 == 0 and skirt:
                    k = .025; I = {"n": ((a, 0, z0), (b, .12, z0 + k)), "s": ((a, 0, z1 - k), (b, .12, z1)), "w": ((x0, 0, a), (x0 + k, .12, b)), "e": ((x1 - k, 0, a), (x1, .12, b))}[side]; s.box("metal", *I, lin(skirt), skip="Y")
                    if dado and y1 > 1.05:
                        dm, dc = dado; I = {"n": ((a, .12, z0), (b, 1.05, z0 + .015)), "s": ((a, .12, z1 - .015), (b, 1.05, z1)), "w": ((x0, .12, a), (x0 + .015, 1.05, b)), "e": ((x1 - .015, .12, a), (x1, 1.05, b))}[side]; s.box(dm, *I, lin(dc), skip="Y")
            for a, b, y0, y1 in gaps:
                piece(u, a, 0, h); piece(a, b, 0, y0); piece(a, b, y1, h); u = b
                if y0 > 0: s._window(side, a, b, y0, y1, {"n": z0, "s": z1, "w": x0, "e": x1}[side], view)
            piece(u, hi, 0, h)
        return s

    def _window(s, side, a, b, y0, y1, c, view):
        """A frame, and behind it lit buildings or a sky, close enough to slide past as the camera moves."""
        turn = {"n": 0, "s": 180, "w": 90, "e": -90}[side]; mid = (a + b) / 2; w = (b - a) / 2
        s.at(*((mid, c) if side in "ns" else (c, mid)), turn); k = lin("#3b3a38")
        for p, q in (((-w, y0, -.12), (-w + .06, y1, .03)), ((w - .06, y0, -.12), (w, y1, .03)), ((-w, y0, -.12), (w, y0 + .06, .08)), ((-w, y1 - .06, -.12), (w, y1, .03)), ((-.02, y0, -.1), (.02, y1, -.04))): s.box("metal", p, q, k)
        s.wall((-w, y0, -.1), (w, y1, 0)); W = w + 2.6; z = -3.2
        top, hor = (lin("#16233f"), lin("#3a3454")) if view == "city" else ((lin("#5d83b8"), lin("#ffcf9c")) if view == "day" else (lin("#0a0f1a"), lin("#141d2c")))
        for i in range(4): s.quad("glow", [(-W, y0 - 2 + i * 1.6, z), (W, y0 - 2 + i * 1.6, z), (W, y0 - .4 + i * 1.6, z), (-W, y0 - .4 + i * 1.6, z)], (hor * (1 - i / 3) + top * i / 3) * (.3 if view != "day" else .8), s.far)
        if view in ("city", "day"):
            x = -W
            while x < W:
                v = s.R.uniform(.5, 1.1); t = s.R.uniform(y0 + .2, y1 + .4); d = z + s.R.uniform(.05, .5); day = view == "day"
                s.quad("glow", [(x, y0 - 2, d), (x + v, y0 - 2, d), (x + v, t, d), (x, t, d)], lin("#7d7f94") * .5 if day else lin("#0d1322") * .6, s.far)
                for yy in np.arange(y0 - .3, t - .12, .16):
                    for xx in np.arange(x + .06, x + v - .1, .14):
                        if s.R.random() < (.1 if day else .34): s.quad("glow", [(xx, yy, d + .02), (xx + .07, yy, d + .02), (xx + .07, yy + .08, d + .02), (xx, yy + .08, d + .02)], [lin("#ffc27a"), lin("#ffe0b0"), lin("#a8c8ff")][int(s.R.integers(3))] * .4, s.far)
                x += v + s.R.uniform(0, .25)

    def door(s, x, z, turn=0, col="#6b4a33", w=.95, h=2.15, handle="#b08a4a", glass=False):
        """A closed door standing against a wall, its face towards local +z."""
        s.at(x, z, turn); c = lin(col); s.box("metal", (-w / 2 - .08, 0, 0), (w / 2 + .08, h + .08, .05), c * .6); s.box("wood" if not glass else "metal", (-w / 2, 0, .01), (w / 2, h, .075), c, solid=True)
        for y0, y1 in ((.2, .95), (1.15, h - .2)): s.box("metal" if glass else "wood", (-w / 2 + .14, y0, .075), (w / 2 - .14, y1, .088), c * (.8 if not glass else .5), skip="Z")
        s.box("metal", (w / 2 - .16, 1.0, .08), (w / 2 - .05, 1.04, .14), lin(handle)); return s

    def strip(s, x, z, y, long=1.4, col="#fff2dc", turn=0, k=.9): s.at(x, z, turn); s.box("metal", (-long / 2 - .04, y, -.1), (long / 2 + .04, y + .07, .1), STEEL * .5, skip="Y"); s.quad("glow", [(-long / 2, y, -.07), (long / 2, y, -.07), (long / 2, y, .07), (-long / 2, y, .07)], lin(col) * k); return s

    def pendant(s, x, z, y, top, col="#ffcf8a", shade="#3a4a44"): s.at(x, z); s.box("metal", (-.008, y + .2, -.008), (.008, top, .008), BLACK); s.cyl("metal", (0, y, 0), .24, .07, .2, lin(shade), 14); s.cyl("glow", (0, y + .02, 0), .07, .05, .06, lin(col), 8); return s

    # furniture: every piece faces local +z
    def table(s, x, z, w=1.4, d=.8, h=.75, turn=0, col="#7c5536", leg=None, solid=True):
        s.at(x, z, turn); c = lin(col); s.box("wood", (-w / 2, h - .05, -d / 2), (w / 2, h, d / 2), c)
        for a in (-1, 1):
            for b in (-1, 1): s.box("metal", (a * (w / 2 - .07) - .03, 0, b * (d / 2 - .07) - .03), (a * (w / 2 - .07) + .03, h - .05, b * (d / 2 - .07) + .03), lin(leg) if leg else c * .7, skip="yY")
        if solid: s.wall((-w / 2, 0, -d / 2), (w / 2, h, d / 2))
        return s

    def chair(s, x, z, turn=0, col="#6a4630", seat=None, solid=True):
        s.at(x, z, turn); c = lin(col); s.box("cloth" if seat else "wood", (-.21, .42, -.2), (.21, .47, .22), lin(seat) if seat else c)
        for a in (-.18, .18):
            s.box("metal", (a - .02, 0, .17), (a + .02, .42, .21), c * .7, skip="y"); s.box("metal", (a - .02, 0, -.2), (a + .02, .92, -.16), c * .7)
        for y in (.6, .78): s.box("wood", (-.17, y, -.19), (.17, y + .09, -.165), c)
        if solid: s.wall((-.2, 0, -.2), (.2, .5, .2))
        return s

    def office_chair(s, x, z, turn=0, col="#2b3440"):
        s.at(x, z, turn); c = lin(col); s.cyl("metal", (0, .05, 0), .04, .04, .4, STEEL * .5, 8, cap=False); s.box("metal", (-.28, .03, -.03), (.28, .07, .03), DARK); s.box("metal", (-.03, .03, -.28), (.03, .07, .28), DARK)
        s.box("cloth", (-.25, .44, -.23), (.25, .53, .25), c); s.box("cloth", (-.22, .6, -.27), (.22, 1.12, -.2), c); s.wall((-.25, 0, -.25), (.25, .5, .25)); return s

    def stool(s, x, z, col="#a8402f", h=.72): s.at(x, z); s.cyl("metal", (0, 0, 0), .2, .17, .03, STEEL, 12); s.cyl("metal", (0, .03, 0), .03, .03, h - .1, STEEL, 8, cap=False); s.cyl("cloth", (0, h - .08, 0), .19, .18, .08, lin(col), 14); s.wall((-.15, 0, -.15), (.15, h, .15)); return s

    def sofa(s, x, z, turn=0, w=1.9, col="#7a4b3a"):
        s.at(x, z, turn); c = lin(col); s.box("cloth", (-w / 2, .08, -.42), (w / 2, .3, .42), c * .8); s.box("cloth", (-w / 2, .3, -.42), (w / 2, .86, -.2), c)
        for a in (-1, 1): s.box("cloth", (a * (w / 2 - .09) - .09, .08, -.42), (a * (w / 2 - .09) + .09, .6, .42), c * .92)
        n = max(1, round(w / .8))
        for i in range(n): q = -w / 2 + .19 + i * (w - .38) / n; s.box("cloth", (q + .01, .3, -.2), (q + (w - .38) / n - .01, .46, .4), c * 1.1)
        s.wall((-w / 2, 0, -.42), (w / 2, .8, .42)); return s

    def booth(s, x, z, turn=0, w=1.3, col="#9c3b2c"): s.at(x, z, turn); c = lin(col); s.box("wood", (-w / 2, 0, -.28), (w / 2, .38, .25), WOOD2); s.box("cloth", (-w / 2, .38, -.28), (w / 2, .5, .27), c); s.box("cloth", (-w / 2, .5, -.3), (w / 2, 1.15, -.18), c); s.box("metal", (-w / 2, 1.15, -.31), (w / 2, 1.19, -.17), STEEL); s.wall((-w / 2, 0, -.3), (w / 2, 1.1, .25)); return s

    def bed(s, x, z, turn=0, w=1., col="#3e6072", sheet="#d9d2c2"):
        s.at(x, z, turn); s.box("metal", (-w / 2, .0, -1), (w / 2, .28, 1), WOOD2); s.box("cloth", (-w / 2 + .02, .28, -.98), (w / 2 - .02, .5, .98), lin(sheet)); s.box("cloth", (-w / 2 - .01, .3, -.35), (w / 2 + .01, .55, 1.0), lin(col)); s.box("cloth", (-w / 2 + .12, .5, -.92), (w / 2 - .12, .62, -.55), lin(sheet) * 1.1); s.box("wood", (-w / 2, 0, -1.06), (w / 2, .95, -1), WOOD); s.wall((-w / 2, 0, -1), (w / 2, .5, 1)); return s

    def shelf(s, x, z, turn=0, w=1.2, h=2.1, d=.34, col="#6a4a30", fill="books", n=5, k=.9):
        s.at(x, z, turn); c = lin(col); pal = [lin(q) for q in ("#8c3b2e", "#2f5a6e", "#c79a4b", "#5b6b4c", "#d9cdb4", "#4a3c5a", "#7b5a3a")]
        for a in (-1, 1): s.box("metal" if fill == "boxes" else "wood", (a * w / 2 - .02, 0, -d / 2), (a * w / 2 + .02, h, d / 2), c)
        s.quad("wood", [(-w / 2, 0, -d / 2 + .01), (w / 2, 0, -d / 2 + .01), (w / 2, h, -d / 2 + .01), (-w / 2, h, -d / 2 + .01)], c * .5); s.quad("wood", [(w / 2, 0, -d / 2), (-w / 2, 0, -d / 2), (-w / 2, h, -d / 2), (w / 2, h, -d / 2)], c * .6)
        for i in range(n + 1):
            y = i * (h - .03) / n; s.box("wood", (-w / 2, y, -d / 2), (w / 2, y + .03, d / 2), c)
            if i == n or not fill: continue
            g = (h - .03) / n - .03; q = -w / 2 + .04
            while q < w / 2 - .08:
                if fill == "books": t = s.R.uniform(.05, .16); e = s.R.uniform(.6, .9) * g
                else: t = min(s.R.uniform(.3, .36), w / 2 - .03 - q); e = .78 * g
                if s.R.random() < k and t > .03: s.box("cloth", (q, y + .03, -d / 2 + .02), (q + t - .008, y + .03 + e, d / 2 - s.R.uniform(.03, .1)), pal[int(s.R.integers(7))] if fill == "books" else lin("#a98d62") * s.R.uniform(.7, 1.05), skip="ZY")
                if fill == "boxes" and s.R.random() < k: s.quad("cloth", [(q + .07, y + .1, d / 2 - .02), (q + .2, y + .1, d / 2 - .02), (q + .2, y + .17, d / 2 - .02), (q + .07, y + .17, d / 2 - .02)], PAPER)
                q += t + (.01 if s.R.random() < .9 else .12)
        s.wall((-w / 2, 0, -d / 2), (w / 2, h, d / 2)); return s

    def counter(s, x, z, w=2., turn=0, d=.62, h=.92, col="#5f7368", top="#d8cfbd"): s.at(x, z, turn); c = lin(col); s.box("wood", (-w / 2, .08, -d / 2), (w / 2, h - .04, d / 2), c, skip="yY"); s.box("plaster", (-w / 2 - .02, h - .04, -d / 2), (w / 2 + .02, h, d / 2 + .03), lin(top)); s.box("metal", (-w / 2, 0, -d / 2), (w / 2, .08, d / 2 - .05), BLACK, skip="y"); n = max(1, round(w / .6)); [s.box("wood", (-w / 2 + i * w / n + .02, .14, d / 2), (-w / 2 + (i + 1) * w / n - .02, h - .1, d / 2 + .018), c * 1.15, skip="Z") or s.box("metal", (-w / 2 + (i + .5) * w / n - .06, h - .18, d / 2 + .018), (-w / 2 + (i + .5) * w / n + .06, h - .16, d / 2 + .04), BRASS) for i in range(n)]; s.wall((-w / 2, 0, -d / 2), (w / 2, h, d / 2)); return s

    def stove(s, x, z, turn=0): s.at(x, z, turn); s.box("metal", (-.3, 0, -.3), (.3, .9, .32), CREAM * .9, solid=True); s.box("metal", (-.24, .15, .32), (.24, .62, .34), BLACK); s.box("metal", (-.24, .68, .33), (.24, .71, .38), STEEL); [s.cyl("metal", (a, .9, b), .09, .09, .015, BLACK, 10) for a in (-.14, .14) for b in (-.13, .13)]; [s.cyl("metal", (a, .79, .32), .025, .025, .03, STEEL, 6, axis="z") for a in (-.2, -.07, .07, .2)]; s.cyl("metal", (-.14, .915, .13), .11, .12, .14, lin("#a8482f"), 14); return s

    def fridge(s, x, z, turn=0, col="#b9c4bd"): s.at(x, z, turn); s.box("metal", (-.33, .03, -.33), (.33, 1.8, .33), lin(col), solid=True); s.box("metal", (-.325, 1.2, .33), (.325, 1.215, .335), DARK); s.box("metal", (-.29, .6, .33), (-.26, 1.1, .37), STEEL); s.box("metal", (-.29, 1.28, .33), (-.26, 1.6, .37), STEEL); [s.box("cloth", (a, b, .332), (a + .1, b + .13, .336), c) for a, b, c in ((.02, 1.35, PAPER), (.15, 1.0, lin("#ffcf6a")), (-.1, .95, PAPER))]; return s

    def monitor(s, x, z, turn=0, y=.75, w=.56, kind="graph", col="#6fb4ff"):
        """A screen on a desk with something on it."""
        s.at(x, z, turn, y); c = lin(col); s.box("metal", (-.1, 0, -.09), (.1, .015, .07), DARK); s.box("metal", (-.02, 0, -.05), (.02, .18, -.02), DARK); s.box("metal", (-w / 2, .14, -.02), (w / 2, .14 + w * .6, .01), BLACK); s.show(0, .14 + w * .3, .012, w * .94, w * .54, kind, c); s.y = 0; return s

    def show(s, x, y, z, w, h, kind="graph", c=None):
        """A lit screen of w by h around x, y in local space."""
        c = lin("#6fb4ff") if c is None else c; q = lambda a, b, e, g, k, o: s.quad("glow", [(x + a, y + b, z + o), (x + e, y + b, z + o), (x + e, y + g, z + o), (x + a, y + g, z + o)], c * k); w /= 2; h /= 2
        q(-w, -h, w, h, .05, 0); r = s.R
        if kind == "graph":
            n = 9; [q(-w * .9 + i * w * 1.8 / n, -h * .8, -w * .9 + (i + .7) * w * 1.8 / n, -h * .8 + r.uniform(.2, 1.5) * h, .28, .002) for i in range(n)]
        elif kind == "text": [q(-w * .88, h * .78 - i * h * .24, -w * .88 + r.uniform(.5, 1.7) * w, h * .68 - i * h * .24, .3, .002) for i in range(7)]
        elif kind == "map":
            for i in range(5): q(-w * .9, -h * .8 + i * h * .38, w * .9, -h * .77 + i * h * .38, .18, .002); q(-w * .85 + i * w * .42, -h * .85, -w * .82 + i * w * .42, h * .85, .18, .002)
            for i in range(7): a, b = r.uniform(-.85, .85) * w, r.uniform(-.8, .8) * h; q(a, b, a + .04 * w, b + .06 * h, .8, .003)
        elif kind == "cam":
            q(-w * .95, -h * .95, w * .95, -h * .1, .1, .002); [q(a * w, -h * .4, (a + .2) * w, r.uniform(0, .7) * h, .16, .003) for a in (-.8, -.3, .1, .6)]
        elif kind == "plain": q(-w * .97, -h * .96, w * .97, h * .96, .4, .002)
        return s

    def desk(s, x, z, turn=0, w=1.4, col="#6b5138", screens=1, kind="graph", scol="#6fb4ff", chair="#2b3440"):
        """The worker sits at local +z and looks towards -z."""
        s.table(x, z, w, .72, .74, turn, col, "#3b4046"); c = np.array([x, 0, z]); k = lambda a, b: s.at(x, z, turn).f([(a, 0, b)])[0]
        for i in range(screens): p = k((i - (screens - 1) / 2) * .62, -.14); s.monitor(p[0], p[2], turn, .74, .56, kind, scol)
        s.at(x, z, turn); s.box("metal", (-.2, .74, .1), (.2, .755, .24), DARK); s.box("cloth", (.3, .74, .05), (.5, .76, .28), PAPER); s.cyl("stone", (-.42, .74, .12), .035, .04, .09, lin("#b5543c"), 8)
        if chair: p = k(0, .62); s.office_chair(p[0], p[2], turn + 180, chair)
        return s

    def rack(s, x, z, turn=0, col="#e0e6ea", lit=.6, h=2.15, w=.8, oracle=False):
        s.at(x, z, turn); s.box("metal", (-w / 2, 0, -.42), (w / 2, h, .42), DARK * 1.2, solid=True); n = 10
        for i in range(n):
            y = .12 + i * (h - .2) / n; s.box("metal", (-w / 2 + .05, y, .42), (w / 2 - .05, y + (h - .2) / n - .03, .435), STEEL * s.R.uniform(.22, .5), skip="ZY")
            for j in range(6):
                if s.R.random() < lit: q = -w / 2 + .1 + j * .05; s.quad("glow", [(q, y + .07, .438), (q + .03, y + .07, .438), (q + .03, y + .09, .438), (q, y + .09, .438)], (ORACLE if oracle and s.R.random() < .6 else lin(col)) * .7)
        return s

    def arcade(s, x, z, turn=0, col="#7a2f5a", sc="#ff8a5a", on=True):
        s.at(x, z, turn); c = lin(col); s.box("metal", (-.36, 0, -.4), (.36, .95, .3), c, solid=True); s.box("metal", (-.36, .95, -.4), (.36, 1.9, -.05), c); s.box("metal", (-.36, 1.62, -.05), (.36, 1.9, .2), c); [s.box("metal", (a - .015, .0, -.42), (a + .015, 1.92, .22), c * .5) for a in (-.37, .37)]
        s.quad("glow", [(-.33, 1.66, .205), (.33, 1.66, .205), (.33, 1.86, .205), (-.33, 1.86, .205)], lin(sc) * (.8 if on else .05)); s.quad("metal", [(-.35, .95, .3), (.35, .95, .3), (.35, 1.03, -.05), (-.35, 1.03, -.05)], BLACK); s.cyl("metal", (-.16, 1.0, .12), .012, .012, .1, STEEL, 6); s.cyl("metal", (-.16, 1.09, .12), .03, .03, .04, lin("#d23b2e"), 8); [s.cyl("glow", (.06 + i * .09, .995, .12), .028, .028, .02, lin(k) * .5, 8) for i, k in enumerate(("#ffd24a", "#58b0ff", "#ff5a4a"))]
        if on: s.show(0, 1.33, -.045, .6, .46, "cam", lin(sc))
        else: s.quad("metal", [(-.3, 1.08, -.045), (.3, 1.08, -.045), (.3, 1.58, -.045), (-.3, 1.58, -.045)], BLACK)
        return s

    def crate(s, x, z, w=.6, h=.5, d=.5, turn=0, col="#a98d62", y=0., solid=True, m="cloth"): s.at(x, z, turn, y); s.box(m, (-w / 2, 0, -d / 2), (w / 2, h, d / 2), lin(col), solid=solid); (s.box("cloth", (-w / 2 - .002, h * .45, -.04), (w / 2 + .002, h + .003, .04), lin(col) * .7) if m == "cloth" else None); s.y = 0; return s

    def plant(s, x, z, h=1.2, pot="#b5654a", leaf="#4f6b46"):
        s.at(x, z); s.cyl("stone", (0, 0, 0), .15, .2, .32, lin(pot), 12); s.wall((-.18, 0, -.18), (.18, .4, .18))
        for i in range(13):
            a, e, t = s.R.uniform(0, 6.28), s.R.uniform(.25, .5) * h * .6, s.R.uniform(.6, 1.) * h; d = np.array([np.cos(a), 0, np.sin(a)]); p = np.array([-d[2], 0, d[0]]) * .055; m = d * e * .55 + [0, t, 0]; q = [np.array([0, .3, 0]) - p * .3, np.array([0, .3, 0]) + p * .3, m + p, m - p]; r = [m - p, m + p, d * e + p * .2 + [0, t * .85, 0], d * e - p * .2 + [0, t * .85, 0]]; c = lin(leaf) * s.R.uniform(.7, 1.3)
            for P in (q, r): s.quad("cloth", P, c); s.quad("cloth", P[::-1], c * .8)
        return s

    def rug(s, x, z, w=2., d=1.4, col="#8c4232", turn=0): s.at(x, z, turn); c = lin(col); s.box("cloth", (-w / 2, 0, -d / 2), (w / 2, .012, d / 2), c, skip="Y"); s.box("cloth", (-w / 2 + .12, .012, -d / 2 + .12), (w / 2 - .12, .016, d / 2 - .12), c * 1.5, skip="Y"); s.box("cloth", (-w / 2 + .2, .016, -d / 2 + .2), (w / 2 - .2, .02, d / 2 - .2), c * .85, skip="Y"); return s

    def pic(s, x, y, z, turn=0, w=.5, h=.38, col="#c98a4a", frame="#3a2c20"):
        """A picture on a wall, facing local +z."""
        s.at(x, z, turn, y); c = lin(col); s.box("wood", (-w / 2, -h / 2, 0), (w / 2, h / 2, .025), lin(frame)); s.quad("cloth", [(-w / 2 + .03, -h / 2 + .03, .027), (w / 2 - .03, -h / 2 + .03, .027), (w / 2 - .03, h / 2 - .03, .027), (-w / 2 + .03, h / 2 - .03, .027)], PAPER * .9); s.quad("cloth", [(-w / 2 + .06, -h / 2 + .06, .029), (w / 2 - .06, -h / 2 + .06, .029), (w / 2 - .06, h * .05, .029), (-w / 2 + .06, h * .1, .029)], c); s.quad("cloth", [(-w / 2 + .06, h * .1, .029), (w / 2 - .06, h * .05, .029), (w / 2 - .06, h / 2 - .06, .029), (-w / 2 + .06, h / 2 - .06, .029)], c * .5 + lin("#6f9ab5") * .5); s.y = 0; return s

    def papers(s, x, y, z, turn=0, w=2., h=1.4, n=18):
        """Sheets pinned to a wall, with thread between some of them."""
        s.at(x, z, turn, y); last = None
        for i in range(n):
            a, b = s.R.uniform(-w / 2, w / 2 - .2), s.R.uniform(-h / 2, h / 2 - .25); k = .004 + i * .0015; u, v = s.R.choice([.15, .2, .28]), s.R.choice([.2, .28, .18]); s.quad("cloth", [(a, b, k), (a + u, b, k), (a + u, b + v, k), (a, b + v, k)], PAPER * s.R.uniform(.7, 1.05) if i % 4 else lin("#6a7f8c"))
            if last and i % 3 == 0: p, q = np.array([*last, .035]), np.array([a + u / 2, b + v - .02, .035]); d = q - p; t = np.array([-d[1], d[0], 0]) / np.linalg.norm(d) * .004; s.quad("cloth", [p - t, p + t, q + t, q - t], lin("#c0392b")); s.quad("cloth", [q - t, q + t, p + t, p - t], lin("#c0392b"))
            last = (a + u / 2, b + v - .02)
        s.y = 0; return s

    def clock(s, x, y, z, turn=0): s.at(x, z, turn, y); s.cyl("metal", (0, 0, 0), .17, .17, .04, DARK, 20, axis="z", cap=False); P = [(np.cos(t) * .155, np.sin(t) * .155, .035) for t in np.linspace(0, 2 * np.pi, 17)]; [s.quad("cloth", [(0, 0, .035), P[i], P[i + 1], P[i + 2]], PAPER) for i in range(0, 16, 2)]; s.box("metal", (-.006, 0, .037), (.006, .11, .041), BLACK); s.box("metal", (0, -.006, .037), (.08, .006, .041), BLACK); s.y = 0; return s

    def rail(s, x0, z0, x1, z1, h=1.05, col="#8a929a"):
        s.at(0, 0); c = lin(col); L = max(abs(x1 - x0), abs(z1 - z0)); n = max(1, int(L / 1.4)); e = .02
        for y in (h * .5, h): s.box("metal", (min(x0, x1) - e, y - e, min(z0, z1) - e), (max(x0, x1) + e, y + e, max(z0, z1) + e), c)
        for i in range(n + 1): t = i / n; x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t; s.box("metal", (x - e, 0, z - e), (x + e, h, z + e), c, skip="yY")
        s.wall((min(x0, x1) - .05, 0, min(z0, z1) - .05), (max(x0, x1) + .05, h + .5, max(z0, z1) + .05)); return s

    def coat(s, x, z, turn=0, col="#5a5348", y=1.1): s.at(x, z, turn, y); c = lin(col); s.box("cloth", (-.2, 0, .03), (.2, .62, .14), c); s.box("cloth", (-.26, .1, .05), (-.19, .6, .13), c * .8); s.box("cloth", (.19, .1, .05), (.26, .6, .13), c * .8); s.box("metal", (-.02, .62, 0), (.02, .66, .1), BRASS); s.y = 0; return s

    def sign(s, x, y, z, turn=0, w=1.6, h=.4, col="#ffb765", back="#1a1c20"): s.at(x, z, turn, y); s.box("metal", (-w / 2, -h / 2, 0), (w / 2, h / 2, .05), lin(back)); s.box("glow", (-w / 2 + .04, -h / 2 + .04, .05), (w / 2 - .04, -h / 2 + .06, .06), lin(col) * .8); s.box("glow", (-w / 2 + .04, h / 2 - .06, .05), (w / 2 - .04, h / 2 - .04, .06), lin(col) * .8); s.y = 0; return s

    # writing
    def write(s):
        os.makedirs(OUT, exist_ok=True); g = Glb(); mats = {}; nodes = []; tris = 0; soft = {"glow"}
        Q = [(m, q) for m, L in s.m.q.items() for q in L]; T = np.concatenate([np.stack([q[0][[0, 1, 2]], q[0][[0, 2, 3]]]) for m, q in Q]).astype("f4"); sc = rs.EmbreeScene(); TriangleMesh(sc, T)
        k = np.arange(28) + .5; phi = k * 2.39996; u = k / 28; D = np.stack([np.cos(phi) * np.sqrt(u), np.sin(phi) * np.sqrt(u), np.sqrt(1 - u)], 1)  # even rays, more of them upright
        for name, me in (("shell", s.m), ("far", s.far)):
            ps = []
            for m, L in me.q.items():
                V, N, U, C, F, O = [], [], [], [], [], []; b = 0
                for P, n, uv, c, _ in L:
                    a = max(np.linalg.norm(P[1] - P[0]), np.linalg.norm(P[2] - P[3])); h = max(np.linalg.norm(P[3] - P[0]), np.linalg.norm(P[2] - P[1])); i, j = (1, 1) if m in soft or name == "far" else (max(1, int(np.ceil(a / FINE))), max(1, int(np.ceil(h / FINE))))
                    x, y = np.meshgrid(np.linspace(0, 1, i + 1), np.linspace(0, 1, j + 1)); x, y = x.ravel()[:, None], y.ravel()[:, None]; w = lambda A: (A[0] * (1 - x) + A[1] * x) * (1 - y) + (A[3] * (1 - x) + A[2] * x) * y
                    V.append(w(P)); O.append(V[-1] + (P.mean(0) - V[-1]) * np.minimum(.16 / np.maximum(np.linalg.norm(P.mean(0) - V[-1], axis=1, keepdims=True), 1e-4), .8)); N.append(np.tile(n, (len(x), 1))); U.append(w(uv)); C.append(w(c)); r = (np.arange(j)[:, None] * (i + 1) + np.arange(i)).ravel() + b; F += [np.stack([r, r + 1, r + i + 2], 1), np.stack([r, r + i + 2, r + i + 1], 1)]; b += len(x)
                V, N, U, C, F, O = (np.concatenate(q) for q in (V, N, U, C, F, O))
                if m not in soft and name != "far":
                    t = np.where(np.abs(N[:, 1:2]) > .9, [[1., 0, 0]], [[0, 1., 0]]); t = np.cross(t, N); t /= np.linalg.norm(t, axis=1, keepdims=True); e = np.cross(N, t); d = (D[None, :, :1] * t[:, None] + D[None, :, 1:2] * e[:, None] + D[None, :, 2:] * N[:, None]).reshape(-1, 3).astype("f4"); o = np.repeat(O + N * .02, 28, 0).astype("f4")
                    hit = sc.run(o, d, dists=np.full(len(o), 2.2, "f4"), query="DISTANCE"); ao = np.clip(hit / 2.2, 0, 1).reshape(-1, 28).mean(1); ao = np.clip(.3 + .85 * ao, .42, 1); C[:, :3] *= (.5 + .5 * ao)[:, None]; C[:, 3] = ao
                R = np.concatenate([V, N, U, C], 1).round(4); R, inv = np.unique(R, axis=0, return_inverse=True); F = inv.ravel()[F]; V, N, U, C = R[:, :3], R[:, 3:6], R[:, 6:8], R[:, 8:]
                if m not in mats: mats[m] = g.material(m)
                p = g.prim(V, N, U, F, mats[m]); p["attributes"]["COLOR_0"] = g.acc(C.astype("<f4"), "VEC4", 34962); ps.append(p); tris += len(F)
            if ps: g.j["meshes"].append(dict(name=name, primitives=ps)); nodes.append(g.node(name=name, mesh=len(g.j["meshes"]) - 1))
        g.j["scenes"][0]["nodes"] = nodes; g.save(OUT + s.name + ".glb"); json.dump(dict(solid=s.solid, lights=s.lights, marks=s.marks, env=s.env), open(OUT + s.name + ".json", "w"))
        print(f"{s.name:12} {tris:6} triangles {len(s.m.q)} materials {os.path.getsize(OUT + s.name + '.glb') // 1024} KB")
