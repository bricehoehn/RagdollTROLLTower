"""Shared modelling helpers for the TROLL Ragdoll Tower Blender models (bmesh only, so they run in any context).

Units: 1 Blender unit = 1 Roblox stud. Axes: Blender X = Roblox X, Blender Z = Roblox Y (up),
Blender Y = -Roblox Z (depth). Model origin = where the game places the model (each model script says which point).
"""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector


def rgb(r, g, b):
    """sRGB 0-255 -> linear RGBA (what Blender material colours expect)."""
    def lin(c):
        c /= 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1.0)


def material(name, color, roughness=0.6, metallic=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = color
    m.roughness = roughness
    m.metallic = metallic
    try:
        if not m.node_tree:
            m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = color
            bsdf.inputs["Roughness"].default_value = roughness
            bsdf.inputs["Metallic"].default_value = metallic
    except Exception:
        pass
    return m


def finish(name, bm, coll, mat=None, smooth=True, bevel=None, angle=35, segs=1, origin=None):
    """Turn a bmesh into an object in `coll`. smooth: True / False / "auto" (smooth, with edges sharper than
    `angle` degrees kept sharp: chunky faceted look without seams). origin: the object's pivot (where it turns in
    the game); the mesh stays where it is in the world."""
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    if origin is not None:
        bmesh.ops.translate(bm, verts=bm.verts, vec=-Vector(origin))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if smooth == "auto":
        lim = math.radians(angle)
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) <= lim
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth != "auto":
        for p in me.polygons:
            p.use_smooth = smooth
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    if origin is not None:
        ob.location = Vector(origin)
    if mat:
        me.materials.append(mat)
    if bevel:
        mod = ob.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = segs
        mod.limit_method = "ANGLE"
        mod.harden_normals = False
    return ob


def _frame(direction):
    """Matrix whose local Z points along `direction`."""
    return Vector(direction).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()


def box(bm, center, size, rot=None):
    """Axis box (size x, y, z), optionally rotated by an Euler/Matrix `rot` about its centre."""
    m = Matrix.Translation(Vector(center))
    if rot is not None:
        m = m @ (rot.to_matrix().to_4x4() if hasattr(rot, "to_matrix") else rot)
    m = m @ Matrix.Diagonal((size[0], size[1], size[2], 1))
    bmesh.ops.create_cube(bm, size=1.0, matrix=m)


def beam(bm, p0, p1, w, h=None, up=(0, 0, 1), ext=0.0):
    """Square bar from p0 to p1 (cross-section w x h, h along `up`), ends pushed out by `ext`."""
    p0, p1 = Vector(p0), Vector(p1)
    x = (p1 - p0).normalized()
    u = Vector(up)
    if abs(x.dot(u)) > 0.95:
        u = Vector((1, 0, 0)) if abs(x.x) < 0.9 else Vector((0, 1, 0))
    z = (u - x * u.dot(x)).normalized()
    y = z.cross(x)
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = (p0 + p1) / 2
    length = (p1 - p0).length + 2 * ext
    bmesh.ops.create_cube(bm, size=1.0, matrix=m @ Matrix.Diagonal((length, w, h or w, 1)))


def rect_loop(bm, center, along, across, length, width, bar):
    """Rectangular loop of 4 square bars (chain link / shackle): outer `length` along `along`, outer `width` along
    `across`, bars `bar` thick (the loop's thickness axis is along x across)."""
    c, a, b = Vector(center), Vector(along).normalized(), Vector(across).normalized()
    t = a.cross(b)
    hl, hw = length / 2 - bar / 2, width / 2 - bar / 2
    for sgn in (-1, 1):
        beam(bm, c + b * (sgn * hw) - a * (hl + bar / 2), c + b * (sgn * hw) + a * (hl + bar / 2), bar, bar, up=t)
        beam(bm, c + a * (sgn * hl) - b * (hw - bar / 2), c + a * (sgn * hl) + b * (hw - bar / 2), bar, bar, up=t)


