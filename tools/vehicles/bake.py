"""Unwraps a vehicle with xatlas and bakes soft shading (how much open sky each spot sees) into one small map."""
import numpy as np
import xatlas
from PIL import Image
from embreex import rtcore_scene as rt
from embreex.mesh_construction import TriangleMesh

SIZE = 512


def mirrored(m):
    k = np.array([-1, 1, 1.]); return dict(m, p=m["p"] * k, n=m["n"] * k, f=m["f"][:, ::-1])


def join(ms):
    off = np.cumsum([0] + [len(m["p"]) for m in ms[:-1]])
    o = {k: np.concatenate([m[k] for m in ms]) for k in ("p", "n", "t", "uv")}
    o["f"] = np.concatenate([m["f"] + i for m, i in zip(ms, off)]); return o


def atlas(ms, spots, rays=40):
    """ms: half body, wheel, and sometimes a whole part for the roof. Returns them with uv, and the map."""
    A = xatlas.Atlas()
    for m in ms: A.add_mesh(m["p"].astype("f4"), m["f"].astype("u4"), m["n"].astype("f4"))
    c = xatlas.ChartOptions(); c.max_iterations = 2; c.normal_deviation_weight = 1.; c.max_cost = 4.
    k = xatlas.PackOptions(); k.resolution = SIZE - 8; k.padding = 2; k.bilinear = True; k.create_image = False
    A.generate(c, k)
    W, H = A.width, A.height; out = []
    for i, m in enumerate(ms):
        v, f, uv = A[i]
        out.append(dict(p=m["p"][v], n=m["n"][v], t=m["t"][v], uv=uv * [W, H] / max(W, H, SIZE), f=f.astype(int)))
    h, w, *x = out
    drop = lambda m, at: dict(m, p=m["p"] + np.array(at))
    solid = join([h, mirrored(h)] + x + [drop(w, at) for at in spots.values()])
    g = np.array([[-9, 0, -12], [9, 0, -12], [9, 0, 12], [-9, 0, 12.]]); solid = dict(solid, p=np.concatenate([solid["p"], g]), f=np.concatenate([solid["f"], np.array([[0, 2, 1], [0, 3, 2]]) + len(solid["p"])]))
    img = np.zeros((SIZE, SIZE)); cov = np.zeros((SIZE, SIZE), bool)
    rng = np.random.default_rng(1)
    u = rng.random((rays, 2)); d = np.stack([np.sqrt(u[:, 0]) * np.cos(2 * np.pi * u[:, 1]), np.sqrt(u[:, 0]) * np.sin(2 * np.pi * u[:, 1]), np.sqrt(1 - u[:, 0])], 1)
    for m, scene in [(h, solid), (w, w)] + [(q, solid) for q in x]:
        S = rt.EmbreeScene(); TriangleMesh(S, scene["p"].astype("f4")[scene["f"]])
        P, N, px = texels(m)
        T = np.cross(N, np.where(np.abs(N[:, :1]) > .8, [[0, 1., 0]], [[1., 0, 0]])); T /= np.linalg.norm(T, axis=1, keepdims=True); Bt = np.cross(N, T)
        hitc = np.zeros(len(P))
        for q in d:
            D = T * q[0] + Bt * q[1] + N * q[2]
            r = S.run((P + N * .004).astype("f4"), D.astype("f4"), query="DISTANCE")
            hitc += np.clip(1 - r / 1.1, 0, 1) ** .5 if r.dtype.kind == "f" else r >= 0
        img[px[:, 1], px[:, 0]] = 1 - hitc / rays; cov[px[:, 1], px[:, 0]] = True
    # spread the edges so that filtering never picks up an empty pixel
    for _ in range(6):
        s = np.zeros_like(img); c_ = np.zeros_like(img)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                s += np.roll(img * cov, (dy, dx), (0, 1)); c_ += np.roll(cov, (dy, dx), (0, 1))
        new = (~cov) & (c_ > 0); img[new] = s[new] / c_[new]; cov |= new
    img[~cov] = 1
    return out, Image.fromarray((np.clip(img, 0, 1) * 255).astype("u1"))


def texels(m):
    """A surface point for every pixel the mesh covers."""
    U = m["uv"] * SIZE; P, N, X = [], [], []
    for t in m["f"]:
        a, b, c = U[t]; lo = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1; hi = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1
        lo = np.maximum(lo, 0); hi = np.minimum(hi, SIZE - 1)
        x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1)); x = x.ravel(); y = y.ravel()
        d = (b[0]-a[0])*(c[1]-a[1]) - (c[0]-a[0])*(b[1]-a[1])
        if abs(d) < 1e-9: continue
        px, py = x + .5 - a[0], y + .5 - a[1]
        u = (px*(c[1]-a[1]) - (c[0]-a[0])*py) / d; v = ((b[0]-a[0])*py - px*(b[1]-a[1])) / d
        e = .02 + .5 / max(1., abs(d) ** .5); k = (u > -e) & (v > -e) & (u + v < 1 + e)
        if not k.any(): continue
        B = np.clip(np.stack([1 - u[k] - v[k], u[k], v[k]], 1), 0, 1); B /= B.sum(1, keepdims=True)
        P.append(B @ m["p"][t]); N.append(B @ m["n"][t]); X.append(np.stack([x[k], y[k]], 1))
    N = np.concatenate(N); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    return np.concatenate(P), N, np.concatenate(X)
