"""Animation clips written as joint angles over time, in degrees, for a body facing +Z.
Walking, running and sprinting are real recorded people, read by mocap.py."""
import numpy as np
from mh import BONES, INDEX, PARENT, SIDES, joint
from math import pi, sin, cos, radians as rad

FPS = 24


def qm(a, b):
    w, x, y, z = a; W, X, Y, Z = b
    return np.array([w*W-x*X-y*Y-z*Z, w*X+x*W+y*Z-z*Y, w*Y-x*Z+y*W+z*X, w*Z+x*Y-y*X+z*W])


def qi(a):
    return a * np.array([1, -1, -1, -1])


def ax(x=0., y=0., z=0.):
    """Turns about Y, then X, then Z, in degrees."""
    f = lambda d, v: np.array([cos(rad(d)/2), *(np.array(v) * sin(rad(d)/2))])
    return qm(qm(f(y, (0, 1, 0)), f(x, (1, 0, 0))), f(z, (0, 0, 1)))


def rot(q, v):
    return qm(qm(q, np.array([0, *v])), qi(q))[1:]


def nrm(v):
    return v / np.linalg.norm(v)


def frame(d, s):
    d = nrm(d); s = nrm(s - d * np.dot(s, d))
    return np.stack([d, s, np.cross(d, s)], 1)


def q_from_m(m):
    t = np.trace(m)
    if t > 0:
        s = np.sqrt(t + 1) * 2
        return np.array([s/4, (m[2, 1]-m[1, 2])/s, (m[0, 2]-m[2, 0])/s, (m[1, 0]-m[0, 1])/s])
    i = int(np.argmax(np.diag(m))); j, k = (i+1) % 3, (i+2) % 3
    s = np.sqrt(1 + m[i, i] - m[j, j] - m[k, k]) * 2
    q = np.zeros(4); q[0] = (m[k, j]-m[j, k])/s; q[1+i] = s/4; q[1+j] = (m[j, i]+m[i, j])/s; q[1+k] = (m[k, i]+m[i, k])/s
    return q


def align(d, s, td, ts):
    return q_from_m(frame(np.array(td, float), np.array(ts, float)) @ frame(d, s).T)


def slerp(a, b, t):
    if np.dot(a, b) < 0:
        b = -b
    return nrm(a + (b - a) * t)


REST = dict(hx=0., hy=0., hz=0., ox=0., oy=0., oz=0., sx=0., sy=0., sz=0., cx=0., cy=0., cz=0., nx=0., ny=0., nz=0., dx=0., dy=0., dz=0.,
            arm=(4., 7., 0., 14., 0., 0.), leg=(0., 2., 6., 2., 0., 0.), curl=22., clav=0., ground=True)


