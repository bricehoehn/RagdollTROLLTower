"""Magic carpet (Brice's reference picture, 2026-10-12): purple, gold rolled edge, a border of diamonds, blue gems,
swirls, gold tassels streaming back in the wind, the front (+X) curled up. Just big enough for a Roblox character
sitting on it with straight legs (footprint 2.5 x 4 studs with the arms; Brice: "only large enough for a player to
sit fitting on it"): flat part 3.6 long x 4.4 wide, the curl ~0.9 high.
Origin = the middle of the flat top surface (the carpet's top is z = 0); the rider faces +X (toward the curl).
Pieces: Carpet_Body (purple), Carpet_Trim (gold: rolled edge, border line, gem rims, tassels: the tassels are
merged here on purpose, never their own mesh), Carpet_Swirls (light purple), Carpet_Gems (blue),
Carpet_DiamondsRed, Carpet_DiamondsTeal.
"""
import math

import bmesh
from mathutils import Vector

LF, W, T = 3.6, 4.4, 0.12          # flat length, width, thickness
R0, R1, CURL = 0.5, 0.36, 1.2      # curl: start / end radius, how far it rolls (in half turns: 1.2 x 180 degrees)
EDGE_R = 0.09                      # gold rolled edge (tube radius)
LINE_IN, LINE_W = 0.42, 0.06       # gold border line: inset from the edge, width
DIA_IN, DIA_STEP = 0.24, 0.34      # diamonds: inset, spacing
DIA_END = 0.6                      # diamond rows stop this far from the corners
WIND = Vector((-1, 0, 0))          # the carpet flies +X: the tassels stream back
PREVIEW = {"target": (0.4, 0, 0.9), "angle_dist": 9, "side_scale": 7,
           "closeups": [("tassel_front", (1.6, -2.6, 0.7), 60, 20, 2.6), ("tassel_back", (-2.2, -2.5, 0.0), 140, 20, 2.6),
                        ("top", (0.2, 0, 0), 90, 80, 8)]}

PURPLE = (124, 78, 208)
SWIRL = (178, 136, 238)
GOLD = (246, 172, 44)
BLUE = (70, 178, 246)
RED = (236, 52, 74)
TEAL = (52, 206, 186)


def _path():
    """Centre line of the sheet: [(u, x, z, phi)], u = length along it; flat to u = LF, then the curl."""
    pts, u, x, z, phi = [], 0.0, -LF / 2, -T / 2, 0.0
    du = 0.1
    while u < LF - 1e-9:
        pts.append((u, x, z, 0.0))
        u, x = u + du, x + du
    pts.append((LF, LF / 2, z, 0.0))
    u, x = LF, LF / 2
    phi_max = CURL * math.pi
    ds = 0.02
    while phi < phi_max:
        rad = R0 - (R0 - R1) * phi / phi_max
        phi += ds / rad
        x += math.cos(phi) * ds
        z += math.sin(phi) * ds
        u += ds
        if len(pts) and (u - pts[-1][0]) >= 0.06:
            pts.append((u, x, z, phi))
    return pts


PATH = _path()
LT = PATH[-1][0]  # total length along the carpet


def _at(u):
    u = max(0.0, min(LT, u))
    for a, b in zip(PATH, PATH[1:]):
        if a[0] <= u <= b[0]:
            t = (u - a[0]) / (b[0] - a[0]) if b[0] > a[0] else 0.0
            return tuple(a[i] + (b[i] - a[i]) * t for i in range(1, 4))
    return PATH[-1][1:]


def surf(u, v, off=0.0):
    """Point on the carpet: u along it, v across (+Y), off above the top surface (negative: into it)."""
    x, z, phi = _at(u)
    h = T / 2 + off
    return Vector((x - math.sin(phi) * h, v, z + math.cos(phi) * h))


def ribbon(bm, uv, width, lift, height, closed=False):
    """Flat strip lying on the top surface along the (u, v) polyline `uv`."""
    uv = [Vector(p) for p in uv]
    n = len(uv)
    rows = []
    for i in range(n):
        a = uv[(i - 1) % n] if (closed or i > 0) else uv[i]
        b = uv[(i + 1) % n] if (closed or i < n - 1) else uv[i]
        d = (b - a).normalized()
        p = Vector((-d.y, d.x)) * width / 2
        rows.append([bm.verts.new(surf(q.x, q.y, h)) for q, h in ((uv[i] - p, lift), (uv[i] + p, lift),
                                                                    (uv[i] + p, lift + height),
                                                                    (uv[i] - p, lift + height))])
    for i in range(n if closed else n - 1):
        r0, r1 = rows[i], rows[(i + 1) % n]
        for k in range(4):
            j = (k + 1) % 4
            bm.faces.new((r0[k], r0[j], r1[j], r1[k]))
    if not closed:
        bm.faces.new(list(reversed(rows[0])))
        bm.faces.new(rows[-1])


def _line(a, b, step=0.1):
    a, b = Vector(a), Vector(b)
    k = max(1, int((b - a).length / step))
    return [a.lerp(b, i / k) for i in range(k + 1)]


