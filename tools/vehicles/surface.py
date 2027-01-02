"""Smooth car surfaces with clean cut lines. Everything is built for the left half (x >= 0) and mirrored at the end.
Axes: X left, Y up, Z forward, in metres. That is glTF's layout, so nothing is turned on export."""
import json, struct
import numpy as np
import mapbox_earcut as earcut
from scipy.interpolate import PchipInterpolator
from shapely.geometry import Polygon, LineString, Point, box
from shapely import affinity
from shapely.ops import unary_union

# Order matters: game/world/mats.gd looks these up by position.
PARTS = ["paint", "glass", "trim", "rim", "rubber", "dark", "plate", "white", "stripe_red", "stripe_amber", "stripe_silver", "headlight",
         "taillight", "indicator", "buswindow", "busdest", "beacon_a", "beacon_b", "lens", "redlens", "chrome", "gap", "disc", "sign"]
IX = {n: i for i, n in enumerate(PARTS)}


def curve(*pts):
    p = np.array(sorted(pts), float)
    f = PchipInterpolator(p[:, 0], p[:, 1], extrapolate=False)
    return lambda x: f(np.clip(x, p[0, 0], p[-1, 0]))


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Mesh:
    """Loose triangles: positions, normals and a part for each triangle."""
    def __init__(self, p=None, n=None, m=None):
        self.p = np.zeros((0, 3, 3)) if p is None else p
        self.n = np.zeros((0, 3, 3)) if n is None else n
        self.m = np.zeros(0, int) if m is None else m

    def __add__(self, o):
        return Mesh(np.concatenate([self.p, o.p]), np.concatenate([self.n, o.n]), np.concatenate([self.m, o.m]))

    def map(self, f, fn=None):
        return Mesh(f(self.p), (fn or (lambda v: v))(self.n), self.m.copy())

    def move(self, *d):
        return self.map(lambda p: p + np.array(d))

    def turn(self, axis, deg):
        a = np.radians(deg); c, s = np.cos(a), np.sin(a)
        R = {"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis]
        R = np.array(R)
        return self.map(lambda p: p @ R.T, lambda n: n @ R.T)

    def mirror(self):
        k = np.array([-1, 1, 1.])
        return Mesh((self.p * k)[:, ::-1], (self.n * k)[:, ::-1], self.m.copy())

    def half(self):
        """Keeps x >= 0. Used for small parts that sit on the middle line."""
        out = []
        for i in range(len(self.p)):
            P, N = list(self.p[i]), list(self.n[i]); q = []
            for a in range(3):
                b = (a + 1) % 3
                if P[a][0] >= -1e-9: q.append((P[a], N[a]))
                if (P[a][0] > 1e-9) != (P[b][0] > 1e-9) and abs(P[a][0] - P[b][0]) > 1e-9:
                    t = P[a][0] / (P[a][0] - P[b][0])
                    if 1e-9 < t < 1 - 1e-9: q.append((P[a] + (P[b] - P[a]) * t, N[a] + (N[b] - N[a]) * t))
            for k in range(1, len(q) - 1):
                out.append((q[0], q[k], q[k+1], self.m[i]))
        if not out: return Mesh()
        return Mesh(np.array([[v[0] for v in t[:3]] for t in out]), np.array([[v[1] for v in t[:3]] for t in out]), np.array([t[3] for t in out]))


def merge(*ms):
    o = Mesh()
    for m in ms: o = o + m
    return o


def grid_mesh(P, part, flip=False):
    """A smooth sheet from a grid of points [u, v, 3]."""
    du = np.gradient(P, axis=0); dv = np.gradient(P, axis=1)
    N = np.cross(du, dv); N /= np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-9)
    if flip: N = -N
    a, b, c, d = [(slice(None, -1), slice(None, -1)), (slice(1, None), slice(None, -1)), (slice(1, None), slice(1, None)), (slice(None, -1), slice(1, None))]
    f = lambda X, *k: np.stack([X[i].reshape(-1, 3) for i in k], 1)
    k1, k2 = ((a, b, c), (a, c, d)) if not flip else ((a, c, b), (a, d, c))
    p = np.concatenate([f(P, *k1), f(P, *k2)]); n = np.concatenate([f(N, *k1), f(N, *k2)])
    ok = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1) > 1e-9
    return Mesh(p[ok], n[ok], np.full(ok.sum(), IX[part]))