class Rig:
    def __init__(self, p):
        self.p = p
        self.J = np.array([joint(p, b[2]) for b in BONES]) * .1
        self.floor = p[:13380, 1].min() * .1
        self.J[:, 1] -= self.floor
        self.local = np.array([self.J[i] - (self.J[PARENT[i]] if PARENT[i] >= 0 else 0) for i in range(len(BONES))])
        self.A = {}
        self.curlaxis = {}
        for s in SIDES:
            g = lambda n: self.J[INDEX[f"{n}.{s}"]]
            hinge = np.cross(g("farm")-g("uarm"), g("hand")-g("farm"))
            self.A[f"uarm.{s}"] = align(g("farm")-g("uarm"), hinge, (0, -1, 0), (-1, 0, 0))
            d = g("f31")-g("hand")
            palm = np.cross(g("f21")-g("hand"), g("f51")-g("hand")) * (1 if s == "L" else -1)
            inward = (-1, 0, 0) if s == "L" else (1, 0, 0)
            # palm points to the thigh when the arm hangs
            if np.dot(palm, [0, -1, 0]) < 0:
                palm = -palm
            self.A[f"hand.{s}"] = align(d, palm, (0, -1, 0), inward)
            h = align(g("hand")-g("farm"), hinge, (0, -1, 0), (-1, 0, 0))
            self.A[f"farm.{s}"] = h
            hd = self.A[f"hand.{s}"]
            # share the wrist twist with the forearm
            fd = align(g("hand")-g("farm"), palm, (0, -1, 0), inward)
            self.A[f"farm.{s}"] = slerp(h, fd, .6)
            for f in range(1, 6):
                dd = g(f"f{f}3")-g(f"f{f}1")
                self.curlaxis[f"{f}.{s}"] = nrm(np.cross(dd, palm))
            # a relaxed thumb rests by the index finger, and the model's stands out
            self.curlaxis[f"thumb.{s}"] = nrm(np.cross(g("f13") - g("f11"), g("f23") - g("f21")))
            self.A[f"uleg.{s}"] = align(g("lleg")-g("uleg"), np.array([0, 0, 1.]), (0, -1, 0), (0, 0, 1))
            self.A[f"lleg.{s}"] = align(g("foot")-g("lleg"), np.array([0, 0, 1.]), (0, -1, 0), (0, 0, 1))
            f = g("toe")-g("foot"); yaw = np.degrees(np.arctan2(f[0], f[2]))
            self.A[f"foot.{s}"] = ax(y=-yaw)
        # lowest sole points, for standing on the ground
        from mh import WEIGHTS
        self.sole = {}
        for s in SIDES:
            i = INDEX[f"foot.{s}"]; t = INDEX[f"toe.{s}"]
            v = np.where(WEIGHTS[:13380, i] + WEIGHTS[:13380, t] > .9)[0]
            q = p[v] * .1; q[:, 1] -= self.floor
            low = q[:, 1] < .03
            q = q[low]; w = WEIGHTS[v[low], t]
            self.sole[s] = (q[w < .5] - self.J[i], q[w >= .5] - self.J[t])

    def solve(self, pose):
        P = {**REST, **pose}
        n = len(BONES)
        loc = np.tile([1., 0, 0, 0], (n, 1)); G = np.tile([1., 0, 0, 0], (n, 1)); pos = np.zeros((n, 3))
        sides = {}
        for s in SIDES:
            k = s.lower()
            sides[s] = (P.get("arm" + k, P["arm"]), P.get("leg" + k, P["leg"]), P.get("curl" + k, P["curl"]), P.get("clav" + k, P["clav"]))
        clean = {}
        for i, (name, par, _) in enumerate(BONES):
            b, _, s = name.partition(".")
            pi_ = PARENT[i]
            gp = G[pi_] if pi_ >= 0 else np.array([1., 0, 0, 0])
            sg = 1 if s == "L" else -1
            g = None
            if b == "hips":
                g = ax(P["hx"], P["hy"], P["hz"])
            elif b == "spine":
                l = ax(P["sx"], P["sy"], P["sz"])
            elif b == "chest":
                l = ax(P["cx"], P["cy"], P["cz"])
            elif b == "neck":
                l = ax(P["nx"], P["ny"], P["nz"])
            elif b == "head":
                l = ax(P["dx"], P["dy"], P["dz"])
            elif b == "eye":
                l = ax(P.get("ex", 0), P.get("ey", 0))
            elif b == "clav":
                l = ax(z=sg * sides[s][3], y=-sg * P.get("clavy", 0.))
            elif b == "uarm":
                f, ab, tw, *_ = sides[s][0]
                clean[name] = qm(G[INDEX["chest"]], qm(ax(-f), qm(ax(z=sg * ab), ax(y=sg * tw))))
                g = qm(clean[name], self.A[name])
            elif b == "farm":
                clean[name] = qm(clean[f"uarm.{s}"], ax(-sides[s][0][3]))
                g = qm(qm(clean[name], ax(y=sg * sides[s][0][4] * .6)), self.A[name])
            elif b == "hand":
                a = sides[s][0]
                g = qm(qm(qm(clean[f"farm.{s}"], ax(x=-(a[6] if len(a) > 6 else 0))), qm(ax(y=sg * a[4]), ax(z=-sg * a[5]))), self.A[name])
            elif b[0] == "f" and b[1:].isdigit():
                f, j = int(b[1]), int(b[2])
                c = sides[s][2]
                c = c[f-1] if isinstance(c, (list, tuple)) else c * (.55 if f == 1 else .85 + .1 * f)
                a = self.curlaxis[f"{f}.{s}"]
                h = rad(c) / 2
                l = np.array([cos(h), *(a * sin(h))])
                if f == 1 and j == 1 and not isinstance(sides[s][2], (list, tuple)):
                    h = rad(min(sides[s][2], 36) * .95) / 2
                    l = qm(np.array([cos(h), *(self.curlaxis[f"thumb.{s}"] * sin(h))]), l)
            elif b == "uleg":
                f, ab, tw, *_ = sides[s][1]
                clean[name] = qm(G[0], qm(ax(-f), qm(ax(z=sg * ab), ax(y=sg * tw))))
                g = qm(clean[name], self.A[name])
            elif b == "lleg":
                clean[name] = qm(clean[f"uleg.{s}"], ax(sides[s][1][3]))
                g = qm(clean[name], self.A[name])
            elif b == "foot":
                clean[name] = qm(clean[f"lleg.{s}"], ax(-sides[s][1][4]))
                g = qm(clean[name], self.A[name])
            elif b == "toe":
                l = ax(-sides[s][1][5])
            if "raw" in P:
                # recorded movement: whole turns for the body, arms and legs. Collarbones, fingers and eyes stay as written here
                m = P["raw"].get(name)
                if m is not None:
                    clean[name] = m
                    g = qm(qm(m, ax(x=-4, y=sg * 6)), self.A[name]) if b == "hand" else qm(m, self.A[name]) if b in ("uarm", "farm", "uleg", "lleg", "foot") else m
            if g is None:
                g = qm(gp, l)
            G[i] = nrm(g)
            loc[i] = nrm(qm(qi(gp), G[i]))
            pos[i] = (pos[pi_] + rot(gp, self.local[i])) if pi_ >= 0 else self.local[i]
        low = 1e9; feet = {}
        for s in SIDES:
            fi, ti = INDEX[f"foot.{s}"], INDEX[f"toe.{s}"]
            a = min((pos[fi] + rot(G[fi], v))[1] for v in self.sole[s][0][::6])
            b = min((pos[ti] + rot(G[ti], v))[1] for v in self.sole[s][1][::6])
            feet[s] = (min(a, b), pos[fi][2])
            low = min(low, a, b)
        off = np.array([P["ox"], P["oy"] - low * float(P["ground"]), P["oz"]])
        return loc, self.local[0] + off, feet