def ring(bm, center, axis, r_out, r_in, width, seg=24):
    """Flat-sided ring (chunky toy tyre / rim) around `axis`."""
    c, ax = Vector(center), Vector(axis).normalized()
    e1 = ax.orthogonal().normalized()
    e2 = ax.cross(e1)
    loops = []
    for r, t in ((r_out, -1), (r_out, 1), (r_in, 1), (r_in, -1)):
        loops.append([bm.verts.new(c + (e1 * math.cos(2 * math.pi * i / seg) + e2 * math.sin(2 * math.pi * i / seg)) * r
                                   + ax * (t * width / 2)) for i in range(seg)])
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)):
        la, lb = loops[a], loops[b]
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((la[i], la[j], lb[j], lb[i]))


def spoked_rim(bm, center, axis, spokes, spoke_r, spoke_w, spoke_t, rim_out, rim_in, rim_w, hub_r, hub_w, seg=32):
    """Shared wheel centre: grey rim ring inside the tyre, `spokes` square spokes (pairs through the hub), hub."""
    c, ax = Vector(center), Vector(axis).normalized()
    ring(bm, c, ax, rim_out, rim_in, rim_w, seg=seg)
    e1 = Vector((0, 0, 1)) if abs(ax.z) < 0.9 else Vector((1, 0, 0))
    e1 = (e1 - ax * e1.dot(ax)).normalized()
    e2 = ax.cross(e1)
    bars = spokes // 2
    for k in range(bars):
        a = math.pi * k / bars
        v = e1 * math.cos(a) + e2 * math.sin(a)
        beam(bm, c - v * spoke_r, c + v * spoke_r, spoke_w, spoke_t, up=ax)
    cylinder(bm, c - ax * hub_w / 2, c + ax * hub_w / 2, hub_r, seg=20)


