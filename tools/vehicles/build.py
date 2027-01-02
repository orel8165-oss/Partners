"""Models every vehicle and writes GLB files and shading maps to game/assets/vehicles/.
Run: GLTFPACK=<path to gltfpack> python3 tools/vehicles/build.py [name ...]
Needs: pip install numpy scipy shapely mapbox_earcut xatlas embreex pillow. gltfpack comes from meshoptimizer, and so does MESHOPT_LIB (see lods.py)."""
import os, subprocess, sys, tempfile
import numpy as np
from surface import *
import bake, lods

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/vehicles")
PACK = os.environ.get("GLTFPACK", "gltfpack")


class Car:
    """Lower body and cabin for anything with a bonnet. Places along the car are 0 at the nose and 1 at the tail."""
    def __init__(s, L, W, r, gc, axles, top, belt, **k):
        s.L, s.W, s.r, s.gc, s.axles, s.belt = L, W / 2, r, gc, axles, belt
        s.Z = lambda t: L / 2 - np.asarray(t) * L
        s.top = curve(*top)
        s.k = dict(nose=[(0, -.07), (.16, -.015), (.34, 0), (.55, -.02), (.8, -.06), (1, -.13)], tail=[(0, -.1), (.2, -.015), (.4, 0), (.62, -.03), (.85, -.03), (1, -.05)],
                   side=[(0, .9), (.1, .945), (.3, .965), (.56, .966), (.66, 1.), (.73, .999), (1, .95)], plan=(.17, .13), pf=.16, pb=.1, flare=.028, crown=.035, radii=(.12, .06, .15), tw=.225)
        s.k.update(k)
        s.side, s.nose, s.tail = curve(*s.k["side"]), curve(*s.k["nose"]), curve(*s.k["tail"])

    def lower(s, a, b, c):
        k = s.k; t = (1 - b) / 2
        z = s.Z(t); yt = s.top(t); y = s.gc + c * (yt - s.gc)
        w = s.W * (1 - k["plan"][0] * np.maximum(0, .36 - t) ** 2 / .36 ** 2 * .55 - k["plan"][1] * np.maximum(0, t - .68) ** 2 / .32 ** 2 * .55) * s.side(c)
        fl = 0
        for ax in s.axles:
            d = np.hypot(z - s.Z(ax), y - s.r)
            fl = fl + np.exp(-np.maximum(0, d - s.r * 1.12) ** 2 / .012) * smooth(s.W * 1.2, 0, np.abs(d - s.r)) 
        x = a * np.minimum(w + k["flare"] * fl * (c < .97), s.W)
        y = y + k["crown"] * (1 - a ** 2) * smooth(.55, 1, c)
        z = z + smooth(.5, 1, b) * (s.nose(c) - k["pf"] * a ** 2.4) - smooth(.5, 1, -b) * (s.tail(c) - k["pb"] * a ** 2.4)
        return np.stack([x, y, z], -1)

    def cabin(s, ws, rear, roof, wide, curve_=.05):
        """ws and rear: (height 0..1, place) along the windscreen and the back. wide: (height, half width)."""
        s.ws, s.rear, s.roof, s.wide = curve(*ws), curve(*rear), curve(*roof), curve(*wide)
        s.yb = s.belt - .09
        s.top_y = max(y for _, y in roof)
        def f(a, b, c):
            t0, t1 = s.ws(c), s.rear(c); u = (1 - b) / 2
            t = t0 + (t1 - t0) * u
            y = s.yb + c * (s.roof(t) - s.yb) + .03 * (1 - a ** 2) * smooth(.5, 1, c)
            x = a * s.wide(c) * (1 - .1 * np.maximum(0, .4 - u) ** 2 / .16 - .1 * np.maximum(0, u - .55) ** 2 / .2)
            z = s.Z(t) - curve_ * a ** 2.2 * smooth(.3, 1, b) * (1.2 - .5 * c) + curve_ * .8 * a ** 2.2 * smooth(.3, 1, -b)
            return np.stack([x, y, z], -1)
        return f

    def cz(s, y, rear=False, d=0.):
        """Where the windscreen or the back sits at height y, moved d towards the middle."""
        c = np.clip((y - s.yb) / (s.top_y - s.yb), 0, 1)
        return float(s.Z((s.rear if rear else s.ws)(c))) + (d if rear else -d)


def arches(m, s, trim=None, r=1.13):
    for ax in s.axles:
        c = Point(float(s.Z(ax)), s.r + .012)
        g = c.buffer(s.r * r, quad_segs=14)
        m = paint(m, SIDE, g, "dark", push=(-.42, 0, 0))
        if trim:
            m = paint(m, SIDE, c.buffer(s.r * r + trim, quad_segs=14).difference(g), "trim", push=(.014, 0, 0))
    return m


