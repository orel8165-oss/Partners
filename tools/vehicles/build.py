"""Models the vehicles in Blender. Run: blender -b -P build.py -- <out dir>"""
import bpy, bmesh, sys, math
from mathutils import Vector
OUT = sys.argv[sys.argv.index("--") + 1]
# Blender axes here: X is left and right, -Y is forward, Z is up. glTF export turns -Y forward into +Z.

MATS = {}


def mat(name, color, rough=.5, metal=0., emit=0.):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*color, 1); b.inputs["Emission Strength"].default_value = emit
    m.use_backface_culling = True
    MATS[name] = m
    return m


def obj(name, verts, faces, m, bevel=0., seg=2, smooth=True):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); me.materials.append(m)
    if bevel:
        b = o.modifiers.new("b", "BEVEL"); b.width = bevel; b.segments = seg; b.limit_method = "ANGLE"; b.angle_limit = math.radians(25); b.harden_normals = False
    if smooth:
        for p in me.polygons: p.use_smooth = True
        me.use_auto_smooth = True; me.auto_smooth_angle = math.radians(38)
    return o


def prism(name, prof, wf, m, bevel=.05, seg=3, cuts=6):
    """Extrudes a side outline [(y, z)] across the car. wf(y, z) gives the half width there. Crowned across so panels are never flat."""
    n = len(prof); V = []; F = []
    xs = [-1 + 2 * i / cuts for i in range(cuts + 1)]
    ztop = max(z for _, z in prof); zlow = min(z for _, z in prof)
    for t in xs:
        for y, z in prof:
            crown = .035 * (1 - t * t) * max(0, (z - zlow) / (ztop - zlow)) ** 2
            V.append((t * wf(y, z), y, z + crown))
    for i in range(cuts):
        for k in range(n):
            a = i * n + k; b = i * n + (k + 1) % n
            F.append((a, b, b + n, a + n))
    F.append(tuple(range(n - 1, -1, -1))); F.append(tuple(range(cuts * n, cuts * n + n)))
    o = obj(name, V, F, m, bevel, seg)
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()  # a flipped cabin shows its inside
    return o


def box(name, c, s, m, bevel=.01, seg=2, rx=0., rz=0.):
    x, y, z = [v / 2 for v in s]
    V = [Vector((sx * x, sy * y, sz * z)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    from mathutils import Matrix
    R = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(rx, 3, "X")
    V = [tuple(R @ v + Vector(c)) for v in V]
    return obj(name, V, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, bevel, seg)


def cyl(name, c, r, w, m, axis="X", n=28, bevel=0.):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r, depth=w)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); me.materials.append(m)
    from mathutils import Matrix
    R = Matrix.Rotation(math.pi / 2, 4, "Y") if axis == "X" else (Matrix.Rotation(math.pi / 2, 4, "X") if axis == "Y" else Matrix())
    me.transform(Matrix.Translation(c) @ R)
    for p in me.polygons: p.use_smooth = True
    me.use_auto_smooth = True; me.auto_smooth_angle = math.radians(35)
    if bevel:
        b = o.modifiers.new("b", "BEVEL"); b.width = bevel; b.segments = 2; b.limit_method = "ANGLE"
    return o


def cut(o, tools):
    for t in tools:
        m = o.modifiers.new("c", "BOOLEAN"); m.object = t; m.operation = "DIFFERENCE"; m.solver = "EXACT"


def apply(o):
    bpy.context.view_layer.objects.active = o
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    o.modifiers.clear(); o.data = me


def panel(name, pts, side, wf, m, off=.006):
    """A window or panel: outline [(y, z)] laid on the car's side."""
    V = [(side * (wf(y, z) + off), y, z) for y, z in pts]
    f = tuple(range(len(V)))
    return obj(name, V, [f if side > 0 else f[::-1]], m, smooth=False)


def inset(pts, d):
    c = [sum(p[i] for p in pts) / len(pts) for i in (0, 1)]
    out = []
    for p in pts:
        v = Vector((p[0] - c[0], p[1] - c[1])); l = v.length
        out.append((c[0] + v.x * (l - d) / l, c[1] + v.y * (l - d) / l))
    return out


