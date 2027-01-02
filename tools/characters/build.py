"""Builds every character as a GLB in game/assets/characters/.
Run: MH_DATA=<ara3d-data>/assets python3 build.py [name ...]"""
import os, sys, tempfile
import numpy as np
from PIL import Image, ImageFilter
import mh
from mh import *
from glb import Glb
from anim import Rig, FPS
from clips import clips

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/characters")
TMP = tempfile.mkdtemp()
tex = lambda n: Image.open(DATA + "textures/" + n)
E = "expression/units/caucasian/"
MORPHS = {
    "open": {E + "mouth-open": .75}, "wide": {E + "mouth-open": .3, E + "mouth-retraction": .6}, "round": {E + "mouth-open": .35, E + "mouth-pursing": .8},
    "closed": {E + "mouth-compression": .8}, "smile": {E + "mouth-corner-puller": .9}, "sad": {E + "mouth-depression": .7},
    "blink": {E + "eye-left-closure": 1., E + "eye-right-closure": 1.}, "squint": {E + "eye-left-slit": .7, E + "eye-right-slit": .7},
    "brow_up": {E + "eyebrows-left-up": .9, E + "eyebrows-right-up": .9}, "brow_down": {E + "eyebrows-left-down": .9, E + "eyebrows-right-down": .9},
    "worry": {E + "eyebrows-left-inner-up": 1., E + "eyebrows-right-inner-up": 1.}}


def split(faces, fuvs, uvs):
    """One vertex for each (position, uv) pair, and quads to triangles."""
    k = np.stack([faces.reshape(-1), fuvs.reshape(-1)], 1)
    u, inv = np.unique(k, axis=0, return_inverse=True)
    q = inv.reshape(-1, 4)
    t = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    uv = uvs[u[:, 1]].copy(); uv[:, 1] = 1 - uv[:, 1]
    return u[:, 0], uv, t


def normals(p, faces):
    n = np.zeros_like(p)
    a = np.cross(p[faces[:, 2]] - p[faces[:, 0]], p[faces[:, 3]] - p[faces[:, 1]])
    for c in range(4):
        np.add.at(n, faces[:, c], a)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def raster(uv, tris, vals, size):
    """Paints per-vertex values into the texture, so colour can depend on where on the body a pixel is."""
    out = np.full((size, size, vals.shape[1]), np.nan)
    P = uv * size
    for t in tris:
        a, b, c = P[t]
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1; x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, size - 1), min(y1, size - 1)
        if x1 < x0 or y1 < y0:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
        d = (b[0]-a[0])*(c[1]-a[1]) - (c[0]-a[0])*(b[1]-a[1])
        if abs(d) < 1e-9:
            continue
        u = ((X-a[0])*(c[1]-a[1]) - (c[0]-a[0])*(Y-a[1])) / d
        v = ((b[0]-a[0])*(Y-a[1]) - (X-a[0])*(b[1]-a[1])) / d
        m = (u > -.12) & (v > -.12) & (u + v < 1.12)
        o = vals[t[0]] * (1-u-v)[..., None] + vals[t[1]] * u[..., None] + vals[t[2]] * v[..., None]
        sub = out[y0:y1+1, x0:x1+1]
        sub[m] = o[m]
    return out


def spread(a, ok, steps=8):
    """Grows painted pixels outwards, so that filtering never picks up an empty one."""
    a = a.copy(); ok = ok.copy(); a[~ok] = 0
    for _ in range(steps):
        t = np.zeros_like(a); c = np.zeros(ok.shape)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                t += np.roll(a, (dy, dx), (0, 1)); c += np.roll(ok, (dy, dx), (0, 1))
        new = (~ok) & (c > 0); a[new] = (t[new].T / c[new]).T; ok |= new
    return a, ok


def shade(part, solid, size, rays=36, reach=.22):
    """How open each spot is: soft shadow under the chin, in the collar, the armpits and the folds."""
    from embreex import rtcore_scene as rt
    from embreex.mesh_construction import TriangleMesh
    z = 512
    m = raster(part["uv"], part["tri"], np.concatenate([part["pos"], part["nrm"]], 1), z); ok = ~np.isnan(m[..., 0])
    P, N = m[ok][:, :3], m[ok][:, 3:]; N = N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    S = rt.EmbreeScene(); off = 0; V = []; F = []
    for q in solid:
        V.append(q["pos"]); F.append(q["tri"] + off); off += len(q["pos"])
    TriangleMesh(S, np.concatenate(V).astype("f4")[np.concatenate(F)])
    T = np.cross(N, np.where(np.abs(N[:, :1]) > .8, [[0, 1., 0]], [[1., 0, 0]])); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); B = np.cross(N, T)
    hit = np.zeros(len(P))
    for a, b in np.random.default_rng(3).random((rays, 2)):
        r, t = np.sqrt(a), 2 * np.pi * b
        D = T * r * np.cos(t) + B * r * np.sin(t) + N * np.sqrt(1 - a)
        d = S.run((P + N * .006).astype("f4"), D.astype("f4"), query="DISTANCE")
        hit += np.clip(1 - d / reach, 0, 1) ** .6
    o = np.zeros((z, z)); o[ok] = 1 - hit / rays
    o, k = spread(o, ok); o[~k] = 1
    im = Image.fromarray((np.clip(o, 0, 1) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(1)).resize((size, size), Image.BICUBIC)
    return np.asarray(im) / 255.


def scalp(part, hair, size, colour):
    """Tints the skin under and just outside the hair, so the hairline fades in instead of starting with an edge."""
    from scipy.spatial import cKDTree
    z = 512
    m = raster(part["uv"], part["tri"], part["pos"], z); ok = ~np.isnan(m[..., 0]); d = np.ones((z, z))
    tri = hair["pos"][hair["tri"]]; g = [(i / 5, j / 5, 1 - (i + j) / 5) for i in range(6) for j in range(6 - i)]
    pts = np.concatenate([tri[:, 0] * i + tri[:, 1] * j + tri[:, 2] * k for i, j, k in g])
    d[ok] = cKDTree(pts).query(m[ok], distance_upper_bound=.1)[0].clip(0, 1)
    im = lambda a: np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype("u1")).resize((size, size), Image.BICUBIC)) / 255.
    k = im(np.clip(1 - (d - .001) / .009, 0, 1) ** 1.5 * ok)
    return np.clip(k * .62 * (.9 + .1 * noise(size, 2, 11)), 0, 1), hexc(colour) * .8, im(np.clip(1 - (d - .008) / .03, 0, 1) * ok)