def wheel(r, w, style=0, rim=.69, ref="rim"):
    """Faces +X. A tyre with real shoulders, a dished rim, and spokes cut out of it with the brake disc behind."""
    h = w / 2; R = r * rim
    tyre = lathe([(-h * .8, R * .97), (-h, r * .84), (-h * .93, r * .955), (-h * .72, r), (h * .72, r), (h * .93, r * .955), (h * 1., r * .86), (h * .9, R * 1.02), (h * .84, R)], "rubber", 30)
    lip = lathe([(h * .84, R), (h * .9, R * .985), (h * .84, R * .945), (h * .62, R * .93)], "rim", 30)
    a = np.linspace(0, 2 * np.pi, 31); rad = np.array([.0, .12, .2, .45, .72, .93]) * R
    dish = np.interp(rad / R, [0, .2, .5, .93], [h * .74, h * .74, h * .66, h * .8])
    P = np.stack([np.broadcast_to(dish[:, None], (len(rad), 31)), rad[:, None] * np.cos(a), rad[:, None] * np.sin(a)], -1)
    face = grid_mesh(P, ref)
    if (face.n[:, :, 0].mean() < 0): face = Mesh(face.p[:, ::-1], -face.n[:, ::-1], face.m)
    view = (lambda p: p[..., [2, 1]], lambda n: n[:, 0] > .1)
    n, holes = {0: (5, [[(.3, -12), (.9, -19), (.9, 19), (.3, 12)], [(.46, 31), (.9, 29.5), (.9, 42.5), (.46, 41)]]), 1: (7, [[(.34, -14), (.9, -15), (.9, 12), (.34, 6)]]),
                2: (10, [[(.56, -9), (.88, -9), (.88, 9), (.56, 9)]]), 3: (6, [[(.3, -15), (.89, -20), (.89, 20), (.3, 15)]])}[style]
    G = []
    for i in range(n):
        for q in holes:
            pts = []
            for (r0, a0), (r1, a1) in zip(q, q[1:] + q[:1]):
                for u in np.linspace(0, 1, 5)[:-1]:
                    rr, an = r0 + (r1 - r0) * u, np.radians(a0 + (a1 - a0) * u + i * 360 / n); pts.append((rr * R * np.sin(an), rr * R * np.cos(an)))
            G.append(rounded(pts, .008))
    face = paint(face, view, unary_union(G), "dark", push=(-.055, 0, 0), wall=ref, drop=True)
    back_ = lathe([(h * .2, R * .95), (h * .2, R * .62), (h * .26, R * .6), (h * .26, R * .2)], "disc", 24); back_.m[back_.n[:, :, 0].mean(1) < .5] = IX["dark"]
    back_ = back_ if back_.n[:, :, 0].mean() > 0 else Mesh(back_.p[:, ::-1], -back_.n[:, ::-1], back_.m)
    rr = np.hypot(back_.p[..., 1], back_.p[..., 2]).mean(1); back_.m[rr > R * .64] = IX["dark"]
    cap = lathe([(h * .74, R * .13), (h * .84, R * .12), (h * .86, 0.001)], "trim", 14)
    fix = lambda m: m if (np.cross(m.p[:, 1] - m.p[:, 0], m.p[:, 2] - m.p[:, 0]) * (m.p.mean(1) * [0, 1, 1] + [0, 0, 0])).sum() > 0 else Mesh(m.p[:, ::-1], -m.n[:, ::-1], m.m)
    tyre = fix(tyre)
    for q in (lip, cap):
        if q.n[:, :, 0].mean() < 0: q.p, q.n = q.p[:, ::-1], -q.n[:, ::-1]
    return merge(tyre, lip, face, back_, cap)


def mirror_arm(x, y, z, part="paint", s=1.):
    m = block((0, 0, 0), (.2 * s, .13 * s, .15 * s), .055 * s, part, 3)
    m.m[(m.n[:, :, 2].mean(1) < -.85)] = IX["glass"]
    m = m.map(lambda p: p * [1, 1, 1] + np.stack([p[..., 0] * 0, p[..., 0] * .06, p[..., 0] * -.35], -1))
    return merge(m.move(x + .13, y + .05, z), block((x + .03, y, z), (.12, .025, .05), .01, "trim"))


def side_glass(C, s, y0, y1, pillars, fw=.1, bw=.12, r=.045, gasket=.016, tail=None, part="glass"):
    """Side windows as one dark band with the glass set into it, and the pillars between."""
    n = 7; ys = np.linspace(y0, y1, n)
    F = [(s.cz(y, False, fw), y) for y in ys]; B = [(s.cz(y, True, bw) if tail is None else tail(y), y) for y in ys]
    band = rounded(F + B[::-1], r)
    C = paint(C, SIDE, band, "trim")
    g = band.buffer(-gasket, join_style=1)
    for z0, z1, w in pillars:
        g = g.difference(bar([(z0, y0 - .2), (z1, y1 + .2)], w))
    return paint(C, SIDE, unary_union([rounded(list(q.exterior.coords), .012) for q in polys(g) if q.area > .004]), part, push=(-.005, 0, 0), wall="trim"), band


def screen(C, s, y0, y1, rear=False, pillar=.075, frame=.02, zmid=0.):
    """Windscreen or rear window, seen from the front."""
    def half(y):
        c = np.clip((y - s.yb) / (s.top_y - s.yb), 0, 1); return float(s.wide(c)) * .9 - pillar
    view = (lambda p: p[..., [0, 1]], (lambda n: n[:, 2] < -.03) if rear else (lambda n: n[:, 2] > .02), (lambda p: p[..., 2].mean(1) < zmid) if rear else (lambda p: p[..., 2].mean(1) > zmid))
    ys = np.linspace(y0, y1, 5)
    o = [(half(y), y) for y in ys]
    g = rounded([(-x, y) for x, y in o] + o[::-1], .06).intersection(box(0, 0, 3, 5))
    C = paint(C, view, g, "trim")
    i = rounded([(-x + frame, min(max(y, y0 + frame), y1 - frame)) for x, y in o] + [(x - frame, min(max(y, y0 + frame), y1 - frame)) for x, y in o[::-1]], .05).intersection(box(0, 0, 3, 5))
    return paint(C, view, i, "glass", push=(0, 0, .004 if rear else -.004), wall="trim")


def doors(B, s, cuts, sill, belt, lean=.0):
    for z in cuts:
        B = paint(B, SIDE, line([(z + lean, sill), (z, sill + (belt - sill) * .55), (z - lean * .5, belt + .06)]), "gap")
    a, b = max(cuts), min(cuts)
    return paint(B, SIDE, line([(a, sill), (b, sill)]), "gap")


def handles(B, zs, y, L=.17):
    for z in zs:
        B = paint(B, SIDE, bar([(z, y), (z - L, y + .006)], .034), "gap")
        B = paint(B, SIDE, bar([(z, y), (z - L, y + .006)], .024), "paint", push=(.008, 0, 0))
    return B


F0 = lambda s: front(float(s.Z(0)))
B0 = lambda s: back(float(s.Z(1)))


