"""Builds the signal vault under Central Exchange. Run: python3 vault.py. Writes vault.glb and vault.json (solid boxes and places)."""
import json
import numpy as np
import build as B
from build import Mesh, lin, OUT
B.bend = lambda z: np.zeros_like(np.asarray(z, float)); B.rise = B.bend
R = np.random.default_rng(77)
S, D, W, L = Mesh(), Mesh(), Mesh(), Mesh()   # shell, detail, wires, lamps
SOLID = []
CON, CON2, STEEL, DARK, BLUE = lin("#8d8a84"), lin("#6f6d69"), lin("#6d747a"), lin("#25292d"), lin("#2f7fd6")


def ao(P):
    P = np.asarray(P, float); return np.clip(.45 + .55 * np.minimum(P[:, 1], 3.2 - np.minimum(P[:, 1], 3.)) / .9, .4, 1)


def solid(m, a, b, col, mesh=S, **k):
    a, b = np.minimum(a, b), np.maximum(a, b)
    mesh.box(m, tuple(a), tuple(b), col, ao=ao, **k); SOLID.append([a.tolist(), b.tolist()])


def tiles(a, b, y, up, col, n=2.):
    """Floor or ceiling cut into squares so lights shade it smoothly."""
    for x in np.arange(a[0], b[0], n):
        for z in np.arange(a[1], b[1], n):
            X, Z = min(x + n, b[0]), min(z + n, b[1]); k = .9 + .16 * R.random()
            P = [(x, y, Z), (X, y, Z), (X, y, z), (x, y, z)]
            edge = lambda x, z: .5 if min(abs(x - a[0]), abs(x - b[0])) < .01 or min(abs(z - a[1]), abs(z - b[1])) < .01 else 1.
            e = [edge(p[0], p[2]) for p in P]
            S.quad("stone", P if up else P[::-1], col=np.array(col) * k, ao=e if up else e[::-1])


def pipe(a, b, r, col, m="metal"):
    a, b = np.array(a, float), np.array(b, float); d = b - a; ax = "xyz"[int(np.argmax(abs(d)))]
    lo = np.minimum(a, b); D.cyl(m, lo, r, r, float(abs(d).max()), 10, col, axis=ax)
    i = "xyz".index(ax)
    for t in np.arange(1., abs(d[i]), 2.4):
        p = lo.copy(); p[i] += t; D.cyl(m, p, r * 1.35, r * 1.35, .09, 10, col * .7, axis=ax)


def rack(x, z, face, lit=.5):
    """A server rack 0.8 wide, 2.1 tall, 0.9 deep. face is +1 or -1 along x."""
    solid("metal", (x - .45, 0, z - .4), (x + .45, 2.1, z + .4), DARK * 1.4)
    fx = x + face * .452
    for k in range(11):
        y = .16 + k * .175; w = .34
        P = [(fx, y, z + w * face), (fx, y, z - w * face), (fx, y + .15, z - w * face), (fx, y + .15, z + w * face)]
        D.quad("metal", P, col=STEEL * (.35 + .3 * R.random()))
        for q in range(5):
            if R.random() < lit:
                c = [lin("#ffb54d"), lin("#ff6a3a"), lin("#dfe9ff")][int(R.integers(3))] * .8; u = z + (.28 - q * .05) * face; e = face * .004
                L.quad("led", [(fx + e, y + .06, u), (fx + e, y + .06, u - .022 * face), (fx + e, y + .085, u - .022 * face), (fx + e, y + .085, u)], col=c)


def strip(x0, x1, y, z0, z1):
    D.box("metal", (x0 - .05, y, z0 - .05), (x1 + .05, y + .09, z1 + .05), STEEL * .6)
    L.quad("lamp", [(x0, y - .004, z0), (x1, y - .004, z0), (x1, y - .004, z1), (x0, y - .004, z1)], col=(1, .96, .88))


def wire(pts, r, col, m="metal"):
    for a, b in zip(pts, pts[1:]):
        a, b = np.array(a, float), np.array(b, float); d = b - a; ln = np.linalg.norm(d)
        if ln < 1e-6: continue
        d /= ln; u = np.cross(d, [0, 1., 0]); u = np.array([1., 0, 0]) if np.linalg.norm(u) < .1 else u / np.linalg.norm(u); v = np.cross(d, u)
        for i in range(6):
            t0, t1 = i * np.pi / 3, (i + 1) * np.pi / 3
            o0, o1 = (u * np.cos(t0) + v * np.sin(t0)) * r, (u * np.cos(t1) + v * np.sin(t1)) * r
            W.quad(m, [a + o1, a + o0, b + o0, b + o1], col=col)


