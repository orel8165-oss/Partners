"""Reads recorded movement (.bvh) from the CMU Graphics Lab Motion Capture Database."""
import os
import numpy as np

UNIT = .0254 / .45  # file units to metres
WHERE = os.environ.get("CMU_DATA", "cmu")


def turn(axis, deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a); z = np.zeros_like(c); o = np.ones_like(c)
    m = dict(X=[o, z, z, z, c, -s, z, s, c], Y=[c, z, s, z, o, z, -s, z, c], Z=[c, -s, z, s, c, z, z, z, o])[axis]
    return np.stack(m, -1).reshape(len(a), 3, 3)


def load(take):
    """{joint: (frames, 3) place} and {joint: (frames, 3, 3) turn}, in metres, 120 frames a second."""
    names, par, off, chan = [], [], [], []; stack = []; end = False
    with open(f"{WHERE}/{take}.bvh") as f:
        for ln in f:
            w = ln.split()
            if not w: continue
            if w[0] in ("ROOT", "JOINT"): names.append(w[1]); par.append(stack[-1] if stack else -1); stack.append(len(names) - 1); off.append(None); chan.append(None)
            elif w[0] == "End": end = True; names.append(names[stack[-1]] + "_end"); par.append(stack[-1]); stack.append(len(names) - 1); off.append(None); chan.append([])
            elif w[0] == "OFFSET": off[stack[-1]] = np.array(w[1:], float) * UNIT
            elif w[0] == "CHANNELS": chan[stack[-1]] = w[2:]
            elif w[0] == "}": stack.pop()
            elif w[0] == "Frame": break
        D = np.array([ln.split() for ln in f if ln.strip()], float)
    D = D[1:]  # the first frame is the T pose
    P, R = {}, {}; c = 0
    for i, n in enumerate(names):
        m = np.tile(np.eye(3), (len(D), 1, 1)); p = np.tile(off[i], (len(D), 1))
        for h in chan[i]:
            if h.endswith("position"): p[:, "XYZ".index(h[0])] += D[:, c] * UNIT
            else: m = m @ turn(h[0], D[:, c])
            c += 1
        if par[i] < 0: P[n], R[n] = p, m
        else: q = names[par[i]]; P[n] = P[q] + np.einsum("nij,nj->ni", R[q], p); R[n] = R[q] @ m
    return P, R


def leg(take):
    P, _ = load(take); return sum(np.linalg.norm(P[a][0] - P[b][0]) for a, b in (("LeftUpLeg", "LeftLeg"), ("LeftLeg", "LeftFoot")))


# ---- a recorded step cycle, as a pose for anim.Rig ----
FLIP = np.diag([-1., 1, 1])


def frames(d, s):
    """Turns that carry a limb hanging straight down, bending forward, to direction d with the bend towards s."""
    n = lambda v: v / np.linalg.norm(v, axis=-1, keepdims=True)
    y = -n(d); z = n(s - (s * y).sum(-1, keepdims=True) * y); return np.stack([np.cross(y, z), y, z], -1)