def sedan():
    s = Car(4.72, 1.86, .335, .17, (.19, .8), [(0, .70), (.05, .755), (.14, .82), (.28, .915), (.4, .955), (.7, .985), (.88, 1.01), (.97, 1.0), (1, .97)], .93)
    B = shell(s.lower, (1.86, .75, 4.72), s.k["radii"])
    f, b = F0(s), B0(s)
    B = paint(B, SIDE, box(-2.05, 0, 2.05, .27), "trim")
    B = arches(B, s)
    # nose: a low dark mouth, a thin light bar over dark lenses, side blades
    B = paint(B, f, rounded([(0, .25), (.5, .25), (.62, .3), (.54, .42), (0, .42), (-.1, .42), (-.1, .25)], .03), "trim", push=(0, 0, -.035))
    for y in (.3, .34, .38): B = paint(B, f, bar([(0, y), (.5, y)], .008), "chrome", push=(0, 0, .02))
    lens = rounded([(.36, .6), (.95, .575), (1.16, .62), (1.13, .675), (.9, .675), (.4, .648)], .016)
    B = paint(B, f, lens, "lens", push=(0, 0, -.008), wall="trim")
    B = paint(B, f, bar([(-.1, .663), (.42, .663), (.9, .688), (1.14, .693)], .014), "headlight")
    for x in (.56, .68, .8): B = paint(B, f, rounded([(x, .604), (x + .085, .601), (x + .085, .643), (x, .643)], .01), "headlight")
    B = paint(B, f, rounded([(.82, .27), (.93, .27), (.98, .5), (.93, .5)], .02), "trim", push=(0, 0, -.02))
    B = paint(B, f, box(0, .48, .26, .59), "plate")
    # tail: full-width red bar
    B = paint(B, b, rounded([(-.1, .8), (.9, .8), (1.12, .83), (1.1, .9), (.85, .905), (-.1, .87)], .02), "redlens")
    B = paint(B, b, bar([(-.1, .857), (.86, .88), (1.07, .878)], .018), "taillight")
    B = paint(B, b, bar([(.62, .828), (.9, .838)], .02), "taillight")
    B = paint(B, b, rounded([(-.1, .2), (.78, .2), (.9, .33), (.72, .42), (-.1, .42)], .04), "trim", push=(0, 0, .02))
    B = paint(B, b, box(0, .55, .26, .66), "plate", push=(0, 0, .012), wall="trim")
    B = paint(B, b, line([(-.1, .73), (.75, .73), (.86, .8)]), "gap")
    Z = s.Z
    B = doors(B, s, [float(Z(.33)), float(Z(.545)), float(Z(.735))], .3, .95, .02)
    B = handles(B, [float(Z(.505)), float(Z(.7))], .8)
    B = paint(B, TOP, line([(.7, float(Z(.29))), (.69, float(Z(.1))), (.6, float(Z(.045)))]), "gap")
    B = paint(B, SIDE, bar([(1.47, .62), (1.43, .64), (1.25, .642)], .022), "trim")
    C = shell(s.cabin([(0, .235), (.3, .3), (.7, .4), (1, .485)], [(0, .945), (.25, .9), (.6, .82), (1, .7)], [(.2, 1.39), (.45, 1.42), (.56, 1.43), (.75, 1.41), (.95, 1.35)], [(0, .875), (.25, .83), (.6, .74), (1, .6)]), (1.6, .6, 2.9), (.12, .09, .2), (6, 26, 11))
    C, _ = side_glass(C, s, .985, 1.335, [(float(Z(.545)), float(Z(.56)), .05), (float(Z(.77)), float(Z(.72)), .03)], .17, .3)
    C = screen(C, s, .97, 1.3, zmid=.3); C = screen(C, s, 1.03, 1.345, True, .1, zmid=-.6)
    C = paint(C, TOP, rounded([(-.5, .05), (.5, .05), (.5, -.85), (-.5, -.85)], .05).intersection(box(0, -3, 2, 3)), "glass")
    return s, merge(B, C, mirror_arm(.83, .97, .72)), wheel(.335, .225, 0)


def hatch():
    s = Car(4.15, 1.8, .33, .17, (.18, .83), [(0, .74), (.05, .8), (.15, .88), (.25, .95), (.5, .97), (.8, 1.0), (1, 1.0)], .95, plan=(.2, .16), pf=.18, pb=.12, flare=.036,
            tail=[(0, -.1), (.2, -.01), (.42, 0), (.7, -.03), (1, -.05)])
    B = shell(s.lower, (1.8, .78, 4.15), s.k["radii"])
    f, b = F0(s), B0(s)
    B = paint(B, SIDE, box(-1.8, 0, 1.8, .29), "trim")
    B = arches(B, s, .035)
    B = paint(B, f, rounded([(-.1, .24), (.56, .24), (.66, .33), (.52, .46), (-.1, .46)], .035), "trim", push=(0, 0, -.03))
    for k in range(5): B = paint(B, f, bar([(.05 + k * .1, .28), (.1 + k * .1, .42)], .012), "gap", push=(0, 0, .012))
    # round eyes joined by a dark band
    B = paint(B, f, rounded([(-.1, .625), (.55, .625), (.62, .57), (1.02, .57), (1.08, .66), (1.0, .745), (.62, .735), (.55, .69), (-.1, .69)], .02), "lens", push=(0, 0, -.006), wall="trim")
    for x in (.68, .87):
        c = Point(x, .655); B = paint(B, f, c.buffer(.062).difference(c.buffer(.047)), "headlight"); B = paint(B, f, c.buffer(.026), "headlight")
    B = paint(B, f, box(0, .5, .26, .605), "plate")
    b_ = rounded([(.5, .78), (1.02, .76), (1.06, .93), (.98, .955), (.55, .93)], .03)
    B = paint(B, b, b_, "redlens"); B = paint(B, b, bar([(.56, .87), (.56, .82), (.97, .8), (.97, .915), (.6, .895)], .018), "taillight")
    B = paint(B, b, rounded([(-.1, .2), (.76, .2), (.86, .36), (.7, .44), (-.1, .44)], .04), "trim", push=(0, 0, .02))
    B = paint(B, b, box(0, .62, .26, .73), "plate", push=(0, 0, .012), wall="trim")
    Z = s.Z
    B = doors(B, s, [float(Z(.315)), float(Z(.545)), float(Z(.74))], .32, .97, .02); B = handles(B, [float(Z(.5)), float(Z(.7))], .82)
    B = paint(B, TOP, line([(.66, float(Z(.27))), (.65, float(Z(.1))), (.55, float(Z(.05)))]), "gap")
    C = shell(s.cabin([(0, .2), (.3, .27), (.7, .37), (1, .445)], [(0, .985), (.3, .965), (.7, .925), (1, .87)], [(.2, 1.46), (.5, 1.49), (.62, 1.5), (.85, 1.48), (1, 1.43)], [(0, .84), (.25, .8), (.6, .73), (1, .61)]), (1.6, .66, 3.1), (.12, .09, .17), (6, 26, 11))
    C, _ = side_glass(C, s, 1.01, 1.4, [(float(Z(.55)), float(Z(.555)), .05), (float(Z(.775)), float(Z(.755)), .09)], .16, .2)
    C = screen(C, s, .99, 1.44, zmid=.2); C = screen(C, s, 1.05, 1.4, True, .1, zmid=-1.)
    C = paint(C, (SIDE[0], lambda n: n[:, 1] > .45), box(-3, 1.43, 3, 2), "paint")
    m = merge(B, C, mirror_arm(.8, .99, .62), block((0, top_at(C, 0, -1.5) - .022, -1.6), (1.02, .04, .2), .014, "paint").half())
    return s, m, wheel(.33, .215, 1)


