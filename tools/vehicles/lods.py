"""Adds the far versions of each vehicle to its .glb, as nodes named L1_Body, L1_WheelFL and so on.
Run: MESHOPT_LIB=<libmeshopt.so> python3 tools/vehicles/lods.py [name ...]      (build.py does it too)
The library is meshoptimizer's own source: g++ -O2 -shared -fPIC -o libmeshopt.so src/*.cpp

Godot's own far versions opened dark cracks where two materials meet. Here triangles on both sides of such a line move
together, so the body stays closed. Each triangle then takes the material the full car has in that place.
Shading: u = -1 - light, v = the error in metres at which Godot may use the version, once it is smaller than a pixel. mats.gd and car.gdshader read both."""
import ctypes as C, os, sys
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from surface import PARTS, read, write

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/vehicles")
# largest error in metres, keep the outlines of lamps and windows, keep the thin lines between panels, and how much longer
# than its error asks for the fuller version stays. The last one is for cars so far off that a lamp is a pixel or two.
LEVELS = ((.008, True, True, 1.3), (.02, True, False, 1.3), (.06, False, False, 2.))
ABSOLUTE, PRUNE, PERMISSIVE, PROTECT = 4, 8, 32, 2
GAP = PARTS.index("gap")


def reduce(p, n, t, f, limit, outlines):
    lib = C.CDLL(os.environ.get("MESHOPT_LIB", "libmeshopt.so")).meshopt_simplifyWithAttributes
    F, U, Z = C.POINTER(C.c_float), C.POINTER(C.c_uint), C.c_size_t
    lib.restype = Z; lib.argtypes = [U, U, Z, F, Z, Z, F, Z, F, Z, C.c_char_p, Z, C.c_float, C.c_uint, F]
    # outlines between materials are protected: lamps and windows may lose points along their edge, but not their shape
    _, at = np.unique(np.round(p / 2e-5).astype(int), axis=0, return_inverse=True); at = at.ravel()
    lo = np.full(at.max() + 1, 99); hi = np.zeros(at.max() + 1, int); np.minimum.at(lo, at, t); np.maximum.at(hi, at, t)
    keep = ((lo != hi)[at] * (PROTECT if outlines else 0)).astype("u1")
    flat = lambda a, d: np.ascontiguousarray(a, d)
    tint = np.random.default_rng(3).random((32, 3))[t]  # a made-up colour for each material, so that lamps and windows keep their outline
    p4, a4, w4, i4 = flat(p, "f4"), flat(np.hstack([n, tint]), "f4"), flat([.03] * 3 + [.03 if outlines else .3] * 3, "f4"), flat(f, "u4").ravel()
    out = np.zeros_like(i4); err = C.c_float()
    k = lib(out.ctypes.data_as(U), i4.ctypes.data_as(U), len(i4), p4.ctypes.data_as(F), len(p), 12, a4.ctypes.data_as(F), 24, w4.ctypes.data_as(F), 6, keep.tobytes(), 60, limit, ABSOLUTE | PRUNE | PERMISSIVE, C.byref(err))
    return out[:k].reshape(-1, 3).astype(int), err.value


def far(m, light, limit, outlines, panels):
    """One version of one part: positions, normals, materials, uv and triangles."""
    px = np.clip(m["uv"] * light.shape[::-1], 0, np.array(light.shape[::-1]) - 1).astype(int); lit0 = light[px[:, 1], px[:, 0]]
    F = m["f"].ravel(); own = m["t"][m["f"][:, 0]].copy(); mid = m["p"][m["f"]].mean(1); gap = own == GAP
    if not panels and gap.any(): own[gap] = own[~gap][cKDTree(mid[~gap]).query(mid[gap])[1]]
    k = np.column_stack([np.round(m["p"][F] / 2e-5), np.round(m["n"][F] * 60), np.repeat(own, 3)]).astype(int)
    _, a, inv = np.unique(k, axis=0, return_index=True, return_inverse=True); inv = inv.ravel()
    p, n, t = m["p"][F][a], m["n"][F][a], k[a, 6]
    f, _ = reduce(p, n, t, inv.reshape(-1, 3), limit, outlines)
    # the material in the middle of each new triangle, from points spread over the full part
    tri = m["p"][m["f"]]; area = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1)
    rng = np.random.default_rng(1); pick = np.concatenate([np.arange(len(tri)), rng.choice(len(tri), 60000, p=area / area.sum())])
    b = rng.dirichlet((1, 1, 1), len(pick)); pts = np.einsum("ij,ijk->ik", b, tri[pick])
    part = own[pick]
    mixed = t[f].min(1) != t[f].max(1); ft = t[f[:, 0]].copy()
    ft[mixed] = part[cKDTree(pts).query(p[f[mixed]].mean(1))[1]]
    key, back = np.unique(np.column_stack([f.ravel(), np.repeat(ft, 3)]), axis=0, return_inverse=True); v = key[:, 0]
    # light: a point now speaks for a wide area, so it takes the average around it, on surfaces that face the same way
    T = m["f"][pick]; nn = np.einsum("ij,ijk->ik", b, m["n"][T]); ll = (b * lit0[T]).sum(1); near = {.008: 30, .02: 60}.get(limit, 200); z = len(tri)
    lit = ll[z:][cKDTree(np.hstack([pts, nn * .3])[z:]).query(np.hstack([p[v], n[v] * .3]), near)[1]].mean(1)
    return p[v], n[v], key[:, 1], np.column_stack([-1 - lit, np.zeros(len(v))]), back.reshape(-1, 3)


def add(name):
    path = f"{OUT}/{name}.glb"; full = {k: m for k, m in read(path).items() if not k.startswith("L")}
    at = places(path); light = np.asarray(Image.open(f"{OUT}/{name}_shade.png").convert("L")) / 255.
    nodes = [(k, at[k], m["p"], m["n"], m["t"], m["uv"], m["f"]) for k, m in full.items()]; note = []
    for i, (limit, outlines, panels, care) in enumerate(LEVELS, 1):
        count = 0
        for k, m in full.items():
            p, n, t, uv, f = far(m, light, limit, outlines, panels); uv[:, 1] = limit * care; count += len(f)
            nodes.append((f"L{i}_{k}", at[k], p, n, t, uv, f))
        note.append(str(count))
    write(path, nodes, name)
    print(f"{name}: {sum(len(m['f']) for m in full.values())} triangles, then {', '.join(note)}", flush=True)


def places(path):
    import json, struct
    b = open(path, "rb").read(); j = json.loads(b[20:20 + struct.unpack("<I", b[12:16])[0]])
    return {k["name"]: k.get("translation", (0, 0, 0)) for k in j["nodes"] if "mesh" in k}


if __name__ == "__main__":
    for n in sys.argv[1:] or ("sedan", "hatch", "suv", "van", "responder", "ambulance", "bus"):
        add(n)