def pose(take, spin=False, still=False):
    """Turns of every body part for each frame, heading along +Z, and the way the hips travel. spin: for turning on the spot, always faces the hips. still: for standing, faces where the hips face on average."""
    P, R = load(take); ez = np.array([0, 0, 1.]); h = P["Hips"]
    v = h[-1] - h[0] if not still else R["Hips"][:, :, 2].mean(0); yaw = np.arctan2(v[0], v[2]); c, s = np.cos(-yaw), np.sin(-yaw); Y = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    if spin:
        f = np.unwrap(np.arctan2(R["Hips"][:, 0, 2], R["Hips"][:, 2, 2])); w = np.hanning(61); f = np.convolve(np.pad(f, 30, "edge"), w / w.sum(), "valid")
        z = np.zeros_like(f); Y = np.stack([np.cos(f), z, -np.sin(f), z, z + 1, z, np.sin(f), z, np.cos(f)], -1).reshape(-1, 3, 3)
        mid = h * [1, 0, 1]; P = {k: np.einsum("nij,nj->ni", Y, p - mid) for k, p in P.items()}
    else: P = {k: p @ Y.T for k, p in P.items()}
    R = {k: Y @ r for k, r in R.items()}
    o = dict(hips=R["Hips"], spine=R["Spine"], chest=R["Spine1"], neck=R["Neck1"], head=R["Head"]); low = []
    for S, W in (("L", "Left"), ("R", "Right")):
        sg = 1 if S == "L" else -1
        o[f"uleg.{S}"] = frames(P[W + "Leg"] - P[W + "UpLeg"], R[W + "UpLeg"] @ ez); o[f"lleg.{S}"] = frames(P[W + "Foot"] - P[W + "Leg"], R[W + "Leg"] @ ez)
        # in these files the legs are spread 20 degrees at rest, and the feet tilt with them
        up = np.array([-.342 * sg, .94, 0]); o[f"foot.{S}"] = frames(-(R[W + "Foot"] @ up), R[W + "Foot"] @ ez); o[f"toe.{S}"] = frames(-(R[W + "ToeBase"] @ up), R[W + "ToeBase"] @ ez)
        up, fo = P[W + "ForeArm"] - P[W + "Arm"], P[W + "Hand"] - P[W + "ForeArm"]
        # the elbow bends around the line across upper and lower arm
        hinge = np.cross(up, fo); hinge /= np.linalg.norm(hinge, axis=1, keepdims=True)
        o[f"uarm.{S}"] = frames(up, np.cross(up, hinge) * -1); bend = np.cross(hinge, fo)
        # the recordings have no fingers and a rough wrist: a hanging hand turns its palm to the thigh, and the forearm shares the twist
        ln = np.linalg.norm(fo, axis=1, keepdims=True); hang = np.clip(-fo[:, 1:2] / ln * 1.6 - .5, 0, 1); bend = bend / np.linalg.norm(bend, axis=1, keepdims=True); fwd = R["Spine1"] @ ez
        o[f"farm.{S}"] = frames(fo, bend * (1 - .4 * hang) + fwd * .4 * hang); o[f"hand.{S}"] = frames(fo, bend * (1 - .85 * hang) + fwd * .85 * hang)
        low += [P[W + "Foot"][:, 1] + (R[W + "Foot"] @ np.array([0, -.07, -.05]))[:, 1], P[W + "ToeBase_end"][:, 1]]
    return o, P["Hips"], np.min(low, 0)


def mirror(o):
    sw = lambda k: k.replace(".L", ".#").replace(".R", ".L").replace(".#", ".R")
    return {sw(k): FLIP @ r @ FLIP for k, r in o.items()}


def log(m):
    a = np.arccos(np.clip((np.trace(m, axis1=-2, axis2=-1) - 1) / 2, -1, 1)); w = np.stack([m[..., 2, 1] - m[..., 1, 2], m[..., 0, 2] - m[..., 2, 0], m[..., 1, 0] - m[..., 0, 1]], -1)
    return w * (a / np.maximum(2 * np.sin(a), 1e-6))[..., None]


def exp(w):
    a = np.linalg.norm(w, axis=-1)[..., None, None]; k = w / np.maximum(a[..., 0], 1e-9); z = np.zeros_like(k[..., 0])
    K = np.stack([z, -k[..., 2], k[..., 1], k[..., 2], z, -k[..., 0], -k[..., 1], k[..., 0], z], -1).reshape(*w.shape[:-1], 3, 3)
    return np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * (K @ K)


