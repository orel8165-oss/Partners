"""Reads the CC0 MakeHuman data from the npm package `ara3d-data` 1.4.0 (data files only, no code is run)."""
import gzip, json, os, struct
import numpy as np

DATA = os.environ.get("MH_DATA", "/tmp/x/ara3d-data-1.4.0/package/assets") + "/"
TYPES = dict(Uint32Array="<u4", Float32Array="<f4", Uint16Array="<u2", Int16Array="<i2", Uint8Array="u1")


def load(path):
    b = gzip.open(DATA + path).read()
    n = struct.unpack("<I", b[4:8])[0]
    head = json.loads(b[8:8 + n])
    off = 8 + n
    return head["meta"], {a["name"]: np.frombuffer(b, TYPES[a["type"]], a["length"], off + a["offset"]).copy() for a in head["arrays"]}


CATALOG = json.load(open(DATA + "catalog.json"))
META, BASE = load("base.pack")
TMETA, TARR = load("targets.pack")
POS0 = BASE["positions"].reshape(-1, 3).astype(float)
FACES = BASE["faceVerts"].reshape(-1, 4)
FUVS = BASE["faceUVs"].reshape(-1, 4)
UVS = BASE["uvs"].reshape(-1, 2)


def item(kind, id_):
    return next(i for i in CATALOG[kind] if i["id"] == id_)


def target(name):
    o, l, s = TMETA["targets"][name]
    sl = slice(o, o + l)
    out = np.zeros_like(POS0)
    f = lambda c: np.cumsum((TARR[c + "lo"][sl].astype(np.uint16) | (TARR[c + "hi"][sl].astype(np.uint16) << 8)).astype(np.int16).astype(int))
    out[np.cumsum(TARR["idx"][sl].astype(int))] = np.stack([f("x"), f("y"), f("z")], 1) * s
    return out


def tri(v, names):
    """Splits 0..1 into weights for min, average, max."""
    if v < .5:
        return {names[0]: 1 - 2 * v, names[1]: 2 * v}
    return {names[1]: 2 - 2 * v, names[2]: 2 * v - 1}


def human(sex="male", age=0., muscle=.5, weight=.5, height=.5, ideal=.6, race=None, details=None):
    """age: 0 is 25 years, 1 is 90 years."""
    p = POS0.copy()
    for r, w in (race or {"caucasian": 1.}).items():
        for a, aw in (("young", 1 - age), ("old", age)):
            if w * aw > 0:
                p += w * aw * target(f"macrodetails/{r}-{sex}-{a}")
    for a, aw in (("young", 1 - age), ("old", age)):
        for m, mw in tri(muscle, ("minmuscle", "averagemuscle", "maxmuscle")).items():
            for g, gw in tri(weight, ("minweight", "averageweight", "maxweight")).items():
                k = aw * mw * gw
                if k <= 0:
                    continue
                p += k * target(f"macrodetails/universal-{sex}-{a}-{m}-{g}")
                h = "maxheight" if height > .5 else "minheight"
                p += k * abs(height - .5) * 2 * target(f"macrodetails/height/{sex}-{a}-{m}-{g}-{h}")
                i = "idealproportions" if ideal > .5 else "uncommonproportions"
                p += k * abs(ideal - .5) * 2 * target(f"macrodetails/proportions/{sex}-{a}-{m}-{g}-{i}")
    for n, w in (details or {}).items():
        names = [n] if n in TMETA["targets"] else [n.replace("/", "/l-", 1), n.replace("/", "/r-", 1)]
        for t in names:
            p += w * target(t)
    return p


def fit(pack, p):
    """Places a clothing, hair or eye mesh on a body."""
    m, a = pack
    r = a["refs"].reshape(-1, 3)
    w = a["weights"].reshape(-1, 3)
    s = np.array([1. if q is None else abs(p[q[0], k] - p[q[1], k]) / q[2] for k, q in enumerate(m["scale"])])
    return (p[r] * w[..., None]).sum(1) + a["offsets"].reshape(-1, 3) * s


# ---- skeleton, reduced from 163 bones to the ones a phone needs ----
SIDES = ("L", "R")
BONES = [("hips", None, "root"), ("spine", "hips", "spine04"), ("chest", "spine", "spine02"), ("neck", "chest", "neck01"), ("head", "neck", "head")]
for s in SIDES:
    BONES += [(f"eye.{s}", "head", f"eye.{s}"), (f"clav.{s}", "chest", f"clavicle.{s}"), (f"uarm.{s}", f"clav.{s}", f"upperarm01.{s}"),
              (f"farm.{s}", f"uarm.{s}", f"lowerarm01.{s}"), (f"hand.{s}", f"farm.{s}", f"wrist.{s}")]
    for f in range(1, 6):
        for k in range(1, 4):
            BONES.append((f"f{f}{k}.{s}", f"hand.{s}" if k == 1 else f"f{f}{k-1}.{s}", f"finger{f}-{k}.{s}"))
    BONES += [(f"uleg.{s}", "hips", f"upperleg01.{s}"), (f"lleg.{s}", f"uleg.{s}", f"lowerleg01.{s}"), (f"foot.{s}", f"lleg.{s}", f"foot.{s}"), (f"toe.{s}", f"foot.{s}", f"toe2-1.{s}")]
NAMES = [b[0] for b in BONES]
INDEX = {n: i for i, n in enumerate(NAMES)}
PARENT = [INDEX[b[1]] if b[1] else -1 for b in BONES]
_MH = {b["name"]: b["parent"] for b in META["bones"]}
_DIRECT = {b[2]: i for i, b in enumerate(BONES)}
for s in SIDES:
    for k in "12345":
        _DIRECT[f"toe{k}-1.{s}"] = INDEX[f"toe.{s}"]


def _map(n):
    while n not in _DIRECT:
        n = _MH[n]
    return _DIRECT[n]


BONEMAP = np.array([_map(b["name"]) for b in META["bones"]])


def joint(p, name, end="head"):
    return p[META["joints"][f"{name}____{end}"]].mean(0)


def joints(p):
    return np.array([joint(p, b[2]) for b in BONES])


def dense_weights():
    w = np.zeros((len(POS0), len(BONES)))
    o = BASE["wOff"]
    vi = np.repeat(np.arange(len(POS0)), np.diff(o))
    np.add.at(w, (vi, BONEMAP[BASE["wBone"]]), BASE["wVal"])
    return w / np.maximum(w.sum(1, keepdims=True), 1e-9)


WEIGHTS = dense_weights()


def fit_weights(pack):
    _, a = pack
    w = (WEIGHTS[a["refs"].reshape(-1, 3)] * np.clip(a["weights"].reshape(-1, 3), 0, None)[..., None]).sum(1)
    return w / np.maximum(w.sum(1, keepdims=True), 1e-9)