def wheel(name, r, w, c):
    parts = [cyl("tyre", (0, 0, 0), r, w, mat("rubber", (.018, .018, .02), .85), n=32, bevel=.035),
             cyl("rim", (w * .28, 0, 0), r * .66, w * .52, mat("rim", (.5, .52, .55), .3, .9), n=28, bevel=.01),
             cyl("well", (w * .5, 0, 0), r * .56, w * .1, mat("dark", (.012, .013, .015), .7), n=24)]
    for i in range(5):
        a = i * 2 * math.pi / 5
        b = box("spoke", (w * .53, math.cos(a) * r * .32, math.sin(a) * r * .32), (.03, r * .56, r * .16), mat("rim", (1, 1, 1)), .008, 1, rx=a)
        parts.append(b)
    parts.append(cyl("hub", (w * .55, 0, 0), r * .13, .03, mat("rim", (1, 1, 1)), n=12))
    o = join(parts, name); o.location = c
    return o


def join(parts, name):
    for p in parts: apply(p)
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]; bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = name; o.data.name = name
    return o


PAINT = lambda: mat("paint", (.55, .57, .6), .28, .35)
GLASS = lambda: mat("glass", (.012, .017, .022), .06, .2)
TRIM = lambda: mat("trim", (.02, .021, .024), .5)
HEAD = lambda: mat("headlight", (1, .95, .85), .1, 0, 3.)
TAIL = lambda: mat("taillight", (1, .05, .03), .2, 0, 2.)
AMBER = lambda: mat("indicator", (1, .5, .08), .2, 0, .6)
CHROME = lambda: mat("rim", (.5, .52, .55), .3, .9)