# corridor: x -1.6..1.6, z 3..-14, 2.8 high. room: x -7..7, z -14..-27, 4 high
tiles((-1.6, -14), (1.6, 3), 0, True, CON2); tiles((-1.6, -14), (1.6, 3), 2.8, False, CON)
tiles((-7, -27), (7, -14), 0, True, CON2); tiles((-7, -27), (7, -14), 4, False, CON)
for s in (-1, 1):
    for z in np.arange(3, -14, -2.125): solid("brick" if z > -5 else "stone", (s * 1.6, 0, z), (s * 1.9, 2.8, z - 2.125), CON)
    for z in (-1, -5.2, -9.4, -13.4): solid("stone", (s * 1.6, 0, z), (s * 1.38, 2.8, z - .35), CON * .85)
    for z in np.arange(-14, -27, -2.6): solid("stone", (s * 7, 0, z), (s * 7.3, 4, z - 2.6), CON)
    solid("stone", (s * 1.6, 0, -14), (s * 7.3, 4, -13.7), CON)
    for z in (-18, -23): solid("stone", (s * 3.9 - .28, 0, z - .28), (s * 3.9 + .28, 4, z + .28), CON * .9)
solid("stone", (-1.6, 2.8, -14), (1.6, 4, -13.7), CON * .9)
for x in np.arange(-7, 7, 2.8): solid("stone", (x, 0, -27), (x + 2.8, 4, -27.3), CON)
solid("metal", (-1.6, 0, 3), (1.6, 2.8, 3.3), STEEL * .5)
D.box("metal", (-.6, 0, 2.9), (.6, 2.2, 3.01), lin("#7a3b2c")); D.box("metal", (.35, 1., 2.84), (.5, 1.08, 2.92), STEEL)
# beams, pipes, trays
for z in (-16.5, -20.5, -24.5): S.box("stone", (-7, 3.62, z - .2), (7, 4, z + .2), CON * .8, "y", ao=ao)
for x, r, c in ((-1.3, .11, lin("#7d4a33")), (-1.0, .07, STEEL), (1.25, .14, lin("#5f6a63"))): pipe((x, 2.5, 2.9), (x, 2.5, -13.9), r, c)
for y, z, r in ((3.35, -15.2, .16), (3.3, -15.7, .09), (3.3, -25.9, .14)): pipe((-6.9, y, z), (6.9, y, z), r, lin("#5f6a63"))
for x in (-5.4, 5.4): D.box("metal", (x - .3, 3.1, -26.9), (x + .3, 3.16, -14.1), STEEL * .5); [pipe((x + o, 3.2, -26.9), (x + o, 3.2, -14.1), .035, c * .6, "cloth") for o, c in ((-.2, DARK), (-.1, lin("#a33b2e")), (0, DARK), (.12, lin("#c7922f")), (.2, DARK))]
# racks along the room
for s in (-1, 1):
    for z in (-15.4, -16.3, -20.1, -21.) if s < 0 else (-15.4, -16.3, -21.2, -22.1): rack(s * 6.45, z, -s, .45)
rack(-1.05, -1.9, 1, .3); rack(-1.05, -2.75, 1, .2)
# the fallen rack: jammed across the corridor, a gap on the right
from math import cos, sin
th = 1.02
def lean(P):
    P = np.asarray(P, float) - [0, 0, 0]; x, y = P[:, 0], P[:, 1]
    return np.stack([-1.52 + x * cos(th) + y * sin(th) * .0 + y * cos(th) * .9, .02 + y * sin(th) + x * .0 + np.maximum(0, -x) * .2, P[:, 2] - 6.9], 1)
D.box("metal", (0, 0, -.45), (.75, 2.1, .45), DARK * 1.5, f=lean, ao=ao)
for k in range(10): D.box("metal", (.76, .15 + k * .18, -.36), (.8, .3 + k * .18, .36), STEEL * (.3 + .3 * R.random()), f=lean)
SOLID.append([[-1.6, 0, -7.35], [.62, 2.4, -6.45]])
for k in range(14):
    x, z, s = R.uniform(-1.3, 1.2), R.uniform(-8.4, -5.5), R.uniform(.05, .16); D.box("metal", (x, 0, z), (x + s, s * .4, z + s * 1.4), STEEL * R.uniform(.3, .7))