def _ellipse(c, a, b, seg=32):
    return [(c[0] + a * math.cos(2 * math.pi * i / seg), c[1] + b * math.sin(2 * math.pi * i / seg)) for i in range(seg)]


def _fluted(bm, profile, origin, axis, seg=48, flutes=16, amp=0.12):
    """Like kit.lathe, with `flutes` ridges running along the axis (a tassel's strands)."""
    o, ax = Vector(origin), Vector(axis).normalized()
    e1 = Vector((0, 0, 1)) if abs(ax.z) < 0.9 else Vector((1, 0, 0))
    e1 = (e1 - ax * e1.dot(ax)).normalized()
    e2 = ax.cross(e1)
    rings = []
    for t, r in profile:
        p = o + ax * t
        if r < 1e-6:
            rings.append([bm.verts.new(p)])
            continue
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            rr = r * (1 + amp * math.cos(flutes * a))
            ring.append(bm.verts.new(p + (e1 * math.cos(a) + e2 * math.sin(a)) * rr))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(seg):
            j = (k + 1) % seg
            if len(a) == 1:
                bm.faces.new((a[0], b[k], b[j]))
            elif len(b) == 1:
                bm.faces.new((a[k], a[j], b[0]))
            else:
                bm.faces.new((a[k], a[j], b[j], b[k]))


def _tassel(kit, bm, base, out):
    """Gold tassel like the reference: cord, round knob, rounded head, a tie band, a skirt of strands (0.88 long),
    pointing along `out` from `base`."""
    o = Vector(out).normalized()
    kit.cylinder(bm, base, base + o * 0.16, 0.03, seg=8)
    kit.sphere(bm, base + o * 0.2, 0.075, seg=16, rings=8)
    kit.lathe(bm, [(0.27, 0.0), (0.275, 0.05), (0.29, 0.09), (0.32, 0.115), (0.36, 0.13), (0.42, 0.135),
                   (0.44, 0.0)], base, o, seg=24)
    kit.lathe(bm, [(0.425, 0.13), (0.425, 0.15), (0.475, 0.15), (0.475, 0.13)], base, o, seg=24, closed=True)
    _fluted(bm, [(0.46, 0.0), (0.46, 0.125), (0.5, 0.138), (0.6, 0.145), (0.72, 0.155), (0.82, 0.165),
                 (0.86, 0.15), (0.875, 0.09), (0.88, 0.0)], base, o)


def _swirl(c, turn, dirn, size, tail=2.4):
    """A curl: a spiral from the centre out (1.2 turns), then a tail sweeping away."""
    pts = []
    for i in range(41):
        t = i / 40
        ang = turn + dirn * t * 2.4 * math.pi
        rad = size * (0.12 + 0.88 * t)
        pts.append((c[0] + math.cos(ang) * rad, c[1] + math.sin(ang) * rad))
    end = Vector(pts[-1])
    tang = (end - Vector(pts[-2])).normalized()
    side = Vector((-tang.y, tang.x)) * dirn
    for i in range(1, 15):
        t = i / 14
        p = end + tang * (t * size * tail) - side * (math.sin(t * math.pi) * size * 0.6)
        pts.append((p.x, p.y))
    return pts