def car(name, s):
    L, W, r = s["len"], s["w"] / 2, s["r"]
    f, b = -L / 2, L / 2
    gc = s.get("gc", .2); belt = s["belt"]; hood = s["hood"]; roof = s["roof"]
    nose, ws0, ws1, r1, bw, tail = s["y"]  # positions from the front, 0 to 1
    Y = lambda t: f + t * L
    wf = lambda y, z: W * (1 - .05 * max(0, abs(y) / (L / 2) - .62) / .38 * 1.6) * (1 - .028 * max(0, (belt * .62 - z)) / .3) * (1 - s.get("tumble", .17) * max(0, z - belt) / max(.01, roof - belt) - .02 * max(0, z - belt * .72) / (belt * .28 + .01) * (z <= belt))
    deck = s.get("deck", belt + .04)
    body = [(f + .06, gc), (f, gc + .16), (f - .01, hood * .68), (f + .07, hood * .9), (Y(nose), hood), (Y(ws0), belt + .015), (Y(bw), belt + .02), (Y(tail), deck), (b - .05, deck - .05), (b, deck * .72), (b - .02, gc + .2), (b - .1, gc)]
    B = prism("body", body, wf, PAINT(), .06, 3)
    ax_f, ax_b = Y(s["ax"][0]), Y(s["ax"][1])
    tools = []
    for y in (ax_f, ax_b):
        t = cyl("arch", (0, y, r), r * 1.17, s["w"] * 2, TRIM(), n=36)
        tools.append(t)
    cut(B, tools); apply(B)
    parts = [B]
    for t in tools: bpy.data.objects.remove(t)
    parts.append(box("floor", (0, 0, gc + .16), (s["w"] * .78, L * .9, .22), TRIM(), 0))
    # the cabin: painted shell with glass laid into it
    cab = [(Y(ws0) - .02, belt - .03), (Y(ws1), roof - .02), (Y(ws1) + .12, roof), (Y(r1) - .1, roof), (Y(r1), roof - .025), (Y(bw) + .02, belt - .03)]
    C = prism("cab", cab, wf, PAINT(), .055, 3); parts.append(C)
    for side in (-1, 1):
        y0, y1, y2, y3 = Y(ws0), Y(ws1), Y(r1), Y(bw)
        zl, zh = belt + .035, roof - .085
        e = lambda ya, yb, z: ya + (yb - ya) * (z - belt) / (roof - belt)
        cols = s["pillars"]; lo = lambda t: e(y0, y1, zl) + .17 + t * (e(y3, y2, zl) - e(y0, y1, zl) - .28); hi = lambda t: e(y0, y1, zh) + .1 + t * (e(y3, y2, zh) - e(y0, y1, zh) - .2)
        for a, c in zip(cols, cols[1:]):
            g = .022
            if s.get("solid") and a >= s["solid"]: continue
            parts.append(panel("win", [(lo(a) + g, zl), (lo(c) - g, zl), (hi(c) - g, zh), (hi(a) + g, zh)], side, wf, GLASS()))
        # door lines, sill, handles, mirrors
        for t in cols[:3] if len(cols) > 3 else cols[:2]:
            y = lo(t)
            parts.append(panel("line", [(y - .004, gc + .2), (y + .004, gc + .2), (y + .004, belt), (y - .004, belt)], side, wf, TRIM(), .002))
        parts.append(panel("sill", [(ax_f + r * 1.2, gc + .02), (ax_b - r * 1.2, gc + .02), (ax_b - r * 1.2, gc + .13), (ax_f + r * 1.2, gc + .13)], side, wf, TRIM(), .012))
        for t in cols[1:3]:
            parts.append(box("handle", (side * (wf(lo(t), belt * .84) + .012), lo(t) - .13, belt * .84), (.025, .15, .03), CHROME() if s.get("chrome") else PAINT(), .008))
        parts.append(box("mirror", (side * (W * .97 + .1), e(y0, y1, belt) + .28, belt + .1), (.2, .1, .14), PAINT(), .03))
        parts.append(box("head", (side * W * .7, f + .065, hood * .76), (W * .42, .16, s.get("lamp", .1)), HEAD(), .02, rz=side * .18))
        parts.append(box("ind", (side * W * .9, f + .17, hood * .76), (.06, .14, s.get("lamp", .1) * .8), AMBER(), .01, rz=side * .3))
        tz = s.get("tailz", deck * .84)
        parts.append(box("tail", (side * W * .76, b - .05, tz), (W * .34, .1, s.get("tlamp", .1)), TAIL(), .015, rz=-side * .14))
    # windscreens follow the cabin slope
    for (ya, za), (yb, zb), sg in (((Y(ws0), belt + .03), (Y(ws1), roof - .05), -1), ((Y(bw), belt + .05), (Y(r1), roof - .07), 1)):
        if s.get("solid") and sg > 0: continue
        n = 6; V = []
        d = Vector((0, yb - ya, zb - za)).normalized(); nn = Vector((0, -d.z, d.y)) * (1 if sg < 0 else -1)
        for z_, y_ in ((za + .02, ya + (yb - ya) * .04), (zb, yb)):
            for i in range(n + 1):
                t = -1 + 2 * i / n
                x = t * (wf(y_, z_) - .1); zc = z_ + .03 * (1 - t * t)
                V.append(tuple(Vector((x, y_, zc)) + nn * .022))
        fs = [(i, i + 1, i + n + 2, i + n + 1) if sg < 0 else (i + 1, i, i + n + 1, i + n + 2) for i in range(n)]
        parts.append(obj("screen", V, fs, GLASS()))
    parts.append(box("grille", (0, f + .012, hood * .6), (W * 1.05, .07, hood * .2), TRIM(), .02))
    parts.append(box("bar", (0, f - .005, hood * .7), (W * 1.0, .05, .018), CHROME(), .006))
    parts.append(box("bumper", (0, f + .03, gc + .09), (W * 1.72, .14, .12), TRIM(), .03))
    parts.append(box("bumper", (0, b - .03, gc + .1), (W * 1.72, .14, .12), TRIM(), .03))
    parts.append(box("plate", (0, f - .012, gc + .2), (.42, .02, .1), mat("plate", (.75, .76, .72), .5), .004))
    parts.append(box("plate", (0, b + .005, deck * .62), (.42, .02, .1), mat("plate", (1, 1, 1)), .004))
    for e_ in s.get("extra", []):
        parts += e_(wf, Y)
    root = bpy.data.objects.new(name, None); bpy.context.collection.objects.link(root)
    o = join(parts, "Body"); o.parent = root
    for y, n in ((ax_f, "F"), (ax_b, "B")):
        for side, sn in ((1, "L"), (-1, "R")):
            w = wheel("Wheel" + n + sn, r, s.get("tw", .22), (0, 0, 0))
            if side < 0:
                w.data.transform(__import__("mathutils").Matrix.Rotation(math.pi, 4, "Z"))
            w.location = (side * (W - s.get("tw", .22) / 2 - .015), y, r); w.parent = root
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for c in root.children: c.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", use_selection=True, export_apply=True, export_yup=True, export_texcoords=False, export_tangents=False)
    print("VEHICLE", name, sum(len(p.vertices) - 2 for c in root.children for p in c.data.polygons))