def recorded(*take, kind="cycle", arms=0., lean=0., head=0., curl=26, flip=False, **how):
    """A loop from a recording (see mocap.py). arms: degrees further from the body, for clothes. lean and head: degrees forward. flip: swaps left and right."""
    import mocap
    T, speed, turns, hips, low = getattr(mocap, kind)(*take, **how); n = len(low)
    if flip and kind != "turning": turns, hips = mocap.mirror(turns), hips * [-1, 1, 1]
    elif flip: turns = mocap.mirror(turns)
    Q = {k: np.array([q_from_m(m) for m in v]) for k, v in turns.items()}
    level = np.degrees(np.arcsin(np.clip(-turns["head"][:, 1, 2], -1, 1))).mean()  # how far the recording looks down on average

    def f(t):
        u = t / T % 1. * n; i = int(u); w = u - i; j = (i + 1) % n; raw = {k: slerp(q[i % n], q[j], w) for k, q in Q.items()}
        for k, d in (("spine", .6), ("chest", 1.), ("neck", .5)):
            raw[k] = qm(ax(lean * d), raw[k])
        raw["head"] = qm(ax(head - level), raw["head"])
        for s, sg in (("L", 1), ("R", -1)):
            for k in ("uarm", "farm", "hand"): raw[f"{k}.{s}"] = qm(ax(lean * .5, 0, sg * arms * (1 if k == "uarm" else .5)), raw[f"{k}.{s}"])
        h = hips[i % n] * (1 - w) + hips[j] * w
        return dict(raw=raw, ox=h[0], oz=h[2], oy=low[i % n] * (1 - w) + low[j] * w, curl=curl)
    f.speed = speed
    return T, True, f


def breathe(t, period=4., **extra):
    b = sin(2 * pi * t / period)
    return dict(cx=.9 * b, clav=.8 * b, dx=-.6 * b, **extra)


def mix(a, b, t):
    out = {}
    for k in {*a, *b}:
        x, y = a.get(k, REST.get(k, 0)), b.get(k, REST.get(k, 0))
        if k in ("arml", "armr"): x, y = a.get(k, a.get("arm", REST["arm"])), b.get(k, b.get("arm", REST["arm"]))
        if k in ("legl", "legr"): x, y = a.get(k, a.get("leg", REST["leg"])), b.get(k, b.get("leg", REST["leg"]))
        if isinstance(x, bool) and isinstance(y, bool): out[k] = y; continue
        if isinstance(x, (tuple, list)) or isinstance(y, (tuple, list)):
            n = max(len(x) if isinstance(x, (tuple, list)) else 1, len(y) if isinstance(y, (tuple, list)) else 1)
            xa = np.resize(x, n) if not isinstance(x, (tuple, list)) else np.pad(x, (0, n-len(x)))
            ya = np.resize(y, n) if not isinstance(y, (tuple, list)) else np.pad(y, (0, n-len(y)))
            out[k] = tuple(xa + (ya - xa) * t)
        else:
            out[k] = x + (y - x) * t
    return out


def smooth(t):
    t = min(max(t, 0), 1)
    return t * t * (3 - 2 * t)


def keys(seq):
    """Blends through (time, pose) pairs."""
    def f(t):
        for (a, pa), (b, pb) in zip(seq, seq[1:]):
            if t <= b:
                return mix(pa, pb, smooth((t - a) / (b - a)))
        return seq[-1][1]
    return f


def add(p, q):
    r = dict(p)
    for k, v in q.items():
        r[k] = r.get(k, 0) + v
    return r