def lines(r, n, half=False):
    """Grid lines from -1 to 1 with more of them in the rounded ends. r is the rounded share."""
    k = 3
    a = 1 - r * (1 - np.tan(np.linspace(0, np.pi / 4, k + 1)))
    mid = np.linspace(0, 1 - r, max(2, n // 2 + 1))
    pos = np.unique(np.round(np.concatenate([mid, a]), 9))
    return pos if half else np.concatenate([-pos[:0:-1], pos])


def shell(shape, size, radii, n=(6, 30, 14), part="paint", bottom=True):
    """A rounded box of the given size whose points go through shape(a, b, c): a 0..1 across, b -1..1 along, c 0..1 up.
    Returns one welded, smooth half."""
    hs = np.array(size) / 2; rr = np.array(radii) / hs
    X, Z, Y = lines(rr[0], n[0], True), lines(rr[2], n[1]), lines(rr[1], n[2])
    def put(a, c, b):
        q = np.stack(np.broadcast_arrays(a, c, b), -1).astype(float)
        lim = 1 - rr
        inner = np.clip(q, -lim, lim); d = (q - inner) / rr
        L = np.linalg.norm(d, axis=-1, keepdims=True)
        q = np.where(L > 1e-9, inner + rr * d / np.maximum(L, 1e-9), q)
        return shape(np.maximum(q[..., 0], 0), q[..., 2], q[..., 1] * .5 + .5)
    one = np.ones
    sheets = [put(one((len(Y), len(Z))), Y[:, None], Z[None]),            # side
              put(X[:, None], one((len(X), len(Z))), Z[None]),            # top
              put(X[:, None], Y[None], one((len(X), len(Y)))),            # front
              put(X[:, None], Y[None], -one((len(X), len(Y))))]           # back
    flips = [False, True, False, True]
    if bottom:
        sheets.append(put(X[:, None], -one((len(X), len(Z))), Z[None])); flips.append(False)
    m = merge(*[grid_mesh(s, part, f) for s, f in zip(sheets, flips)])
    return smooth_normals(m)


def smooth_normals(m, angle=75):
    key = np.round(m.p.reshape(-1, 3) / 1e-5).astype(np.int64)
    _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.reshape(-1)
    fn = np.cross(m.p[:, 1] - m.p[:, 0], m.p[:, 2] - m.p[:, 0])
    acc = np.zeros((inv.max() + 1, 3)); np.add.at(acc, inv, np.repeat(fn, 3, 0))
    edge = np.abs(m.p.reshape(-1, 3)[:, 0]) < 1e-6     # the mirror line stays smooth
    a = acc[inv]; a[edge, 0] = 0
    a /= np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-12)
    m.n = a.reshape(-1, 3, 3)
    return m


# ---- ways to look at the surface in 2D, so that lines can be drawn on it ----
SIDE = (lambda p: p[..., [2, 1]], lambda n: n[:, 0] > .12)
TOP = (lambda p: p[..., [0, 2]], lambda n: n[:, 1] > .25)


def front(z0, reach=.6):
    """Distance around the corner from the middle of the nose, and height."""
    return (lambda p: np.stack([p[..., 0] + np.maximum(0, z0 - p[..., 2]), p[..., 1]], -1)), (lambda n: (n[:, 2] > .02) | (n[:, 0] > .35)), (lambda p: p[..., 2].min(1) > z0 - reach)


def back(z0, reach=.6):
    return (lambda p: np.stack([p[..., 0] + np.maximum(0, p[..., 2] - z0), p[..., 1]], -1)), (lambda n: (n[:, 2] < -.02) | (n[:, 0] > .35)), (lambda p: p[..., 2].max(1) < z0 + reach)


def polys(g):
    return [] if g.is_empty else ([g] if g.geom_type == "Polygon" else [q for h in getattr(g, "geoms", []) for q in polys(h)])


def cut(m, view, region):
    """Splits the surface along the outline of region. Returns (inside, outside)."""
    proj, face, *more = view
    P = proj(m.p); fn = m.n.mean(1)
    lo, hi = P.min(1), P.max(1); x0, y0, x1, y1 = region.bounds
    area = (P[:, 1, 0]-P[:, 0, 0])*(P[:, 2, 1]-P[:, 0, 1]) - (P[:, 1, 1]-P[:, 0, 1])*(P[:, 2, 0]-P[:, 0, 0])
    hit = face(fn) & (hi[:, 0] > x0) & (lo[:, 0] < x1) & (hi[:, 1] > y0) & (lo[:, 1] < y1) & (np.abs(area) > 1e-10)
    for f in more: hit &= f(m.p)
    from shapely import prepare
    prepare(region)
    ins, outs = [], []
    keep = ~hit
    for i in np.where(hit)[0]:
        T = P[i]; t = Polygon(T)
        if not region.intersects(t): keep[i] = True; continue
        if region.contains(t): ins.append((m.p[i], m.n[i], m.m[i])); continue
        a, b = t.intersection(region), t.difference(region)
        if a.area < 1e-9: keep[i] = True; continue
        M = np.linalg.inv(np.stack([T[1] - T[0], T[2] - T[0]], 1)); s = np.sign(area[i])
        for g, out in ((a, ins), (b, outs)):
            for q in polys(g):
                if q.area < 1e-10: continue
                rings = [np.array(q.exterior.coords)[:-1]] + [np.array(h.coords)[:-1] for h in q.interiors]
                V = np.concatenate(rings); ix = earcut.triangulate_float64(V, np.cumsum([len(r) for r in rings]).astype("u4")).reshape(-1, 3)
                B = (V - T[0]) @ M.T; B = np.column_stack([1 - B.sum(1), B])
                vp, vn = B @ m.p[i], B @ m.n[i]
                for tri in ix:
                    c = V[tri]; ar = (c[1]-c[0])[0]*(c[2]-c[0])[1] - (c[1]-c[0])[1]*(c[2]-c[0])[0]
                    if abs(ar) < 1e-11: continue
                    if np.sign(ar) != s: tri = tri[::-1]
                    out.append((vp[tri], vn[tri], m.m[i]))
    mk = lambda l: Mesh(np.array([x[0] for x in l]), np.array([x[1] for x in l]), np.array([x[2] for x in l])) if l else Mesh()
    return mk(ins), Mesh(m.p[keep], m.n[keep], m.m[keep]) + mk(outs)


def edges(m):
    """Open edges of a piece, leaving out the mirror line."""
    key = np.round(m.p.reshape(-1, 3) / 2e-5).astype(np.int64)
    _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.reshape(-1, 3)
    seen = {}
    for i, t in enumerate(inv):
        for a in range(3):
            e = (t[a], t[(a + 1) % 3])
            if (e[1], e[0]) in seen: seen.pop((e[1], e[0]))
            else: seen[e] = (i, a)
    return [(m.p[i, a], m.p[i, (a + 1) % 3]) for i, a in seen.values() if max(m.p[i, a, 0], m.p[i, (a + 1) % 3, 0]) > 1e-5]


def paint(m, view, region, part, push=None, wall=None, drop=False):
    """Gives a region its own material. push moves it in or out (x, y, z) and adds the walls that step leaves."""
    a, b = cut(m, view, region)
    a.m[:] = IX[part]
    if push is not None and len(a.p):
        d = np.array(push, float)
        W = []
        for p, q in edges(a):
            n = np.cross(q - p, d); l = np.linalg.norm(n)
            if l < 1e-9: continue
            n = n / l
            W += [((p, p + d, q + d), (n,) * 3), ((p, q + d, q), (n,) * 3)]
        a = a.move(*d)
        if W:
            w = Mesh(np.array([x[0] for x in W]), np.array([x[1] for x in W]), np.full(len(W), IX[wall or part]))
            fn = np.cross(w.p[:, 1] - w.p[:, 0], w.p[:, 2] - w.p[:, 0]); bad = (fn * w.n[:, 0]).sum(1) < 0
            w.p[bad] = w.p[bad][:, ::-1]
            b = b + w
        if drop: a = Mesh()
    return b + a


def rounded(pts, r=.03):
    """An outline with soft corners."""
    g = Polygon(pts)
    return g.buffer(-r, join_style=2).buffer(r, quad_segs=5) if r else g


def line(pts, w=.007):
    return LineString(pts).buffer(w / 2, cap_style=2, join_style=1, quad_segs=3)


def top_at(m, x, z, r=.09):
    """Height of a surface at a place seen from above."""
    p = m.p.reshape(-1, 3); k = np.hypot(p[:, 0] - x, p[:, 2] - z); k = k < max(r, k.min() + .01)
    return float(p[k, 1].max())


def bar(pts, w):
    return LineString(pts).buffer(w / 2, cap_style=1, join_style=1, quad_segs=3)


def block(c, s, r=.02, part="trim", n=1):
    """A rounded box, whole, for small parts."""
    hs = np.array(s) / 2; r = min(r, hs.min() * .98)
    k = np.sin(np.linspace(0, np.pi / 2, n + 1))
    def axis(h): 
        e = h - r + r * np.tan(np.linspace(0, np.pi / 4, n + 1)); return np.concatenate([-e[::-1], e])
    A = [axis(h) for h in hs]; out = []
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3
        U, V = np.meshgrid(A[u], A[v], indexing="ij")
        for sg in (-1, 1):
            q = np.zeros(U.shape + (3,)); q[..., u] = U; q[..., v] = V; q[..., ax] = sg * hs[ax]
            inner = np.clip(q, -(hs - r), hs - r); d = q - inner; q = inner + r * d / np.maximum(np.linalg.norm(d, axis=-1, keepdims=True), 1e-9)
            out.append(grid_mesh(q, part, sg < 0))
    return smooth_normals(merge(*out)).move(*c)


def lathe(prof, part, n=28, axis="x"):
    """Spins a (distance along the axle, radius) outline. Normals come from the outline."""
    a = np.linspace(0, 2 * np.pi, n + 1); pr = np.array(prof, float)
    P = np.stack([np.broadcast_to(pr[:, None, 0], (len(pr), n + 1)), pr[:, None, 1] * np.cos(a), pr[:, None, 1] * np.sin(a)], -1)
    m = grid_mesh(P, part, False)
    return m


def unweld(m, tol=2e-5):
    """Indexed mesh: one vertex for each position, normal and part."""
    p = m.p.reshape(-1, 3); n = m.n.reshape(-1, 3); n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); t = np.repeat(m.m, 3)
    _, a, inv = np.unique(np.round(p / tol).astype(np.int64), axis=0, return_index=True, return_inverse=True); p = p[a][inv.reshape(-1)]
    k = np.column_stack([inv.reshape(-1), np.round(n * 60).astype(int), t])
    _, a, inv = np.unique(k, axis=0, return_index=True, return_inverse=True)
    f = inv.reshape(-1, 3); q = p[a]
    c = np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]])
    return q, n[a], t[a], f[np.linalg.norm(c, axis=1) > 1e-11]