def suv():
    s = Car(4.72, 1.96, .39, .25, (.185, .81), [(0, .93), (.05, .99), (.15, 1.04), (.25, 1.09), (.5, 1.11), (.8, 1.13), (1, 1.12)], 1.1, plan=(.16, .12), flare=.035, radii=(.12, .1, .17),
            side=[(0, .93), (.12, .955), (.35, .965), (.56, .972), (.68, 1.), (.76, .998), (1, .95)])
    B = shell(s.lower, (1.96, .87, 4.72), s.k["radii"])
    f, b = F0(s), B0(s)
    B = paint(B, SIDE, box(-2.1, 0, 2.1, .43), "trim"); B = arches(B, s, .06)
    B = paint(B, f, rounded([(-.1, .6), (.56, .6), (.7, .86), (-.1, .86)], .04), "trim", push=(0, 0, -.045))
    for k in range(6): B = paint(B, f, bar([(.05 + k * .105, .63), (.05 + k * .115, .83)], .026), "chrome", push=(0, 0, .03))
    B = paint(B, f, rounded([(-.1, .28), (1.0, .28), (1.12, .42), (.6, .47), (.5, .53), (-.1, .53)], .03), "trim", push=(0, 0, .006))
    B = paint(B, f, rounded([(.74, .76), (1.14, .78), (1.16, .87), (.78, .87)], .02), "lens", push=(0, 0, -.01), wall="trim")
    B = paint(B, f, bar([(.77, .9), (1.17, .9)], .018), "headlight")
    for x in (.8, .91, 1.02): B = paint(B, f, rounded([(x, .785), (x + .08, .785), (x + .08, .845), (x, .845)], .012), "headlight")
    B = paint(B, f, rounded([(.76, .52), (.92, .52), (.92, .6), (.76, .6)], .02), "lens"); B = paint(B, f, bar([(.79, .56), (.89, .56)], .03), "indicator")
    B = paint(B, f, box(0, .4, .26, .51), "plate")
    B = paint(B, b, rounded([(-.1, .93), (.85, .93), (1.1, .9), (1.12, 1.06), (.85, 1.05), (-.1, 1.0)], .02), "redlens"); B = paint(B, b, bar([(-.1, .967), (.86, .985), (1.06, .98)], .02), "taillight"); B = paint(B, b, bar([(.9, .945), (1.06, .935)], .02), "indicator")
    B = paint(B, b, rounded([(-.1, .28), (1.1, .28), (1.1, .48), (.7, .56), (-.1, .56)], .04), "trim", push=(0, 0, -.006)); B = paint(B, b, box(0, .7, .26, .81), "plate", push=(0, 0, .012), wall="trim")
    Z = s.Z
    B = doors(B, s, [float(Z(.315)), float(Z(.545)), float(Z(.74))], .46, 1.12, .02); B = handles(B, [float(Z(.5)), float(Z(.7))], .96)
    B = paint(B, TOP, line([(.72, float(Z(.27))), (.71, float(Z(.1))), (.6, float(Z(.05)))]), "gap")
    C = shell(s.cabin([(0, .2), (.3, .265), (.7, .345), (1, .405)], [(0, .985), (.35, .965), (.7, .935), (1, .9)], [(.2, 1.7), (.5, 1.74), (.65, 1.75), (.85, 1.74), (1, 1.7)], [(0, .92), (.25, .885), (.6, .81), (1, .69)]), (1.7, .75, 3.6), (.13, .1, .17), (6, 26, 11))
    C, _ = side_glass(C, s, 1.165, 1.63, [(float(Z(.55)), float(Z(.555)), .05), (float(Z(.755)), float(Z(.75)), .08)], .17, .2)
    C = screen(C, s, 1.14, 1.68, zmid=.3); C = screen(C, s, 1.2, 1.62, True, .11, zmid=-1.2)
    ry = top_at(C, .62, -.3, .03) + .02
    rail = merge(block((.62, ry, -.3), (.035, .03, 2.1), .012, "chrome"), *[block((.62, ry - .03, z), (.035, .05, .09), .01, "trim") for z in (.68, -.3, -1.28)])
    return s, merge(B, C, rail, mirror_arm(.9, 1.15, .78, s=1.15), block((0, top_at(C, 0, -1.84) - .022, -1.95), (1.14, .04, .2), .014, "paint").half()), wheel(.39, .245, 3)


def box_van(s, top, roof_r=.16):
    return shell(s.lower, (s.W * 2, top, s.L), s.k["radii"], (6, 34, 24))