def build(kit, coll, ghosts):
    mats = {k: kit.material(f"Carpet_{k}", kit.rgb(*c), 0.55) for k, c in
            (("Purple", PURPLE), ("Swirl", SWIRL), ("Gold", GOLD), ("Blue", BLUE), ("Red", RED), ("Teal", TEAL))}
    mats["Gold"].metallic = 0.3

    # --- purple sheet: a ruled strip along the path, straight across
    bm = bmesh.new()
    rows = []
    for u, *_ in PATH:
        rows.append([bm.verts.new(surf(u, v, h)) for v, h in ((-W / 2, 0), (W / 2, 0), (W / 2, -T), (-W / 2, -T))])
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(4):
            j = (k + 1) % 4
            bm.faces.new((r0[k], r0[j], r1[j], r1[k]))
    bm.faces.new(list(reversed(rows[0])))
    bm.faces.new(rows[-1])
    kit.finish("Carpet_Body", bm, coll, mats["Purple"], smooth="auto", angle=30)

    # --- gold: rolled edge all round, border line, gem rims, tassels
    bm = bmesh.new()
    mid = -T / 2  # the edge tube runs on the sheet's middle
    e, rc = W / 2 - 0.02, 0.18  # edge line (v), corner radius
    us = [i * 0.8 for i in range(int(LF / 0.8) + 1)] + [p[0] for p in PATH[::2] if p[0] > LF + 0.05] + [LT]
    us = [u for u in us if rc < u < LT - rc]

    def arc(cu, cv, a0, a1, n=4):
        return [(cu + rc * math.cos(a0 + (a1 - a0) * i / n), cv + rc * math.sin(a0 + (a1 - a0) * i / n))
                for i in range(n + 1)]

    uv = (arc(rc, e - rc, math.pi, math.pi / 2) + [(u, e) for u in us]
          + arc(LT - rc, e - rc, math.pi / 2, 0) + arc(LT - rc, -e + rc, 0, -math.pi / 2)
          + [(u, -e) for u in reversed(us)] + arc(rc, -e + rc, -math.pi / 2, -math.pi))
    uv.append(uv[0])
    kit.tube(bm, [surf(u, v, mid) for u, v in uv], EDGE_R, seg=10, bend=0)
    li = W / 2 - LINE_IN
    for a, b in (((LINE_IN - LINE_W / 2, -li), (LINE_IN - LINE_W / 2, li)),
                 ((LT - LINE_IN + LINE_W / 2, -li), (LT - LINE_IN + LINE_W / 2, li))):
        ribbon(bm, _line(a, b), LINE_W, -0.004, 0.016)
    for s in (-1, 1):
        ribbon(bm, _line((LINE_IN - LINE_W, s * li), (LT - LINE_IN + LINE_W, s * li), 0.06), LINE_W, -0.004, 0.016)
    gems = [((LF / 2, 0), 0.55, 0.34)] + [((LF / 2 + su * 0.95, sv * 1.2), 0.26, 0.17) for su in (-1, 1) for sv in (-1, 1)]
    for c, a, b in gems:
        ribbon(bm, _ellipse(c, a + 0.04, b + 0.04), 0.07, -0.004, 0.03, closed=True)
    # tassels at the back corners and on the curl's sides, all streaming back (wind) and a little outward
    front_u = LF + R0 * 2.0  # high on the curl's sides
    for u, v, spread, droop in ((0.1, -W / 2, 0.35, 0.15), (0.1, W / 2, 0.35, 0.15),
                                (front_u, -W / 2, 0.75, 0.0), (front_u, W / 2, 0.75, 0.0)):
        side = 1 if v > 0 else -1
        _tassel(kit, bm, surf(u, v, mid), WIND + Vector((0, side * spread, -droop)))
    kit.finish("Carpet_Trim", bm, coll, mats["Gold"], smooth="auto", angle=40)

    # --- light purple swirls on the field
    bm = bmesh.new()
    for (du, dv), turn, dirn, size in (((-1.0, 0.0), 0.0, 1, 0.17), ((1.0, 0.0), math.pi, 1, 0.17),
                                       ((0, 1.15), 3.6, 1, 0.14), ((0, -1.15), 0.5, 1, 0.14),
                                       ((-0.5, 0.72), 1.0, -1, 0.12), ((0.5, -0.72), 4.0, -1, 0.12)):
        ribbon(bm, _swirl((LF / 2 + du, dv), turn, dirn, size, tail=2.0), 0.06, -0.004, 0.012)
    kit.finish("Carpet_Swirls", bm, coll, mats["Swirl"], smooth="auto", angle=40)

    # --- blue gems: low domes
    bm = bmesh.new()
    for c, a, b in gems:
        kit.sphere(bm, surf(c[0], c[1], -0.01), 1.0, seg=24, rings=8, scale=(a, b, 0.07))
    kit.finish("Carpet_Gems", bm, coll, mats["Blue"], smooth=True)

    # --- diamonds in the border band, red and teal in turn
    spots = []
    di = W / 2 - DIA_IN
    n = int((LT - 2 * DIA_END) / DIA_STEP)
    for i in range(n + 1):
        u = DIA_END + i * (LT - 2 * DIA_END) / n
        spots += [(u, -di), (u, di)]
    n = int((W - 2 * DIA_END) / DIA_STEP)
    for i in range(n + 1):
        v = -W / 2 + DIA_END + i * (W - 2 * DIA_END) / n
        spots += [(DIA_IN, v), (LT - DIA_IN, v)]
    for name, mat, pick in (("Carpet_DiamondsRed", mats["Red"], 0), ("Carpet_DiamondsTeal", mats["Teal"], 1)):
        bm = bmesh.new()
        for idx, (u, v) in enumerate(spots):
            if (idx // 2) % 2 != pick:
                continue
            along_v = abs(u - DIA_IN) < 1e-6 or abs(u - (LT - DIA_IN)) < 1e-6
            du, dv = (0.075, 0.11) if along_v else (0.11, 0.075)
            corners = [(u + du, v), (u, v + dv), (u - du, v), (u, v - dv)]
            low = [bm.verts.new(surf(a, b, -0.004)) for a, b in corners]
            high = [bm.verts.new(surf(a, b, 0.016)) for a, b in corners]
            bm.faces.new(high)
            bm.faces.new(list(reversed(low)))
            for k in range(4):
                j = (k + 1) % 4
                bm.faces.new((low[k], low[j], high[j], high[k]))
        kit.finish(name, bm, coll, mat, smooth=False)

    # seated stand-in, straight legs toward the curl, footprint centred on the flat part
    kit.robloxian("Scale_Sitter", ghosts, at=(-0.75, 0, 0), turn=90, sitting=True)