def cycle(take, lo, hi, half=False, air=False, big=1.):
    """One closed step cycle lasting between lo and hi seconds, starting as the left foot lands.
    half: takes one step and mirrors it, for recordings too short to hold two. Returns (seconds, speed in leg lengths a second, turns, hips, height off the ground).
    big: stretches every swing around its middle, to make a run into a sprint. Takes of subjects 141 and 143 play at twice their real speed."""
    o, h, low = pose(take); names = list(o); A = np.stack([o[k] for k in names], 1); M = mirror(o); B = np.stack([M[k] for k in names], 1) if half else A
    k = .5 if half else 1.; best = None; use = [q for q, a in enumerate(names) if a[:4] != "hand"]
    for i in range(6, len(A) - 8, 2):
        for j in range(i + int(lo * k * 120), min(i + int(hi * k * 120) + 1, len(A) - 6)):
            d = sum(np.abs(A[j + e][use] - B[i + e][use]).mean() for e in (-5, 0, 5))
            if best is None or d < best[0]: best = (d, i, j)
    d, i, j = best; n = j - i; u = np.arange(n) / n
    fix = log(np.swapaxes(A[j], -1, -2) @ B[i]); X = A[i:j] @ exp(fix[None] * u[:, None, None])  # closes the loop
    v = (h[j] - h[i]) / (n / 120); H = h[i:j] - h[i] - v * (np.arange(n) / 120)[:, None]; L = low[i:j] - low.min()
    if half:
        side = H[:, 0] - (H[0, 0] + H[-1, 0]) / 2; H[:, 0] = side
        o2 = mirror({a: X[:, q] for q, a in enumerate(names)}); X = np.concatenate([X, np.stack([o2[a] for a in names], 1)]); H = np.concatenate([H, H * [-1, 1, 1]]); L = np.concatenate([L, L]); n *= 2
    H -= H.mean(0); q = names.index("uleg.L"); g = names.index("lleg.L")
    ahead = (X[:, q] @ [0, -1, 0] + X[:, g] @ [0, -1, 0])[:, 2]; s = int(np.argmax(ahead))
    X, H, L = (np.roll(a, -s, 0) for a in (X, H, L))
    if not air: L = L * 0
    if big != 1:
        U, _, W = np.linalg.svd(X.mean(0)); mid = U @ W
        X = mid @ exp(log(np.swapaxes(mid, -1, -2) @ X) * big)
    speed = float(np.hypot(v[0], v[2])) * big
    print(f"  {take}: {n / 120:.2f} s, {speed:.2f} m/s, loop gap {d / 3:.3f}")
    return n / 120, speed / leg(take), dict(zip(names, np.swapaxes(X, 0, 1))), H, L - L.min()


def standing(take, lo, hi, start=0, end=10 ** 6):
    """A calm loop between lo and hi seconds, from someone standing and shifting their weight. Same result as cycle."""
    o, h, _ = pose(take, still=True); end = min(end, len(h)); cut = lambda a: a[start:end]
    names = list(o); A = np.stack([cut(o[k]) for k in names], 1); h = cut(h); S = A[::4].reshape(len(A[::4]), -1); best = None
    hs = h[::4] * 8
    for i in range(2, len(S) - int(lo * 30) - 2):
        J = np.arange(i + int(lo * 30), min(i + int(hi * 30), len(S) - 2))
        d = np.abs(S[J] - S[i]).mean(1) + np.abs(S[J + 2] - S[i + 2]).mean(1) + np.abs(hs[J] - hs[i]).mean(1); k = int(np.argmin(d))
        if best is None or d[k] < best[0]: best = (d[k], i * 4, int(J[k]) * 4)
    d, i, j = best; n = j - i; u = np.arange(n) / n; X = A[i:j] @ exp(log(np.swapaxes(A[j], -1, -2) @ A[i])[None] * u[:, None, None])
    H = h[i:j] - (h[j] - h[i]) * u[:, None]; H -= H.mean(0)
    print(f"  {take}: {n / 120:.2f} s standing, frames {start + i} to {start + j}, loop gap {d / 2:.3f}")
    return n / 120, 0., dict(zip(names, np.swapaxes(X, 0, 1))), H, np.zeros(n)


def turning(take, a, b, flip=False):
    """Stepping around on the spot, resampled so that the body turns evenly: halfway through the clip is halfway round."""
    P, R = load(take); y = np.unwrap(np.arctan2(R["Hips"][:, 0, 2], R["Hips"][:, 2, 2])); o, h, _ = pose(take, spin=True); names = list(o)
    y = np.maximum.accumulate(y[a:b + 1]); n = 72; at = np.interp(np.linspace(y[0], y[-1], n + 1), y + np.arange(len(y)) * 1e-6, np.arange(len(y))); k = a + np.round(at).astype(int); k[0], k[-1] = a, b
    A = np.stack([o[q] for q in names], 1)[k]; X = A[:-1] @ exp(log(np.swapaxes(A[-1], -1, -2) @ A[0])[None] * (np.arange(n) / n)[:, None, None])
    t = dict(zip(names, np.swapaxes(X, 0, 1)))
    print(f"  {take}: turns {np.degrees(y[-1] - y[0]):.0f} degrees in {(b - a) / 120:.2f} s")
    return n / 60, 0., mirror(t) if flip else t, np.zeros((n, 3)), np.zeros(n)