def van():
    s = Car(5.3, 2.02, .36, .22, (.165, .78), [(0, 2.16), (.3, 2.2), (.6, 2.22), (1, 2.18)], 1.2, plan=(.12, .05), pf=.14, pb=.05, flare=.02, crown=.05, radii=(.16, .17, .16),
            nose=[(0, -.07), (.08, -.01), (.2, 0), (.3, -.02), (.38, -.09), (.46, -.3), (.7, -.72), (.9, -1.1), (1, -1.32)], tail=[(0, -.06), (.1, 0), (.9, -.03), (1, -.07)],
            side=[(0, .93), (.07, .965), (.2, .985), (.36, 1.), (.5, .99), (.75, .945), (1, .86)])
    lo = s.lower
    def low(a, b, c):   # the slope of the nose only reaches as far back as the front doors
        k = s.k; t = (1 - b) / 2; p = lo(a, b, c)
        full = smooth(.5, 1, b) * s.nose(c); p[..., 2] += np.broadcast_to(smooth(0, 1, b) * s.nose(c) - full, p[..., 2].shape) * 1.; return p
    B = shell(low, (2.02, 2.0, 5.3), s.k["radii"], (6, 34, 26))
    f, b = F0(s), B0(s); Z = s.Z
    B = paint(B, SIDE, box(-2.5, 0, 2.5, .44), "trim"); B = arches(B, s, .05)
    B = paint(B, f, rounded([(-.1, .26), (1.02, .26), (1.1, .44), (.7, .52), (-.1, .52)], .03), "trim", push=(0, 0, .006)); B = paint(B, f, rounded([(-.1, .32), (.5, .32), (.44, .44), (-.1, .44)], .02), "gap", push=(0, 0, -.03))
    B = paint(B, f, rounded([(-.1, .74), (.66, .74), (.74, .7), (1.12, .74), (1.14, .86), (.74, .84), (.66, .8), (-.1, .8)], .015), "lens", push=(0, 0, -.008), wall="trim")
    B = paint(B, f, bar([(.76, .822), (1.1, .838)], .016), "headlight"); B = paint(B, f, bar([(-.1, .77), (.62, .77)], .012), "headlight")
    for x in (.8, .92): B = paint(B, f, rounded([(x, .745), (x + .09, .75), (x + .09, .805), (x, .8)], .012), "headlight")
    B = paint(B, f, box(0, .55, .26, .66), "plate")
    vf = (lambda p: p[..., [0, 1]], lambda n: n[:, 2] > .3, lambda p: p[..., 2].mean(1) > .6)
    ws = rounded([(-.9, 1.17), (.9, 1.17), (.79, 1.95), (-.79, 1.95)], .07).intersection(box(0, 0, 3, 3))
    B = paint(B, vf, ws, "trim"); B = paint(B, vf, ws.buffer(-.022).union(box(0, 1.2, .5, 1.92)), "glass", push=(0, 0, -.004), wall="trim")
    fr = lambda y, d: 2.65 + float(s.nose((y - .22) / 1.96)) - d
    win = rounded([(fr(1.28, .26), 1.2), (fr(1.5, .24), 1.5), (fr(1.82, .22), 1.82), (.62, 1.82), (.62, 1.2)], .05)
    B = paint(B, SIDE, win, "trim"); B = paint(B, SIDE, rounded(list(win.buffer(-.016).exterior.coords), .01).difference(bar([(1.5, 1.1), (1.38, 2)], .035)), "glass", push=(-.005, 0, 0), wall="trim")
    for z in (1.72, .56): B = paint(B, SIDE, line([(z, .47), (z, 1.15), (z - .0, 1.2)]), "gap")
    B = paint(B, SIDE, line([(.56, 1.2), (.56, 1.9), (1.0, 1.92)]), "gap"); B = paint(B, SIDE, line([(1.72, .47), (-.75, .47), (-.75, 1.95), (.56, 1.95)]), "gap")
    B = paint(B, SIDE, bar([(.45, 1.16), (-2.45, 1.16)], .035), "trim"); B = handles(B, [.82, .4], 1.06, .2)
    B = paint(B, SIDE, rounded([(-.95, 1.3), (-2.35, 1.3), (-2.35, 1.95), (-.95, 1.95)], .06).boundary.buffer(.004), "gap")
    B = paint(B, b, rounded([(.9, .78), (1.12, .78), (1.12, 1.5), (.94, 1.5)], .03), "redlens"); B = paint(B, b, bar([(1.02, .86), (1.02, 1.42)], .03), "taillight"); B = paint(B, b, bar([(.95, .9), (.95, 1.05)], .02), "indicator")
    rw = rounded([(.06, 1.32), (.78, 1.32), (.72, 1.9), (.06, 1.9)], .05)
    B = paint(B, b, rw, "trim"); B = paint(B, b, rw.buffer(-.02), "glass"); B = paint(B, b, line([(0, .5), (0, 2.05)], .012), "gap"); B = paint(B, b, line([(-.1, .5), (.86, .5), (.84, 2.0), (-.1, 2.06)]), "gap")
    B = paint(B, b, rounded([(-.1, .24), (1.12, .24), (1.12, .46), (-.1, .46)], .03), "trim", push=(0, 0, -.006)); B = paint(B, b, box(.3, .6, .72, .71), "plate")
    return s, merge(B, mirror_arm(.95, 1.28, 1.5, "trim", 1.4)), wheel(.36, .235, 2)


def lightbar(y, z, w):
    p = [block((0, y, z), (w, .06, .27), .02, "trim")]
    for x, part in ((w * .25, "beacon_a"), (-w * .25, "beacon_b")): p.append(block((x, y + .065, z), (w * .44, .085, .2), .03, part, 2))
    p.append(block((0, y + .06, z + .01), (.07, .06, .22), .015, "trim"))
    return merge(*p)