def cylinder(bm, p0, p1, r0, r1=None, seg=16, caps=True):
    """Cylinder / cone frustum from p0 (radius r0) to p1 (radius r1)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    m = Matrix.Translation((p0 + p1) / 2) @ _frame(d)
    bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=seg, radius1=r0,
                          radius2=r0 if r1 is None else r1, depth=d.length, matrix=m)


def sphere(bm, center, r, seg=16, rings=8, scale=(1, 1, 1)):
    m = Matrix.Translation(Vector(center)) @ Matrix.Diagonal((*scale, 1))
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r, matrix=m)


def slab(bm, corners, normal, thickness):
    """Flat plate (fins etc.): 4 corner points in order, extruded +-thickness/2 along `normal`."""
    n = Vector(normal).normalized() * thickness / 2
    a = [bm.verts.new(Vector(c) + n) for c in corners]
    b = [bm.verts.new(Vector(c) - n) for c in corners]
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((a[i], b[i], b[j], a[j]))


def torus(bm, center, axis, R, rr, ra=None, seg=40, seg2=12):
    """Ring around `axis`: centre-line radius R, cross-section radii rr (radial) and ra (along the axis)."""
    ra = rr if ra is None else ra
    c, ax = Vector(center), Vector(axis).normalized()
    e1 = ax.orthogonal().normalized()
    e2 = ax.cross(e1)
    rings = []
    for i in range(seg):
        u = 2 * math.pi * i / seg
        radial = e1 * math.cos(u) + e2 * math.sin(u)
        rings.append([bm.verts.new(c + radial * (R + rr * math.cos(2 * math.pi * j / seg2))
                                   + ax * (ra * math.sin(2 * math.pi * j / seg2))) for j in range(seg2)])
    for i in range(seg):
        a, b = rings[i], rings[(i + 1) % seg]
        for j in range(seg2):
            k = (j + 1) % seg2
            bm.faces.new((a[j], b[j], b[k], a[k]))


def _round_corners(pts, bend, steps):
    if len(pts) < 3 or bend <= 0:
        return pts
    out = [pts[0]]
    for i in range(1, len(pts) - 1):
        a, p, c = pts[i - 1], pts[i], pts[i + 1]
        d = min(bend, (a - p).length / 2, (c - p).length / 2)
        q0 = p + (a - p).normalized() * d
        q1 = p + (c - p).normalized() * d
        for s in range(steps + 1):
            t = s / steps
            out.append(q0 * (1 - t) ** 2 + p * 2 * t * (1 - t) + q1 * t * t)
    out.append(pts[-1])
    return out


def tube(bm, pts, r, seg=12, bend=0.18, steps=6, caps=True):
    """Round tube swept along a polyline, corners bent with radius ~`bend`."""
    path = _round_corners([Vector(p) for p in pts], bend, steps)
    clean = [path[0]]
    for p in path[1:]:
        if (p - clean[-1]).length > 1e-4:
            clean.append(p)
    path = clean
    n = (path[1] - path[0]).normalized().orthogonal().normalized()
    rings = []
    for i, p in enumerate(path):
        if i == 0:
            t = (path[1] - path[0]).normalized()
        elif i == len(path) - 1:
            t = (path[i] - path[i - 1]).normalized()
        else:
            t = ((path[i] - path[i - 1]).normalized() + (path[i + 1] - path[i]).normalized()).normalized()
        n = (n - t * n.dot(t)).normalized()
        b = t.cross(n)
        rings.append([bm.verts.new(p + (n * math.cos(2 * math.pi * k / seg) + b * math.sin(2 * math.pi * k / seg)) * r)
                      for k in range(seg)])
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(seg):
            j = (k + 1) % seg
            bm.faces.new((a[k], a[j], b[j], b[k]))
    if caps:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])


def ghost(name, coll, kind, **kw):
    """Wireframe reference object (physics parts, ground) that never exports."""
    bm = bmesh.new()
    if kind == "box":
        box(bm, kw["center"], kw["size"])
    elif kind == "cyl":
        cylinder(bm, kw["p0"], kw["p1"], kw["r"], seg=32)
    elif kind == "sphere":
        sphere(bm, kw["center"], kw["r"], seg=24, rings=12)
    elif kind == "plane":
        sx, sy = kw["size"]
        bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=1.0,
                              matrix=Matrix.Translation(Vector(kw["center"])) @ Matrix.Diagonal((sx / 2, sy / 2, 1, 1)))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    if kind != "plane":
        wire = ob.modifiers.new("Wire", "WIREFRAME")  # renders as an outline in any engine
        wire.thickness = 0.03
        me.materials.append(material("TRT_Ghost", rgb(255, 110, 0)))
    ob["trt_ghost"] = True
    return ob


def robloxian(name, coll, at=(0, 0, 0), turn=0.0):
    """Stand-in Roblox character for scale (blocky, ~5.2 studs tall, feet at `at`, facing -Y turned by `turn`
    degrees). Approximate default body, not measured in Studio. Reference only; never exported."""
    bm = bmesh.new()
    for c, s in (((-0.5, 0, 1.0), (1, 1, 2)), ((0.5, 0, 1.0), (1, 1, 2)),     # legs
                 ((0, 0, 3.0), (2, 1, 2)),                                    # torso
                 ((-1.5, 0, 3.0), (1, 1, 2)), ((1.5, 0, 3.0), (1, 1, 2)),     # arms
                 ((0, 0, 4.6), (1.2, 1.2, 1.2))):                             # head
        box(bm, c, s)
    box(bm, (0, -0.62, 4.75), (0.7, 0.05, 0.25))                              # eyes strip: shows the front
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(turn), 3, "Z"))
    bmesh.ops.translate(bm, verts=bm.verts, vec=Vector(at))
    ob = finish(name, bm, coll, material("TRT_Robloxian", rgb(235, 225, 205), 0.9), smooth=False)
    ob["trt_ghost"] = True
    return ob