# ---- a small glTF reader and writer ----
def write(path, nodes, root):
    """nodes: (name, translation, positions, normals, parts, uv or None, triangles). The part number goes in the red vertex colour."""
    bin_ = bytearray(); acc = []; views = []; meshes = []; nd = []
    def add(a, kind, comp, target, norm=False, mm=False):
        while len(bin_) % 4: bin_.append(0)
        views.append(dict(buffer=0, byteOffset=len(bin_), byteLength=a.nbytes, target=target)); bin_.extend(a.tobytes())
        d = dict(bufferView=len(views) - 1, componentType=comp, count=len(a) if kind != "SCALAR" else a.size, type=kind)
        if norm: d["normalized"] = True
        if mm: d["min"] = a.min(0).tolist(); d["max"] = a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    for name, at, p, n, t, uv, f in nodes:
        col = np.zeros((len(p), 4), "u1"); col[:, 0] = t * 8 + 4; col[:, 3] = 255
        at_ = dict(POSITION=add(p.astype("<f4"), "VEC3", 5126, 34962, mm=True), NORMAL=add(n.astype("<f4"), "VEC3", 5126, 34962), COLOR_0=add(col, "VEC4", 5121, 34962, True))
        if uv is not None: at_["TEXCOORD_0"] = add(uv.astype("<f4"), "VEC2", 5126, 34962)
        meshes.append(dict(name=name, primitives=[dict(attributes=at_, indices=add(f.astype("<u4").reshape(-1), "SCALAR", 5125, 34963), material=0)]))
        nd.append(dict(name=name, mesh=len(meshes) - 1, translation=[float(v) for v in at]))
    nd.append(dict(name=root, children=list(range(len(nodes)))))
    j = dict(asset=dict(version="2.0", generator="partners vehicles"), scene=0, scenes=[dict(nodes=[len(nd) - 1])], nodes=nd, meshes=meshes, materials=[dict(name="car")], accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(bin_))])
    js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4); bin_ += b"\0" * (-len(bin_) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(bin_)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(bin_), 0x004E4942) + bytes(bin_))