def responder():
    """Ethan's emergency 4x4: upright, squared off, honest. Amber band, bull bar, roof rack."""
    s = Car(5.25, 2.06, .43, .36, (.18, .8), [(0, 1.1), (.04, 1.135), (.15, 1.16), (.25, 1.19), (.5, 1.215), (1, 1.22)], 1.22, plan=(.07, .05), pf=.1, pb=.05, flare=.03, crown=.03, radii=(.1, .075, .12),
            nose=[(0, -.1), (.15, -.03), (.35, 0), (.8, -.015), (1, -.05)], tail=[(0, -.08), (.2, 0), (1, -.02)], side=[(0, .94), (.1, .96), (.4, .968), (.7, .975), (.8, .99), (.87, .985), (1, .95)])
    B = shell(s.lower, (2.06, .86, 5.25), s.k["radii"]); f, b = F0(s), B0(s); Z = s.Z
    B = paint(B, SIDE, box(-2.4, 0, 2.4, .52), "trim"); B = arches(B, s, .085, 1.15)
    B = paint(B, f, rounded([(-.1, .76), (1.02, .76), (1.08, 1.04), (-.1, 1.04)], .03), "trim", push=(0, 0, -.03))
    for k in range(4): B = paint(B, f, bar([(.0, .8 + k * .065), (.55, .8 + k * .065)], .022), "chrome", push=(0, 0, .02))
    c = Point(.79, .9); B = paint(B, f, c.buffer(.125), "lens"); B = paint(B, f, c.buffer(.118).difference(c.buffer(.096)), "headlight"); B = paint(B, f, c.buffer(.05), "headlight")
    B = paint(B, f, rounded([(1.0, .82), (1.16, .82), (1.16, .98), (1.0, .98)], .02), "indicator")
    B = paint(B, f, rounded([(-.1, .42), (1.15, .42), (1.15, .66), (-.1, .66)], .03), "trim", push=(0, 0, .03)); B = paint(B, f, box(0, .5, .26, .61), "plate", push=(0, 0, .002))
    B = paint(B, b, rounded([(.84, .78), (1.1, .78), (1.1, 1.14), (.84, 1.14)], .03), "redlens"); B = paint(B, b, rounded([(.88, .98), (1.06, .98), (1.06, 1.1), (.88, 1.1)], .02), "taillight"); B = paint(B, b, bar([(.9, .88), (1.04, .88)], .06), "indicator")
    B = paint(B, b, rounded([(-.1, .4), (1.12, .4), (1.12, .64), (-.1, .64)], .03), "trim", push=(0, 0, -.03)); B = paint(B, b, line([(-.1, .7), (.8, .7), (.8, 1.25)]), "gap")
    cuts = [float(Z(.325)), float(Z(.545)), float(Z(.735))]
    B = doors(B, s, cuts, .55, 1.24, 0.)
    B = paint(B, SIDE, box(-1.15, .79, 1.6, .93).difference(unary_union([line([(c_, .5), (c_, 1.3)]) for c_ in cuts])), "stripe_amber")
    B = paint(B, SIDE, box(-1.15, .945, 1.6, .975).difference(unary_union([line([(c_, .5), (c_, 1.3)]) for c_ in cuts])), "stripe_silver")
    B = handles(B, [float(Z(.5)), float(Z(.695))], 1.08, .18)
    B = paint(B, TOP, line([(.8, float(Z(.255))), (.8, float(Z(.05)))]), "gap"); B = paint(B, TOP, rounded([(.25, 1.75), (.5, 1.75), (.5, 1.45), (.25, 1.45)], .03), "trim", push=(0, .012, 0))
    C = shell(s.cabin([(0, .225), (.3, .27), (.7, .325), (1, .365)], [(0, .985), (.5, .975), (1, .955)], [(.2, 1.9), (.5, 1.93), (.9, 1.93), (1, 1.91)], [(0, .965), (.25, .94), (.6, .89), (1, .8)], .04), (1.8, .8, 3.6), (.1, .08, .12), (6, 26, 11))
    C, _ = side_glass(C, s, 1.29, 1.79, [(float(Z(.55)), float(Z(.55)), .07), (float(Z(.745)), float(Z(.745)), .09)], .15, .16, .05)
    C = screen(C, s, 1.27, 1.84, zmid=.3); C = screen(C, s, 1.32, 1.8, True, .12, zmid=-1.5)
    rack = [block((.74, 2.0, -.95), (.04, .035, 2.3), .012, "trim")] + [block((0, 2.0, z), (1.5, .025, .05), .01, "trim").half() for z in np.linspace(.1, -2.0, 7)] + [block((.74, 1.96, z), (.04, .08, .06), .01, "trim") for z in (.1, -.95, -2.0)]
    bull = [block((.44, .86, 2.66), (.055, .6, .055), .025, "trim", 2), block((0, 1.14, 2.655), (1.0, .055, .055), .025, "trim", 2).half(), block((0, .7, 2.665), (1.5, .07, .05), .025, "trim", 2).half()]
    spot = [lathe([(0, .0005), (0, .07)], "headlight", 14).turn("y", -90).move(.27, 1.235, 2.69), lathe([(-.075, .0005), (-.07, .05), (0, .08), (.01, .08), (.01, .07)], "trim", 14).turn("y", -90).move(.27, 1.235, 2.685)]
    steps = [block((.98, .44, -.05), (.13, .04, 2.0), .015, "trim")]
    roofbar = lightbar(1.985, .62, 1.3)
    snorkel = block((.93, 1.5, .78), (.05, .75, .06), .02, "trim", 2).turn("x", 0)
    return s, merge(B, C, mirror_arm(.96, 1.29, .85, "trim", 1.3), *rack, *bull, *spot, *steps), wheel(.43, .27, 3, .6, "rim"), roofbar