# fuse boxes: open cabinets with an empty slot
FUSES = [((-6.98, 1.35, -18.3), 1), ((6.98, 1.35, -18.7), -1), ((6.98, 1.35, -25.2), -1)]
for (x, y, z), s in FUSES:
    a, b = sorted((x, x + s * .28)); D.box("metal", (a, y - .5, z - .38), (b, y + .5, z + .38), lin("#8a7a3a"), ao=ao)
    f = x + s * .285; w = .31 * s
    D.quad("metal", [(f, y - .42, z + w), (f, y - .42, z - w), (f, y + .42, z - w), (f, y + .42, z + w)], col=DARK * .6)
    for k in range(3):
        c, e = y + .26 - k * .26, sorted((f, f + s * .05)); D.box("metal", (e[0], c - .07, z - .2), (e[1], c + .07, z + .2), lin("#c9c4b4") if k != 1 else DARK)
# junction board: the avenue drawn as a line of bulbs
BD = lin("#1d2a33")
solid("metal", (-3.1, .0, -26.98), (3.1, .82, -26.2), STEEL * .45); D.box("metal", (-3.1, .82, -26.5), (3.1, .88, -26.0), STEEL * .6)
D.box("metal", (-3.1, .9, -26.98), (3.1, 2.95, -26.75), BD * 1.6)
D.quad("metal", [(-2.95, 1.02, -26.74), (2.95, 1.02, -26.74), (2.95, 2.83, -26.74), (-2.95, 2.83, -26.74)], col=BD * .7)
bulbs = []
for i in range(8):
    x = -2.45 + i * .7; y = 1.9 + (.38 if i % 2 else -.1); bulbs.append([x, y, -26.72])
    D.box("metal", (x - .012, 1.5, -26.735), (x + .012, 2.5, -26.728), STEEL); D.cyl("metal", np.array([x, .88, -26.2]), .05, .05, .05, 10, STEEL)
D.box("metal", (-2.8, 1.91, -26.735), (2.8, 1.935, -26.728), lin("#d9c38a"))
# monitors and a chair by the board
for x in (-4.5, 4.4): solid("metal", (x - .6, 0, -26.9), (x + .6, .78, -26.1), STEEL * .5); D.box("metal", (x - .42, .95, -26.6), (x + .42, 1.5, -26.53), DARK); L.quad("screen", [(x - .39, .98, -26.525), (x + .39, .98, -26.525), (x + .39, 1.47, -26.525), (x - .39, 1.47, -26.525)], col=(.45, .75, 1.))
# blue cable: rack, fuse one, fuse two, fuse three, board
c = [(1.2, .03, -7.2), (1.3, .03, -9), (.9, .03, -11.2), (1.1, .03, -13.4), (-.6, .03, -14.8), (-3., .03, -16.8), (-5.4, .03, -18.1), (-6.85, .03, -18.3), (-6.85, .85, -18.3)]
wire(c, .035, BLUE); wire([(-6.6, .03, -18.5), (-4.6, .03, -19.6), (-.5, .03, -19.9), (3., .03, -19.2), (6.85, .03, -18.7), (6.85, .85, -18.7)], .035, BLUE)
wire([(6.6, .03, -18.9), (5., .03, -20.3), (4.9, .03, -23.6), (6.85, .03, -25.2), (6.85, .85, -25.2)], .035, BLUE); wire([(6.6, .03, -25.4), (4., .03, -25.6), (2.6, .03, -26.1), (2.6, .6, -26.2)], .035, BLUE)
for k in range(6):
    x = R.uniform(-1.2, 1.2); z = R.uniform(-13, 1); wire([(x, 2.75, z), (x + .05, 2.3, z + .1), (x + .2, 2.05, z + .25)], .012, DARK)
LAMPS = [[0, 2.66, -1.2], [0, 2.66, -10.8], [-3.2, 3.5, -18.4], [3.2, 3.5, -18.4], [0, 3.5, -23.6]]
for x, y, z in LAMPS: strip(x - .1, x + .1, y, z - .7, z + .7)
print(B.save("vault", dict(shell=S, detail=D, wires=W, lamps=L)))
json.dump(dict(solid=SOLID, lamps=LAMPS, bulbs=bulbs, fuses=[[x + s * .3, y, z] for (x, y, z), s in FUSES]), open(OUT + "vault.json", "w"))
