"""Animation clips written as joint angles over time, in degrees, for a body facing +Z.
Walking and running follow published average gait curves (hip, knee, ankle against the gait cycle)."""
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


def curve(keys):
    """A smooth repeating curve through (phase, value) points."""
    k = sorted(keys)
    p = np.array([x[0] for x in k]); v = np.array([x[1] for x in k], float)
    p3 = np.concatenate([p-1, p, p+1]); v3 = np.tile(v, 3)
    m = np.gradient(v3, p3)

    def f(t):
        t %= 1.
        i = np.searchsorted(p3, t, "right") - 1
        h = p3[i+1]-p3[i]; u = (t-p3[i])/h
        return (2*u**3-3*u*u+1)*v3[i] + (u**3-2*u*u+u)*h*m[i] + (-2*u**3+3*u*u)*v3[i+1] + (u**3-u*u)*h*m[i+1]
    return f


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


HIP = curve([(0, 28), (.12, 22), (.3, 4), (.5, -11), (.62, -2), (.75, 20), (.87, 30), (.95, 29)])
KNEE = curve([(0, 5), (.13, 19), (.28, 10), (.4, 6), (.5, 13), (.62, 42), (.73, 61), (.85, 34), (.95, 6)])
ANK = curve([(0, 0), (.07, -6), (.25, 5), (.45, 11), (.55, 0), (.62, -17), (.72, -6), (.85, 1)])
TOE = curve([(0, 8), (.1, 0), (.4, 2), (.55, 24), (.62, 14), (.7, 0), (.9, 6)])
RHIP = curve([(0, 38), (.15, 24), (.38, -14), (.5, 4), (.7, 52), (.85, 50)])
RKNEE = curve([(0, 18), (.14, 42), (.35, 22), (.45, 44), (.65, 104), (.8, 78), (.94, 18)])
RANK = curve([(0, 4), (.15, 20), (.36, -22), (.5, -14), (.75, 2)])


def walk(t, k):
    """k: stride scale, arm swing, chest lean, looseness, elbow bend."""
    L, R = t, t + .5
    s = k["stride"]; w = 2 * pi * t
    leg = lambda p: (HIP(p) * s + 1, 1.5 + k.get("open", 0), k.get("toeout", 5), 3 + KNEE(p) * (.5 + .5 * s), ANK(p), TOE(p))
    arm = lambda p: (-2 + k["swing"] * cos(2*pi*p), k.get("abd", 6), 0, k["elbow"] + k["swing"] * .45 * (1 + cos(2*pi*p)), 8, 0)
    tw = k["loose"]
    return dict(hy=-5 * tw * cos(w), hz=3.5 * tw * sin(w), hx=2, ox=.018 * tw * sin(w),
                sy=5 * tw * cos(w), sz=-2.5 * tw * sin(w), sx=k["lean"] * .5, cy=6 * tw * cos(w), cz=-2 * tw * sin(w), cx=k["lean"] * .5 + 1.2 * cos(2*w),
                dy=-6 * tw * cos(w) * .9, dx=k.get("head", 0) - 1.2 * cos(2*w), dz=1.2 * tw * sin(w),
                legl=leg(L), legr=leg(R), arml=arm(L + .5), armr=arm(R + .5), curl=k.get("curl", 26))


def run(t, k):
    w = 2 * pi * t
    leg = lambda p: (RHIP(p) * k["stride"], 1, 4, RKNEE(p), RANK(p), 12 * max(0, sin(2*pi*(p-.15))))
    arm = lambda p: (-4 + 38 * k["swing"] * cos(2*pi*p), 12, 10, 82 + 14 * cos(2*pi*p), 10, 0)
    air = .05 * abs(sin(w + .9))
    return dict(hy=-8 * cos(w), hz=3 * sin(w), hx=7, oy=air, sy=8 * cos(w), cy=9 * cos(w), sx=6, cx=5, dx=-9, dy=-9 * cos(w),
                legl=leg(t), legr=leg(t + .5), arml=arm(t + .5), armr=arm(t), curl=48)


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