def ambulance():
    s = Car(6.1, 2.12, .4, .32, (.145, .76), [(0, 1.06), (.04, 1.11), (.1, 1.17), (.18, 1.24), (.42, 1.26), (.5, .9), (1, .86)], 1.25, plan=(.12, .0), pf=.14, pb=.03, tail=[(0, -.14), (1, -.14)], flare=.02, crown=.03, radii=(.13, .09, .14))
    B = shell(s.lower, (2.12, .94, 6.1), s.k["radii"]); f, b = F0(s), B0(s); Z = s.Z
    B = paint(B, SIDE, box(-2.9, 0, 2.9, .48), "trim"); B = arches(B, s, .05)
    B = paint(B, f, rounded([(-.1, .72), (.6, .72), (.68, 1.0), (-.1, 1.0)], .03), "trim", push=(0, 0, -.035))
    for k in range(4): B = paint(B, f, bar([(0, .76 + k * .065), (.57, .76 + k * .065)], .02), "chrome", push=(0, 0, .024))
    B = paint(B, f, rounded([(.72, .78), (1.14, .8), (1.14, .99), (.76, .97)], .03), "lens", push=(0, 0, -.008), wall="trim")
    for x in (.79, .94): B = paint(B, f, rounded([(x, .82), (x + .12, .82), (x + .12, .9), (x, .9)], .02), "headlight")
    B = paint(B, f, bar([(.79, .94), (1.1, .95)], .016), "headlight"); B = paint(B, f, rounded([(-.1, .36), (1.1, .36), (1.1, .62), (-.1, .62)], .03), "trim", push=(0, 0, .008)); B = paint(B, f, box(0, .46, .26, .57), "plate", push=(0, 0, .002))
    B = doors(B, s, [1.72, .9], .52, 1.3); B = handles(B, [1.12], 1.1, .18)
    C = shell(s.cabin([(0, .155), (.3, .2), (.7, .25), (1, .285)], [(0, .5), (1, .5)], [(.2, 2.06), (.35, 2.1), (.6, 2.1)], [(0, .985), (.3, .96), (.6, .92), (1, .8)], .05), (1.9, 1., 2.1), (.12, .1, .12), (6, 16, 11))
    C, _ = side_glass(C, s, 1.33, 1.9, [], .16, .1, .06, tail=lambda y: 1.0); C = screen(C, s, 1.3, 1.99, zmid=.9)
    M = shell(lambda a, b_, c: np.stack([a * 1.1 * np.ones_like(b_ + c), .68 + c * 2.07 + .03 * (1 - a ** 2) * smooth(.8, 1, c), -1.1 + b_ * 1.9 * np.ones_like(a + c)], -1), (2.2, 2.07, 3.8), (.07, .07, .07), (5, 12, 8), "white")
    M = paint(M, SIDE, Point(float(Z(.76)), .412).buffer(.47), "dark", push=(-.3, 0, 0), wall="trim")
    ring = box(-2.96, 1.16, .76, 1.36); M = paint(M, SIDE, ring, "stripe_red"); M = paint(M, SIDE, box(-2.96, 1.4, .76, 1.45), "stripe_silver")
    for k in range(9): M = paint(M, SIDE, Polygon([(-2.96 + k * .4, .98), (-2.8 + k * .4, .98), (-2.66 + k * .4, 1.1), (-2.82 + k * .4, 1.1)]).difference(Point(float(Z(.76)), .412).buffer(.5)), "stripe_red")
    cross = unary_union([affinity.rotate(box(-.085, -.27, .085, .27), a) for a in (0, 60, 120)]); M = paint(M, SIDE, affinity.translate(cross, -1.95, 2.08), "stripe_red")
    wn = rounded([(-.95, 1.82), (.2, 1.82), (.2, 2.34), (-.95, 2.34)], .06); M = paint(M, SIDE, wn, "trim"); M = paint(M, SIDE, wn.buffer(-.02), "glass", push=(-.006, 0, 0), wall="trim")
    M = paint(M, SIDE, line([(-1.25, .74), (-1.25, 2.55), (.45, 2.55), (.45, .74)], .009).difference(Point(float(Z(.76)), .412).buffer(.5)), "gap")
    mb = back(-3.0); M = paint(M, mb, box(-.1, .8, .006, 2.6), "gap"); M = paint(M, mb, line([(-.1, .8), (.86, .8), (.86, 2.6), (-.1, 2.6)], .009), "gap")
    rw = rounded([(.14, 1.75), (.74, 1.75), (.74, 2.3), (.14, 2.3)], .05); M = paint(M, mb, rw, "trim"); M = paint(M, mb, rw.buffer(-.02), "glass")
    for k in range(6): M = paint(M, mb, Polygon([(.1 + k * .13, .9), (.18 + k * .13, .9), (.1 + k * .13, 1.5), (.02 + k * .13, 1.5)]), "stripe_red" if k % 2 == 0 else "stripe_silver")
    M = paint(M, mb, rounded([(.92, 1.2), (1.04, 1.2), (1.04, 1.7), (.92, 1.7)], .03), "redlens"); M = paint(M, mb, bar([(.98, 1.27), (.98, 1.5)], .05), "taillight"); M = paint(M, mb, bar([(.98, 1.6), (.98, 1.64)], .05), "indicator")
    bcn = [block((.85, 2.63, -3.0), (.3, .12, .07), .025, "beacon_a", 2), block((1.1, 2.6, .45), (.05, .11, .3), .02, "beacon_a", 2), block((1.1, 2.6, -2.6), (.05, .11, .3), .02, "beacon_a", 2), block((0, .5, -2.98), (1.9, .1, .16), .03, "trim").half()]
    bar_ = lightbar(2.14, 1.12, 1.35)
    return s, merge(B, C, M, mirror_arm(.98, 1.34, 1.42, "trim", 1.35), *bcn), wheel(.4, .25, 2), bar_