def bump(a, strength=1.5):
    """A normal map from the light and dark of a picture."""
    g = a[..., :3].mean(2); dy, dx = np.gradient(g); n = np.stack([-dx * strength * 8, dy * strength * 8, np.ones_like(g)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5


def noise(size, cell, seed=0):
    r = np.random.default_rng(seed)
    g = Image.fromarray((r.random((size // cell + 2,) * 2) * 255).astype("u1")).resize((size, size), Image.BICUBIC)
    return np.asarray(g) / 255.


def arr(im, size=None):
    im = im.convert("RGB")
    if size:
        im = im.resize((size, size), Image.LANCZOS)
    return np.asarray(im).astype(float) / 255


def save(a, name, q=92):
    p = f"{TMP}/{name}"
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype("u1"))
    im.save(p, quality=q)
    return p


def hexc(h):
    return np.array([int(h[i:i+2], 16) for i in (1, 3, 5)]) / 255


class Person:
    def __init__(self, spec):
        self.s = spec
        self.p = human(**spec["body"])
        self.rig = Rig(self.p)
        self.morph = {k: self.p + sum(w * target(t) for t, w in d.items()) for k, d in MORPHS.items()} if spec.get("face") else {}
        self.hide = np.zeros(len(POS0), bool)

    def m(self, p):
        q = p * .1
        q[:, 1] -= self.rig.floor
        return q

    def pack(self, kind, id_, grow=0.):
        pk = load(item(kind, id_)["file"]) if kind != "eyeMesh" else load(CATALOG["eyeMesh"])
        m, a = pk
        v = fit(pk, self.p)
        F = a["faceVerts"].reshape(-1, 4)
        fuv = a["faceUVs"].reshape(-1, 4)
        if kind == "eyeMesh":
            # drop the clear cornea shell, which would cover the iris
            c = a["uvs"].reshape(-1, 2)[fuv].mean(1); keep = ~((c[:, 0] > .86) & (c[:, 1] < .14))
            F, fuv = F[keep], fuv[keep]
        if grow:
            n = normals(v, F)
            v = v + n * (grow(v) if callable(grow) else grow)
        self.hide[a["deleteVerts"]] = True
        vi, uv, t = split(F, fuv, a["uvs"].reshape(-1, 2))
        morphs = None
        N = normals(v, F)
        if self.morph and kind in ("eyebrows", "eyelashes", "teeth", "tongue_", "eyeMesh"):
            morphs = []
            for mp in self.morph.values():
                w = fit(pk, mp)
                morphs.append(((w - fit(pk, self.p))[vi] * .1, (normals(w, F) - N)[vi]))
        return dict(pos=self.m(v)[vi], nrm=N[vi], uv=uv, tri=t, w=fit_weights(pk)[vi], morphs=morphs)

    def body(self):
        keep = ~self.hide[FACES].all(1)
        F = FACES[keep]
        N = normals(self.p, FACES)
        vi, uv, t = split(F, FUVS[keep], UVS)
        morphs = [((mp - self.p)[vi] * .1, (normals(mp, FACES) - N)[vi]) for mp in self.morph.values()] or None
        return dict(pos=self.m(self.p.copy())[vi], nrm=N[vi], uv=uv, tri=t, w=WEIGHTS[vi], morphs=morphs)


def skin_texture(P, body, spec, size=1024, hair=None, ao=None):
    a = arr(tex(spec["skin"]), size)
    a = a * np.array(spec.get("tone", (1, 1, 1)))
    pm = raster(body["uv"], body["tri"], body["pos"], size)
    ok = ~np.isnan(pm[..., 0])
    x, y, z = [np.nan_to_num(pm[..., i]) for i in range(3)]
    J = P.rig.J; hd = J[INDEX["head"]]; eye = J[INDEX["eye.L"]]
    fine = noise(size, 2, 3); mid = noise(size, 9, 4)
    if spec.get("stubble"):
        low = np.clip((eye[1] - .062 - y) / .02, 0, 1) * np.clip((y - (hd[1] - .055)) / .03, 0, 1) * np.clip((z - hd[2] - .005) / .03, 0, 1)
        mouth = np.exp(-((y - (eye[1] - .072)) / .0065) ** 2 - (x / .024) ** 2) * (z > hd[2] + .06)
        k = spec["stubble"] * low * (1 - mouth) * (.45 + .55 * fine) * ok
        a = a * (1 - k[..., None]) + hexc("#3a2c26") * k[..., None]
    a *= (.97 + .06 * mid)[..., None]
    # dirt and tiredness under the eyes
    bag = np.exp(-((y - eye[1] + .016) / .007) ** 2 - ((np.abs(x) - eye[0]) / .014) ** 2) * (z > hd[2] + .04)
    a *= 1 - .1 * bag[..., None] * np.array([.6, 1, .8])
    # blood shows through at the cheeks, the nose, the ears and the lips
    face = (z > hd[2] + .03) * ok
    flush = np.exp(-((y - eye[1] + .04) / .018) ** 2 - ((np.abs(x) - .042) / .018) ** 2) * face * .5 + np.exp(-((y - eye[1] + .036) / .012) ** 2 - (x / .013) ** 2) * (z > hd[2] + .08) * .5
    flush += (np.abs(x) > .068) * np.exp(-((y - eye[1] + .015) / .03) ** 2) * ok * .45
    dark = spec.get("tone", (1, 1, 1))[0] * a[ok].mean()
    a *= 1 + flush[..., None] * np.array([.05, -.16, -.15]) * np.clip(dark * 2, .3, 1)
    if hair is not None:
        k, c, near_ = scalp(body, hair, size, spec["hairc"])
        # the source pictures are pale along the hairline, so borrow the colour of the forehead
        fore = a[ok & (np.abs(x) < .03) & (np.abs(y - eye[1] - .03) < .008) & (z > hd[2] + .05)].mean(0); near_ = (near_ * .75 * (y > eye[1] - .05))[..., None]
        a = a * (1 - near_) + fore * (.95 + .1 * mid)[..., None] * near_; a = a * (1 - k[..., None] * np.array([.74, .73, .72])) + c * .12 * k[..., None]
    if ao is not None:
        a *= np.clip(ao, .25, 1)[..., None] ** np.array([.75, 1.05, 1.1])
    return a


def stars(x, y, pts, r):
    m = np.zeros_like(x)
    for cx, cy, s in pts:
        dx, dy = (x - cx) / (r * s), (y - cy) / (r * s)
        d = np.sqrt(dx**2 + dy**2); an = np.arctan2(dx, dy)
        m = np.maximum(m, (d < .55 + .45 * np.cos(4 * an)) * 1.)
    return m


def cloth(P, part, spec, size=1024, ao=None):
    """Recolours plain grey cloth by where it sits on the body, then adds panels, bands, seams and wear."""
    base = arr(tex(spec["tex"]), size).mean(2)
    base = base / np.median(base[base > .3]) if (base > .3).any() else base
    blur = np.asarray(Image.fromarray((np.clip(base / 1.6, 0, 1) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(9))) / 255. * 1.6
    vals = np.concatenate([part["pos"], part["w"]], 1)
    pm = raster(part["uv"], part["tri"], vals, size)
    ok = ~np.isnan(pm[..., 0]); pm = np.nan_to_num(pm)
    x, y, z = pm[..., 0], pm[..., 1], pm[..., 2]
    W = pm[..., 3:]
    J = P.rig.J
    legs = sum(W[..., INDEX[f"{b}.{s}"]] for b in ("uleg", "lleg", "foot") for s in SIDES)
    waist = J[INDEX["hips"]][1]
    top = (y > waist - spec.get("hem", .02)) & (legs < .8)
    top |= sum(W[..., INDEX[f"{b}.{s}"]] for b in ("uarm", "farm", "hand", "clav") for s in SIDES) > .3
    grain = noise(size, 2, 7); blot = noise(size, 40, 8) * .6 + noise(size, 12, 9) * .4
    col = np.where(top[..., None], hexc(spec["top"]), hexc(spec["legs"]))
    weave = .9 + .12 * grain + .16 * (blot - .5)
    sh = np.clip(.3 + .7 * blur + .25 * (base - blur), .25, 1.4)
    rough = np.where(top, .72, .85)
    sg = np.sign(x)
    ua = np.linalg.norm(pm[..., :3] - np.where(sg[..., None] > 0, J[INDEX["uarm.L"]], J[INDEX["uarm.R"]]), axis=-1)
    armw = sum(W[..., INDEX[f"{b}.{s}"]] for b in ("uarm", "farm") for s in SIDES)
    # how far out along the arm, so that seams follow the sleeve and not the triangles
    out_ = np.zeros_like(x)
    for sd, side in ((1, "L"), (-1, "R")):
        o = J[INDEX[f"uarm.{side}"]]; d = np.array([sd, -.12 * 1, 0.]); out_ = np.where(sg * sd > 0, (pm[..., :3] - o) @ d, out_)
    chest = J[INDEX["chest"]][1]; neck = J[INDEX["neck"]][1]
    near = lambda d, r: np.clip(.5 + (r - np.abs(d)) / .0022, 0, 1)
    def put(mask, c, r=None, k=1.):
        nonlocal col, rough
        mask = mask * k
        col = col * (1 - mask[..., None]) + (hexc(c) if isinstance(c, str) else c) * mask[..., None]
        if r is not None:
            rough = rough * (1 - mask) + r * mask
    for it in spec["paint"]:
        kind = it[0]
        if kind == "yoke":
            put(top & (y > neck - it[2]) & (armw < .9), it[1]); put(top * near(y - (neck - it[2]), .003) * (armw < .9), "#111315")
        elif kind == "band":
            put(top * near(y - chest - it[2], it[3]) * (armw < .25), it[1], .25)
            put(top * near(np.abs(y - chest - it[2]) - it[3] - .005, .004) * (armw < .25), it[4])
        elif kind == "cuff":
            put(top * near(ua - it[2], it[3]) * (armw > .5), it[1], .25)
        elif kind == "sleeve":
            on = np.clip((out_ + .012) / .0025, 0, 1) * (armw > .1); put(top * on, it[1]); put(top * near(out_ + .012, .0022) * (armw > .1), it[2] if len(it) > 2 else "#0d121b")
        elif kind == "seam":
            put(top * near(out_ + .012, .0016) * (armw > .1), it[1]); put(top * near(out_ + .018, .0007) * (armw > .1) * (np.sin(y * 1500) > 0), it[2])
        elif kind == "pocket":
            cx, cy, w, h = it[2]; fx, fy = np.abs(np.abs(x) - cx), y - cy - chest; fr = (z > J[INDEX["chest"]][2]) * top * (armw < .4)
            edge = np.maximum(fx - w, np.abs(fy) - h); put(near(edge, .0018) * fr, it[1]); put(near(edge + .005, .0006) * fr, "#6b7076", k=.6)
            put(near(fy - h * .45, .0016) * (fx < w) * fr, it[1])
        elif kind == "elbow":
            put(top * np.clip((.055 - np.abs(ua - it[2])) / .004, 0, 1) * (armw > .5), it[1])
        elif kind == "belt":
            put(near(y - waist + .03, .016) * (armw < .2), it[1], .4); put(near(y - waist + .03, .012) * near(x, .02) * (z > J[INDEX["hips"]][2]) * (armw < .2), "#8d9193", .3)
        elif kind == "zip":
            put(top * near(x, .005) * (z > J[INDEX["chest"]][2]) * (armw < .2), it[1], .35)
        elif kind == "patch":
            cx, cy = it[2]
            put(near(x - cx, it[3]) * near(y - cy - chest, it[4]) * (z > J[INDEX["chest"]][2]) * top * (armw < .4), it[1], .6)
        elif kind == "stars":
            cx, cy = it[2]
            put((stars(x, y - chest, [(cx - .012, cy + .006, 1.), (cx + .014, cy - .008, .7)], .013) > 0) & (z > J[INDEX["chest"]][2]) & top, it[1], .5)
        elif kind == "side":
            put((~top) & (np.abs(z - J[INDEX["hips"]][2] - .005) < .012) & (np.abs(x) > .1), it[1], .4)
        elif kind == "knee":
            ky = J[INDEX["lleg.L"]][1]
            put((~top) & (np.abs(y - ky) < .075) & (z > J[INDEX["lleg.L"]][2]), it[1], .8)
    wear = np.clip((base - blur) * 3, 0, 1) * .12
    out = col * (weave * sh)[..., None]
    out = out * (1 - wear[..., None]) + wear[..., None] * (out * 1.5 + .05)
    wet = np.clip((.14 - y) / .14, 0, 1)
    out *= (1 - .45 * wet)[..., None]
    if ao is not None:
        out *= (np.clip(ao, .2, 1) ** 1.15)[..., None]
    out, k = spread(out, ok); out[~k] = hexc(spec["top"]) * .7
    return out, rough


def dyed(path, colour, contrast=1.):
    im = tex(path).convert("RGBA")
    a = np.asarray(im).astype(float) / 255
    g = a[..., :3].mean(2); g = g / max(np.percentile(g[a[..., 3] > .5], 90), .01)
    o = hexc(colour) * (.25 + .95 * np.clip(g, 0, 1.25) ** contrast)[..., None]
    return np.concatenate([o, a[..., 3:]], 2)


def atlas_bits(eye, brow, lash, teeth, browc):
    """Eyes, brows, lashes and teeth share one texture."""
    A = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0)); rects = {}
    for k, (n, box, c) in dict(eyes=(eye, (0, 0, 512), None), eyebrows=(brow, (512, 0, 512), browc), eyelashes=(lash, (0, 512, 512), "#1a1412"), teeth=(teeth, (512, 512, 512), None)).items():
        im = tex(n).convert("RGBA")
        if c:
            q = dyed(n, c)
            if k == "eyebrows": q[..., :3] = q[..., :3] * .7 + hexc(c) * .75; q[..., 3] = np.clip(q[..., 3] * 1.35, 0, 1)
            im = Image.fromarray((np.clip(q, 0, 1) * 255).astype("u1"), "RGBA")
        im = im.resize((box[2],) * 2, Image.LANCZOS)
        if k == "eyes":
            im = Image.fromarray(np.clip(np.asarray(im).astype(float) * ([1.02, 1.14, 1.18, 1] if eye == "eyes_brown.png" else [1.15, 1.15, 1.12, 1]), 0, 255).astype("u1"), "RGBA"); im.putalpha(255)
        A.paste(im, box[:2]); rects[k] = (box[0] / 1024, box[1] / 1024, box[2] / 1024)
    p = f"{TMP}/bits.png"; A.save(p)
    return p, rects


def merge(parts):
    o = {k: np.concatenate([p[k] for p in parts]) for k in ("pos", "nrm", "uv", "w")}
    off = np.cumsum([0] + [len(p["pos"]) for p in parts[:-1]])
    o["tri"] = np.concatenate([p["tri"] + k for p, k in zip(parts, off)])
    o["morphs"] = None
    if parts[0]["morphs"]:
        for p in parts:  # clothes and hair stay still while the face moves
            p["morphs"] = p["morphs"] or [(np.zeros_like(p["pos"]), np.zeros_like(p["pos"]))] * len(parts[0]["morphs"])
        o["morphs"] = [(np.concatenate([p["morphs"][i][0] for p in parts]), np.concatenate([p["morphs"][i][1] for p in parts])) for i in range(len(parts[0]["morphs"]))]
    return o


MOVING = ("walk", "run", "sprint")


def write(P, name, groups, style, face=False):
    g = Glb()
    J = P.rig
    n0 = len(g.j["nodes"])
    for i, (bn, par, _) in enumerate(BONES):
        g.node(name=bn.replace(".", "_"), translation=J.local[i].tolist())
    for i, par in enumerate(PARENT):
        if par >= 0:
            g.j["nodes"][par].setdefault("children", []).append(i)
    ibm = np.tile(np.eye(4), (len(BONES), 1, 1)); ibm[:, 3, :3] = -J.J
    g.j["skins"].append(dict(joints=list(range(len(BONES))), inverseBindMatrices=g.acc(ibm.astype("<f4").reshape(-1, 16), "MAT4"), skeleton=0))
    kids = [0]; total = 0
    for gname, prims in groups:
        ps = []
        for part, mat in prims:
            ps.append(g.prim(part["pos"], part["nrm"], part["uv"], part["tri"], g.material(**mat), part["w"], part["morphs"])); total += len(part["tri"])
        mesh = dict(name=gname, primitives=ps)
        if prims[0][0]["morphs"]:
            mesh["weights"] = [0.] * len(MORPHS); mesh["extras"] = dict(targetNames=list(MORPHS))
        g.j["meshes"].append(mesh)
        kids.append(g.node(name=gname, mesh=len(g.j["meshes"]) - 1, skin=0))
    root = g.node(name=name, children=kids)
    g.j["scenes"][0]["nodes"] = [root]
    info = {}
    for cn, (T, loop, f) in clips(style, name).items():
        fps = 48 if cn in MOVING else FPS
        N = max(2, int(round(T * fps)) + 1)
        ts = np.linspace(0, T, N); R = np.zeros((N, len(BONES), 4)); H = np.zeros((N, 3))
        for k, t in enumerate(ts):
            R[k], H[k], _ = J.solve(f(t))
        for k in range(1, N):
            flip = (R[k] * R[k-1]).sum(1) < 0
            R[k][flip] *= -1
        if cn in MOVING:
            # ground speed in metres, for PACE in actor.gd: the recorded person's, scaled to this one's legs. Measured under the toes it comes out 3% lower
            info[cn] = .97 * f.speed * sum(np.linalg.norm(J.local[INDEX[q]]) for q in ("lleg.L", "foot.L"))
        tacc = g.acc(ts.astype("<f4"), "SCALAR", bounds=True)
        an = dict(name=cn + ("-loop" if loop else ""), samplers=[], channels=[])
        def chan(node, path, data, kind):
            an["samplers"].append(dict(input=tacc, output=g.acc(data.astype("<f4"), kind), interpolation="LINEAR"))
            an["channels"].append(dict(sampler=len(an["samplers"]) - 1, target=dict(node=node, path=path)))
        chan(0, "translation", H, "VEC3")
        for i in range(len(BONES)):
            r = R[:, i][:, [1, 2, 3, 0]]
            if np.abs(r - r[0]).max() < 1e-5:
                r = r[:1]
                an["samplers"].append(dict(input=g.acc(ts[:1].astype("<f4"), "SCALAR", bounds=True), output=g.acc(r.astype("<f4"), "VEC4"), interpolation="LINEAR"))
                an["channels"].append(dict(sampler=len(an["samplers"]) - 1, target=dict(node=i, path="rotation")))
            else:
                chan(i, "rotation", r, "VEC4")
        g.j["animations"].append(an)
    os.makedirs(OUT, exist_ok=True)
    g.save(f"{OUT}/{name}.glb")
    if style == "npc":
        # city people are never seen as close as the brothers, so gltfpack (meshoptimizer) thins them out
        import subprocess
        subprocess.run([os.environ.get("GLTFPACK", "gltfpack"), "-i", f"{OUT}/{name}.glb", "-o", f"{TMP}/{name}.glb", "-noq", "-kn", "-km", "-ke", "-af", "0", "-ac", "-si", f"{min(1., (20000 if face else 12000) / total):.3f}", "-se", "0.004"], check=True, stdout=subprocess.DEVNULL)
        import shutil; shutil.copy(f"{TMP}/{name}.glb", f"{OUT}/{name}.glb")
    print(name, "triangles", total, "height %.2f" % (P.p[:13380, 1].max() * .1 - J.floor), {k: round(v, 2) for k, v in info.items()}, "%.1f MB" % (os.path.getsize(f"{OUT}/{name}.glb") / 1e6))


def hero(name, s):
    P = Person(s)
    fit_ = P.pack("outfits", s["outfit"], s.get("grow", 0))
    shoes = P.pack("shoes", s["shoes"])
    body = P.body()
    bits, rect = atlas_bits(s["eyes"], item("eyebrows", s["brows"])["material"]["diffuse"], "eyelashes_eyelashes01.png", "teeth_teeth_base.png", s["hairc"])
    parts = []
    for k, (kind, id_) in dict(eyes=("eyeMesh", 0), eyebrows=("eyebrows", s["brows"]), eyelashes=("eyelashes", "eyelashes01"), teeth=("teeth", "teeth_base")).items():
        q = P.pack(kind, id_); u, v, z = rect[k]; q["uv"] = np.clip(q["uv"], 0, 1) * z + [u, v]; parts.append(q)
    hair = P.pack("hair", s["hair"])
    solid = [body, fit_, shoes, hair]
    skin = save(skin_texture(P, body, s, 1024, hair, shade(body, solid, 1024)), "skin.jpg", 95)
    c, r = cloth(P, fit_, s["cloth"], 2048, shade(fit_, solid, 2048))
    ct = save(c, "cloth.jpg")
    hm = item("hair", s["hair"])["material"]; om = item("outfits", s["outfit"])["material"]; sm = item("shoes", s["shoes"])["material"]
    hc = dyed(hm.get("dye", hm["diffuse"]), s["hairc"], 1.15); hs_ = shade(hair, [hair, body], hc.shape[0], reach=.05)
    hc[..., :3] *= (.45 + .6 * hs_)[..., None]; ht = save(hc, "hair.png"); hn = save(bump(hc), "hair_n.jpg", 94)
    st = save(arr(tex(sm["diffuse"]), 512) * np.array(s.get("shoetone", (1, 1, 1))), "shoes.jpg")
    norm = lambda m: save(arr(tex(m["normal"]), 1024), m["normal"].rsplit(".", 1)[0] + ".jpg", 94) if m.get("normal") else None
    write(P, name, [("Face", [(body, dict(name="skin", tex=skin, rough=.55)), (merge(parts), dict(name="bits", tex=bits, rough=.25, mask=True, double=True, cutoff=.35))]),
                    ("Clothes", [(fit_, dict(name="cloth", tex=ct, normal=norm(om), rough=.75, double=True)), (shoes, dict(name="shoes", tex=st, normal=norm(sm), rough=.45)),
                                 (hair, dict(name="hair", tex=ht, normal=hn, rough=.62, mask=True, double=True, cutoff=.4))])], name)


def extra(name, s):
    """City people: one texture and one draw call each. With face=True they can also speak, and get a sharper picture."""
    P = Person(s)
    size = 2048 if s.get("face") and not s.get("small") else 1024; h = size // 2; q_ = size // 4
    fit_ = P.pack("outfits", s["outfit"], s.get("grow", 0)); shoes = P.pack("shoes", s["shoes"])
    body = P.body()
    hair = P.pack("hair", s["hair"]); brow = P.pack("eyebrows", s["brows"]); eye = P.pack("eyeMesh", 0)
    hm = item("hair", s["hair"])["material"]; sm = item("shoes", s["shoes"])["material"]
    A = Image.new("RGBA", (size, size))
    def put(a, x, y, z):
        im = Image.fromarray((np.clip(a, 0, 1) * 255).astype("u1")).convert("RGBA").resize((z, z), Image.LANCZOS); A.paste(im, (x, y))
        return x / size, y / size, z / size
    solid = [body, fit_, shoes, hair]
    c, _ = cloth(P, fit_, s["cloth"], 1024, shade(fit_, solid, 1024))
    R = [put(skin_texture(P, body, s, 1024, hair, shade(body, solid, 1024)), 0, 0, h), put(c, h, 0, h), put(dyed(hm.get("dye", hm["diffuse"]), s["hairc"], 1.3), 0, h, h),
         put(arr(tex(sm["diffuse"]), q_), h, h, q_), put(dyed(item("eyebrows", s["brows"])["material"]["diffuse"], s["hairc"]), h + q_, h, q_), put(arr(tex(s["eyes"]), q_), h, h + q_, q_)]
    parts = [body, fit_, hair, shoes, brow, eye]
    if s.get("face"):
        parts += [P.pack("teeth", "teeth_base"), P.pack("eyelashes", "eyelashes01")]
        R += [put(arr(tex("teeth_teeth_base.png"), q_ // 2), h + q_, h + q_, q_ // 2), put(dyed("eyelashes_eyelashes01.png", "#1a1412"), h + q_ + q_ // 2, h + q_, q_ // 2)]
    for q, (u, v, z) in zip(parts, R):
        q["uv"] = np.clip(q["uv"], 0, 1) * z + [u, v]
    p = f"{TMP}/{name}.png"; A.save(p)
    # one normal map for the same layout: the clothes' own folds, and strands for the hair
    Nn = Image.new("RGB", (1024, 1024), (128, 128, 255)); om = item("outfits", s["outfit"])["material"]
    if om.get("normal"): Nn.paste(Image.open(DATA + "textures/" + om["normal"]).convert("RGB").resize((512, 512), Image.LANCZOS), (512, 0))
    Nn.paste(Image.fromarray((bump(np.asarray(A.crop((0, h, h, size)).resize((512, 512), Image.LANCZOS)).astype(float) / 255, 1.) * 255).astype("u1")), (0, 512))
    np_ = f"{TMP}/{name}_n.jpg"; Nn.save(np_, quality=93)
    write(P, name, [("Body", [(merge(parts), dict(name="person", tex=p, normal=np_, rough=.7, mask=True, double=True, cutoff=.4))])], "npc", bool(s.get("face")))


SILVER = "#aeb6ba"
BROTHER = {"nose/nose-hump-incr": .25, "nose/nose-scale-vert-incr": .15, "mouth/mouth-scale-horiz-incr": .1, "eyebrows/eyebrows-trans-down": .2}
HEROES = {
    "ethan": dict(face=True, body=dict(age=.1, muscle=.64, weight=.5, height=.54, ideal=.75, race=dict(caucasian=.82, african=.1, asian=.08),
                  details={**BROTHER, "head/head-square": .35, "chin/chin-width-incr": .35, "chin/chin-prominent-incr": .3, "chin/chin-bones-incr": .25, "cheek-bones": 0} | {"eyebrows/eyebrows-angle-down": .15, "neck/neck-scale-horiz-incr": .3}),
                  skin="skin_young_caucasian_male2.jpg", tone=(.93, .87, .82), stubble=.5, eyes="eyes_darkbrown.png", brows="eyebrow001", hair="short01", hairc="#2b1e17",
                  outfit="male_casualsuit03", shoes="shoes04", grow=lambda v: np.where(v[:, 1] > .9, .07, .02)[:, None],
                  cloth=dict(tex="outfit_male_casualsuit03_solid.jpg", top="#33373c", legs="#1d2126", hem=.03,
                             paint=[("yoke", "#22262b", .085), ("band", SILVER, -.02, .016, "#f2a541"), ("cuff", SILVER, .2, .014), ("seam", "#0f1113", "#6b7076"), ("pocket", "#15181b", (.078, .058, .042, .034)), ("elbow", "#1d2125", .28), ("zip", "#8b8f92"), ("patch", "#f2a541", (.085, .105), .024, .007), ("belt", "#14110f"), ("side", "#3b4046"), ("knee", "#15181c")])),
    "noah": dict(face=True, body=dict(age=0., muscle=.46, weight=.4, height=.5, ideal=.7, race=dict(caucasian=.82, african=.1, asian=.08),
                 details={**BROTHER, "head/head-oval": .5, "chin/chin-width-decr": .2, "chin/chin-height-incr": .1, "mouth/mouth-angles-up": .25, "eyes/eye-scale-incr": .25, "cheek-bones": 0}),
                 skin="skin_young_caucasian_male.jpg", tone=(.95, .88, .84), stubble=.14, eyes="eyes_brown.png", brows="eyebrow007", hair="culturalibre_hair_02", hairc="#4d3423",
                 outfit="male_casualsuit05", shoes="shoes02", grow=.05,
                 cloth=dict(tex="outfit_male_casualsuit05_solid.jpg", top="#1f2f4a", legs="#39424f", hem=.04,
                            paint=[("sleeve", "#66727e", "#0e1726"), ("band", "#45c4e6", .1, .006, "#16233a"), ("patch", "#101b2e", (-.085, .06), .034, .028), ("stars", "#e6f0f5", (-.085, .06)), ("knee", "#2b323c")])),
}
for h in HEROES.values():
    h["body"]["details"].pop("cheek-bones", None)


def npc(sex, skin, hair, hairc, outfit, top, legs, shoes="shoes04", paint=(), eyes="eyes_brown.png", brows="eyebrow002", tone=(.95, .92, .9), **body):
    return dict(body=dict(sex=sex, **body), skin=skin, tone=tone, hair=hair, hairc=hairc, outfit=outfit, shoes=shoes, eyes=eyes, brows=brows,
                cloth=dict(tex=item("outfits", outfit)["material"].get("solid", item("outfits", outfit)["material"]["diffuse"]), top=top, legs=legs, paint=list(paint)))


AF, AS = dict(race=dict(african=1.)), dict(race=dict(asian=1.))
PEOPLE = {
    "luis": npc("male", "skin_middleage_caucasian_male.jpg", "short02", "#211a17", "male_casualsuit03", "#7a4a2c", "#2c3440", age=.28, weight=.7, muscle=.5, tone=(.84, .74, .66), paint=[("zip", "#d8d0c0")]),
    "teen": npc("male", "skin_young_african_male.jpg", "afro01", "#15110f", "male_casualsuit03", "#b8862f", "#27313d", "shoes02", age=0., muscle=.3, weight=.35, height=.3, paint=[("band", "#efe6d2", .05, .03, "#7a5518")], **AF),
    "walker_a": npc("female", "skin_young_asian_female.jpg", "bob02", "#171314", "female_casualsuit01", "#8a3b46", "#262b36", weight=.42, **AS),
    "walker_b": npc("male", "skin_middleage_african_male.jpg", "short01", "#171412", "male_elegantsuit01", "#2e3540", "#232831", "shoes03", age=.3, weight=.6, **AF),
    "walker_c": npc("female", "skin_middleage_caucasian_female.jpg", "ponytail01", "#6b4630", "toigo_female_double-breasted_suit", "#a5896a", "#3a3430", age=.25, weight=.55),
    "walker_d": npc("male", "skin_old_caucasian_male.jpg", "short02", "#a9a6a2", "male_casualsuit03", "#54685f", "#4a4338", age=.65, weight=.6, paint=[("band", "#e0d8c8", .04, .012, "#3c4b44")]),
}



# ---- the people of the story. They speak, so their faces move ----
def cast(*a, details=None, stubble=0, small=False, **k):
    d = npc(*a, **k); d["face"] = True; d["small"] = small; d["body"]["details"] = details or {}
    if stubble: d["stubble"] = stubble
    return d


MID = dict(race=dict(caucasian=.7, african=.15, asian=.15))
LOWE = dict(race=dict(caucasian=.82, african=.1, asian=.08))
CAST = {
    "marcus": cast("male", "skin_middleage_caucasian_male.jpg", "short01", "#8d8a86", "toigo_male_double-breasted_suit", "#26303f", "#222a37", "shoes03", age=.42, muscle=.55, weight=.55, height=.58, tone=(.95, .9, .87), eyes="eyes_grey.png", details={"head/head-square": .3, "chin/chin-width-incr": .2}),
    "victoria": cast("female", "skin_middleage_caucasian_female.jpg", "bob02", "#1d1817", "toigo_female_double-breasted_suit", "#4a2433", "#1f2026", "shoes03", age=.12, weight=.42, height=.55, tone=(.97, .93, .92), eyes="eyes_green.png", brows="eyebrow006", details={"head/head-oval": .4}),
    "daniel": cast("male", "skin_middleage_african_male.jpg", "short02", "#6d6964", "male_casualsuit03", "#3d4a3f", "#252a2c", age=.42, muscle=.66, weight=.68, height=.56, stubble=.35, eyes="eyes_darkbrown.png", paint=[("yoke", "#2b332d", .085), ("band", SILVER, -.02, .014, "#c9a13a"), ("zip", "#8b8f92"), ("belt", "#14110f")], **AF),
    "maya": cast("female", "skin_young_caucasian_female2.jpg", "ponytail01", "#1a1311", "female_casualsuit01", "#b06a2f", "#2b3442", "shoes02", age=.06, weight=.46, height=.56, tone=(.84, .74, .66), eyes="eyes_darkbrown.png", brows="eyebrow008", **MID),
    "samuel": cast("male", "skin_old_caucasian_male.jpg", "short02", "#b9b4ac", "male_casualsuit02", "#a07a45", "#4b4640", "shoes02", age=.55, muscle=.3, weight=.25, height=.53, tone=(.97, .93, .9), stubble=.25, eyes="eyes_brown.png", paint=[("band", "#c9543a", .09, .012, "#efe2c4"), ("band", "#c9543a", .0, .012, "#efe2c4"), ("band", "#3f7f96", .045, .008, "#3a2a1c")], details={**{k: v for k, v in BROTHER.items()}}, **LOWE),
    "samuel49": cast("male", "skin_middleage_caucasian_male.jpg", "short02", "#4a382c", "male_casualsuit02", "#b88a48", "#4b4640", "shoes02", small=True, age=.3, muscle=.42, weight=.42, height=.53, tone=(.95, .88, .83), stubble=.25, eyes="eyes_brown.png", paint=[("band", "#d85a3c", .09, .012, "#efe2c4"), ("band", "#d85a3c", .0, .012, "#efe2c4"), ("band", "#3f7f96", .045, .008, "#3a2a1c")], details={**BROTHER}, **LOWE),
    "ethan17": cast("male", "skin_young_caucasian_male2.jpg", "short01", "#2b1e17", "male_casualsuit04", "#5b3b3b", "#26303c", "shoes02", small=True, age=0., muscle=.42, weight=.38, height=.47, tone=(.95, .88, .83), eyes="eyes_darkbrown.png", brows="eyebrow001", details={**BROTHER, "head/head-oval": .3}, **LOWE),
    "julian": cast("male", "skin_young_caucasian_male.jpg", "short03", "#3a2a22", "male_casualsuit06", "#b9d2d6", "#8fa0a8", "shoes02", small=True, age=.1, muscle=.35, weight=.38, height=.52, eyes="eyes_green.png", tone=(.98, .94, .93)),
    "owen": cast("male", "skin_middleage_caucasian_male.jpg", "short02", "#7a4e2c", "male_worksuit01", "#35506b", "#35506b", small=True, age=.3, muscle=.5, weight=.72, height=.5, stubble=.6, eyes="eyes_blue.png"),
    "isla": cast("female", "skin_young_african_female.jpg", "afro01", "#191312", "female_casualsuit01", "#d0a032", "#37415a", "shoes02", small=True, age=0., weight=.4, height=.42, **AF),
    "oyelaran": cast("male", "skin_middleage_african_male.jpg", "short01", "#2a2625", "male_casualsuit02", "#9a3f2b", "#2e2a28", small=True, age=.34, weight=.66, height=.5, paint=[("band", "#e9c15c", .06, .02, "#5a2013")], **AF),
    "adeyemi": cast("female", "skin_old_african_female.jpg", "rehmanpolanski_hair_bun_brown", "#a8a29c", "female_casualsuit01", "#6b5a86", "#4c4650", small=True, age=.62, weight=.62, height=.4, **AF),
    "nurse": cast("female", "skin_middleage_asian_female.jpg", "bob01", "#171314", "female_casualsuit01", "#4f8f93", "#4f8f93", "shoes02", small=True, age=.15, weight=.5, height=.64, **AS),
    "guard": cast("male", "skin_middleage_caucasian_male.jpg", "short04", "#2a2421", "male_worksuit01", "#20262e", "#1a1f26", small=True, age=.2, muscle=.75, weight=.6, height=.6, stubble=.3, paint=[("band", SILVER, -.02, .012, "#45586b"), ("patch", "#dfe6ea", (.085, .1), .022, .007), ("belt", "#0c0d0f")]),
}

if __name__ == "__main__":
    PEOPLE.update(CAST)
    todo = sys.argv[1:] or [*HEROES, *PEOPLE]
    for n in todo:
        (hero if n in HEROES else extra)(n, HEROES.get(n) or PEOPLE[n])