def read(path):
    """Returns {node name: dict(p, n, t, uv, f)}."""
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); data = b[28 + n:]
    T = {5126: "<f4", 5121: "u1", 5123: "<u2", 5125: "<u4", 5120: "i1", 5122: "<i2"}; C = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4)
    def get(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; d = np.dtype(T[a["componentType"]]); c = C[a["type"]]
        st = v.get("byteStride", d.itemsize * c); off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        r = np.lib.stride_tricks.as_strided(np.frombuffer(data, "u1", st * (a["count"] - 1) + d.itemsize * c, off), (a["count"], d.itemsize * c), (st, 1))
        r = np.frombuffer(r.tobytes(), d).reshape(a["count"], c)
        return r / np.iinfo(d).max if a.get("normalized") and d.kind in "ui" else r
    out = {}
    for k in j["nodes"]:
        if "mesh" not in k: continue
        name = k.get("name") or next((q["name"] for q in j["nodes"] if j["nodes"].index(k) in q.get("children", [])), "mesh")
        P = []
        for pr in j["meshes"][k["mesh"]]["primitives"]:
            a = pr["attributes"]
            P.append(dict(p=get(a["POSITION"]).astype(float), n=get(a["NORMAL"]).astype(float), t=np.round((get(a["COLOR_0"])[:, 0] * 255 - 4) / 8).astype(int), uv=get(a["TEXCOORD_0"]) if "TEXCOORD_0" in a else None, f=get(pr["indices"]).reshape(-1, 3).astype(int)))
        out[name] = P[0]
    return out