def lightbar(y, z, w=1.1):
    def f(wf, Y):
        p = [box("lb", (0, y, z), (w, .26, .07), TRIM(), .02)]
        for i, (x, n, c) in enumerate(((-.36, "beacon_a", (1, .08, .05)), (.36, "beacon_b", (.9, .95, 1)))):
            p.append(box("bc", (x * w, y, z + .075), (w * .27, .22, .09), mat(n, c, .15, 0, 2.), .025))
        p.append(box("bm", (0, y, z + .06), (w * .4, .2, .06), TRIM(), .02))
        return p
    return f


def stripe(y0, y1, z0, z1, m):
    return lambda wf, Y: [panel("stripe", [(y0, z0), (y1, z0), (y1, z1), (y0, z1)], s, wf, m, .004) for s in (-1, 1)]


def rect_body(y0, y1, z0, z1, w, m, bevel=.06):
    return lambda wf, Y: [box("box", (0, (y0 + y1) / 2, (z0 + z1) / 2), (w, y1 - y0, z1 - z0), m, bevel, 3)]


bpy.ops.wm.read_factory_settings(use_empty=True)
amber = lambda: mat("stripe_amber", (.9, .36, .05), .35, 0, .25)
silver = lambda: mat("stripe_silver", (.62, .67, .7), .25, .3)
white = lambda: mat("white", (.78, .8, .82), .3)
red = lambda: mat("stripe_red", (.72, .04, .05), .35, 0, .15)

car("sedan", dict(len=4.72, w=1.86, r=.335, gc=.19, belt=.93, hood=.8, roof=1.43, deck=.98, y=(.03, .285, .46, .72, .885, .93), ax=(.19, .8), pillars=(0, .5, .92), chrome=True))
car("hatch", dict(len=4.15, w=1.8, r=.33, gc=.19, belt=.95, hood=.84, roof=1.5, deck=1.0, y=(.03, .25, .43, .84, .965, .985), ax=(.18, .83), pillars=(0, .46, .82, 1.), tailz=.95, tlamp=.2))
car("suv", dict(len=4.72, w=1.96, r=.39, gc=.26, belt=1.1, hood=1.02, roof=1.76, deck=1.12, y=(.025, .26, .39, .88, .965, .985), ax=(.185, .81), pillars=(0, .4, .74, 1.), tumble=.13, tailz=1.04, tlamp=.24, lamp=.12))
rails = lambda wf, Y: [box("rail", (s * .62, .35, 1.8), (.05, 2.2, .05), TRIM(), .015) for s in (-1, 1)]
car("van", dict(len=5.3, w=2.02, r=.36, gc=.24, belt=1.18, hood=1.06, roof=2.22, deck=1.2, y=(.02, .16, .3, .96, .99, .995), ax=(.165, .78), pillars=(0, .27, .64, 1.), solid=.25, tumble=.08, tailz=1.25, tlamp=.3, lamp=.14))
car("responder", dict(len=5.25, w=2.06, r=.43, gc=.33, belt=1.22, hood=1.14, roof=1.94, deck=1.24, y=(.02, .25, .37, .9, .97, .985), ax=(.18, .8), pillars=(0, .36, .7, 1.), tumble=.12, tailz=1.14, tlamp=.26, lamp=.12,
    extra=[lightbar(-.55, 2.03, 1.25), stripe(-1.05, 1.15, .78, .9, amber()), stripe(-1.05, 1.15, .92, .945, silver()),
           lambda wf, Y: [box("bull", (x, -2.68, .78), (.06, .07, .62), TRIM(), .02) for x in (-.42, .42)] + [box("bull", (0, -2.7, z), (1.3, .06, .06), TRIM(), .02) for z in (.62, 1.0)] + [cyl("spot", (x, -2.72, 1.08), .08, .06, HEAD(), "Y", 16) for x in (-.28, .28)],
           rails]))