def bus():
    s = Car(11.7, 2.52, .5, .32, (.19, .77), [(0, 3.0), (.1, 3.06), (.5, 3.08), (1, 3.02)], 1.3, plan=(.02, .02), pf=.16, pb=.06, flare=.0, crown=.05, radii=(.17, .2, .17),
            nose=[(0, -.06), (.1, 0), (.3, -.01), (.5, -.06), (.8, -.16), (1, -.26)], tail=[(0, -.05), (.1, 0), (1, -.06)], side=[(0, .96), (.06, .99), (.2, 1.), (.4, 1.), (.7, .985), (1, .94)])
    B = shell(s.lower, (2.52, 2.75, 11.7), s.k["radii"], (6, 40, 18)); f, b = F0(s), B0(s)
    B = paint(B, SIDE, box(-6, 0, 6, .42), "trim"); B = arches(B, s, .03, 1.14)
    band = rounded([(5.3, 1.35), (5.25, 2.72), (-5.35, 2.72), (-5.35, 1.35)], .12); B = paint(B, SIDE, band, "glass")
    for i in range(7):
        z = 4.14 - i * 1.34; B = paint(B, SIDE, rounded([(z, 1.44), (z, 2.62), (z - 1.24, 2.62), (z - 1.24, 1.44)], .07), "buswindow", push=(-.012, 0, 0), wall="trim")
    for z in (4.8,):
        d = rounded([(z + .56, .46), (z + .56, 2.64), (z - .56, 2.64), (z - .56, .46)], .05)
        B = paint(B, SIDE, d, "trim"); [B := paint(B, SIDE, rounded([(z + x + .25, .56), (z + x + .25, 2.56), (z + x - .25, 2.56), (z + x - .25, .56)], .04), "buswindow", push=(-.02, 0, 0), wall="trim") for x in (-.27, .27)]
    low = box(-5.5, 1.02, 5.3, 1.14).difference(rounded([(5.4, .4), (5.4, 2), (4.2, 2), (4.2, .4)], .02)); B = paint(B, SIDE, low, "stripe_amber")
    for z in (-1.0, -2.2): B = paint(B, SIDE, rounded([(z, .5), (z, .98), (z + 1.0, .98), (z + 1.0, .5)], .03).boundary.buffer(.004), "gap")
    B = paint(B, f, rounded([(-.1, 1.12), (1.2, 1.12), (1.36, 1.25), (1.36, 2.9), (-.1, 2.9)], .1), "glass")
    B = paint(B, f, rounded([(-.1, 2.55), (.95, 2.55), (.95, 2.8), (-.1, 2.8)], .03), "busdest")
    B = paint(B, f, rounded([(.68, .7), (1.3, .74), (1.3, .92), (.72, .88)], .03), "lens", push=(0, 0, -.01), wall="trim"); B = paint(B, f, bar([(-.1, .96), (.7, .96), (1.34, .985)], .022), "headlight")
    for x in (.78, .94, 1.1): B = paint(B, f, rounded([(x, .755), (x + .11, .76), (x + .11, .85), (x, .845)], .02), "headlight")
    B = paint(B, f, rounded([(-.1, .36), (1.1, .36), (1.1, .56), (-.1, .56)], .04), "trim", push=(0, 0, -.03)); B = paint(B, f, box(0, .62, .26, .73), "plate")
    B = paint(B, b, rounded([(-.1, 1.75), (1.0, 1.75), (1.0, 2.7), (-.1, 2.7)], .08), "glass"); B = paint(B, b, rounded([(1.05, .9), (1.3, .9), (1.3, 1.7), (1.05, 1.7)], .04), "redlens"); B = paint(B, b, bar([(1.17, .98), (1.17, 1.4)], .07), "taillight"); B = paint(B, b, bar([(1.17, 1.54), (1.17, 1.6)], .07), "indicator")
    for k in range(6): B = paint(B, b, bar([(-.1, .75 + k * .1), (.75, .75 + k * .1)], .04), "trim", push=(0, 0, .015))
    roofs = [shell(lambda a, b_, c: np.stack([a * .92 * np.ones_like(b_ + c), 3.02 + c * .24 * np.ones_like(a + b_), z0 + b_ * ln * np.ones_like(a + c)], -1), (1.84, .24, ln * 2), (.1, .1, .1), (6, 8, 4), "white", False) for z0, ln in ((1.9, 1.6), (-2.3, 1.9))]
    arm = merge(block((1.28, 2.35, 5.72), (.12, .42, .1), .04, "trim", 2), block((1.2, 2.6, 5.62), (.2, .05, .2), .02, "trim"))
    return s, merge(B, *roofs, arm), wheel(.5, .3, 2, .62)


MODELS = dict(sedan=sedan, hatch=hatch, suv=suv, van=van, responder=responder, ambulance=ambulance, bus=bus)
BUDGET = dict(sedan=9000, hatch=9000, suv=10000, van=9000, responder=16000, ambulance=13000, bus=11000)


def simplify(path, out, ratio, err):
    subprocess.run([PACK, "-i", path, "-o", out, "-noq", "-kn", "-km", "-kv", "-si", f"{ratio:.4f}", "-se", err], check=True, stdout=subprocess.DEVNULL)


def make(name):
    s, half, wh, *extra = MODELS[name]()
    tmp = tempfile.mkdtemp()
    H, Wm = unweld(half), unweld(wh)
    nh, nw = len(H[3]), len(Wm[3])
    want_w = 850 if name != "responder" else 1100
    want = (BUDGET[name] - 4 * want_w) / 2
    write(f"{tmp}/h.glb", [("Body", (0, 0, 0), *H[:3], None, H[3])], name); simplify(f"{tmp}/h.glb", f"{tmp}/h2.glb", min(1, want / nh), "0.0009")
    write(f"{tmp}/w.glb", [("Wheel", (0, 0, 0), *Wm[:3], None, Wm[3])], name); simplify(f"{tmp}/w.glb", f"{tmp}/w2.glb", min(1, want_w / nw), "0.012")
    h = list(read(f"{tmp}/h2.glb").values())[0]; w = list(read(f"{tmp}/w2.glb").values())[0]
    x = unweld(extra[0]) if extra else None
    x = dict(p=x[0], n=x[1], t=x[2], f=x[3]) if x else None
    wx = s.W - s.k["tw"] / 2 - .02 if name != "bus" else 1.26 - .17
    spots = {f"Wheel{e}{sd}": (k * wx, s.r, float(s.Z(a))) for a, e in zip(s.axles, "FB") for k, sd in ((1, "L"), (-1, "R"))}
    parts, img = bake.atlas([h, w] + ([x] if x else []), spots)
    img.save(f"{OUT}/{name}_shade.png")
    h, w, *x = parts
    body = bake.join([h, bake.mirrored(h)] + x)
    turned = dict(w, p=w["p"] * [-1, 1, -1], n=w["n"] * [-1, 1, -1])
    nodes = [("Body", (0, 0, 0), body["p"], body["n"], body["t"], body["uv"], body["f"])]
    for k, at in spots.items():
        q = w if k.endswith("L") else turned
        nodes.append((k, at, q["p"], q["n"], q["t"], q["uv"], q["f"]))
    write(f"{OUT}/{name}.glb", nodes, name)
    b = body["p"]
    print(f"{name}: body {len(body['f'])} of {nh * 2}, wheel {len(w['f'])} of {nw}, total {len(body['f']) + 4 * len(w['f'])}, size {np.ptp(b[:, 0]):.2f} x {b[:, 1].max():.2f} x {np.ptp(b[:, 2]):.2f}", flush=True)
    lods.add(name)


if __name__ == "__main__":
    for n in sys.argv[1:] or MODELS:
        make(n)