car("ambulance", dict(len=6.1, w=2.12, r=.4, gc=.3, belt=1.25, hood=1.16, roof=2.1, deck=1.3, y=(.018, .165, .28, .4, .405, .99), ax=(.145, .76), pillars=(0, .96), tumble=.1, tailz=1.0, tlamp=.2, lamp=.14,
    extra=[lambda wf, Y: [box("module", (0, 1.15, 1.72), (2.2, 3.75, 2.05), white(), .08, 3)],
           lambda wf, Y: [box("rs", (s * 1.103, 1.15, z), (.012, 3.6, h), m, 0) for s in (-1, 1) for z, h, m in ((1.25, .2, red()), (1.42, .05, silver()))],
           lambda wf, Y: [box("mw", (s * 1.104, .35, 2.15), (.012, .9, .5), GLASS(), 0) for s in (-1, 1)] + [box("dw", (s * .5, 3.03, 2.1), (.7, .015, .55), GLASS(), 0) for s in (-1, 1)] + [box("dl", (0, 3.032, 1.7), (.015, .012, 1.9), TRIM(), 0)],
           lambda wf, Y: [box("star", (s * 1.112, 1.9, 2.15), (.01, .52, .15), red(), 0, rx=a) for s in (-1, 1) for a in (0, math.pi / 2)],
           lightbar(-1.15, 2.2, 1.3), lambda wf, Y: [box("rb", (s * .85, 2.98, 2.62), (.3, .1, .13), mat("beacon_a", (1, 1, 1)), .03) for s in (-1, 1)]]))


def bus():
    parts = [box("bus", (0, 0, 1.72), (2.52, 11.6, 2.72), PAINT(), .16, 4)]
    tools = [cyl("a", (0, y, .5), .6, 5, TRIM(), n=36) for y in (-3.6, 3.2)]
    cut(parts[0], tools); apply(parts[0])
    for t in tools: bpy.data.objects.remove(t)
    parts.append(box("fl", (0, 0, .7), (2.1, 11, .4), TRIM(), 0))
    for s in (-1, 1):
        parts.append(box("band", (s * 1.262, .1, 2.12), (.012, 10.6, 1.12), TRIM(), 0))
        for i in range(7):
            parts.append(box("w", (s * 1.272, -4.45 + i * 1.5, 2.12), (.012, 1.38, 1.0), mat("buswindow", (1, .83, .6), .1, 0, 1.1), 0))
        parts.append(box("st", (s * 1.262, .1, 1.2), (.012, 10.9, .12), amber(), 0))
        parts.append(box("hl", (s * .92, -5.8, .95), (.42, .06, .16), HEAD(), .02)); parts.append(box("tl", (s * 1.0, 5.8, 1.0), (.2, .05, .4), TAIL(), .02))
    parts += [box("ws", (0, -5.81, 2.0), (2.2, .03, 1.5), GLASS(), .01), box("dst", (0, -5.815, 2.92), (1.9, .03, .28), mat("busdest", (1, .6, .15), .2, 0, 1.6), .005), box("rw", (0, 5.81, 2.3), (1.8, .03, .9), GLASS(), .01), box("ac", (0, 1.5, 3.16), (1.9, 3, .22), TRIM(), .06)]
    root = bpy.data.objects.new("bus", None); bpy.context.collection.objects.link(root)
    o = join(parts, "Body"); o.parent = root
    for y, n in ((-3.6, "F"), (3.2, "B")):
        for side, sn in ((1, "L"), (-1, "R")):
            w = wheel("Wheel" + n + sn, .5, .3, (0, 0, 0))
            if side < 0: w.data.transform(__import__("mathutils").Matrix.Rotation(math.pi, 4, "Z"))
            w.location = (side * 1.08, y, .5); w.parent = root
    bpy.ops.object.select_all(action="DESELECT"); root.select_set(True)
    for c in root.children: c.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/bus.glb", use_selection=True, export_apply=True, export_yup=True, export_texcoords=False)
    print("VEHICLE bus")


bus()
