"""Frying pan, from Brice's photo (2026-10-15: a black non-stick pan; "roughly same size as current fly swatter"):
3.5 long like the swatter. A held item (Tool), swung like the swatter for a BONK.
Photo elements: a wide shallow round pan, flat bottom, sides curving up and out to a rounded rolled rim; near-black
outside, a lighter matte grey cooking surface inside; a short silver metal neck riveted to the wall (two silver rivet
heads inside, by the rim); a long black handle rising ~15 degrees from the pan, slightly tapered and rounded, ending in
a flat tab with an oval hang hole.
Origin = the grip: where the hand closes on the handle; held like the swatter: handle down, pan up (+Z), the pan's
bottom (the hitting face) toward +Y, the inside toward -Y (Roblox: bottom -Z, inside +Z); the handle leans 15
degrees toward the inside side, like a real pan held up. Pan 2.0 across, 0.34 deep; the handle end is 0.6 below the
grip.
Pieces: FryingPan_Body (near-black: the pan and the handle in one mesh, so the handle is never a stand-alone long
round piece: moderation), FryingPan_Inside (matte grey cooking surface), FryingPan_Metal (silver neck + rivets).
"""
import math

import bmesh
from mathutils import Matrix, Vector

PREVIEW = {"target": (0, 0, 1.3), "angle_dist": 6, "side_scale": 5,
           "closeups": [("inside", (0, 0, 2.2), 70, 25, 3.0), ("neck", (0, 0, 1.15), 20, 35, 1.6),
                        ("handle_end", (0, 0, -0.3), 40, 10, 1.6), ("neck_side", (0, 0.23, 0.91), 0, 10, 1.3)]}

BLACK = (40, 41, 46)
GREY = (84, 86, 92)
SILVER = (198, 200, 206)

# --- built in the "pan frame": pan lying flat, opening up (+Z), centre of its bottom at the origin; handle toward -X
RIM_R = 1.0                       # rim radius (pan 2.0 across)
DEPTH = 0.34                      # bottom to rim top
WALL = 0.06                       # pan thickness
# outer profile (height, radius) from the bottom edge up to the rim top, then the inside back down (smoothed)
OUTER = [(0.0, 0.7), (0.01, 0.8), (0.04, 0.86), (0.1, 0.9), (0.2, 0.945), (0.3, 0.985), (0.33, 1.0)]
LIP = [(0.345, 0.998), (0.35, 0.985), (0.345, 0.968)]                          # rolled rim top
INNER = [(0.3, 0.935), (0.2, 0.89), (0.12, 0.85), (0.08, 0.79), (0.062, 0.7)]
SLOPE = math.radians(15)          # handle rise
NECK_X = -0.93                    # the neck leaves the pan wall here (outer wall at z ~0.2)
H0 = -1.12                        # where the handle starts (x, on the pan frame's axis line)
H_Z = 0.22                        # handle start height
H_LEN = 1.45                      # handle length along its axis (0 .. 1.1 rounded grip, then the hang tab)
GRIP_S = 0.85                     # the hand (origin) along the handle


def _profile():
    """Closed lathe profile (height, radius): bottom centre -> outer wall -> rim -> inner wall -> inner bottom centre."""
    pts = [(0.0, 0.0)]
    pts += [(p.x, p.y) for p in _smooth(OUTER + LIP + INNER)]
    pts += [(WALL, 0.0)]
    return pts


def _smooth(pts):
    from mathutils import Vector as V
    out = []
    vs = [V(p) for p in pts]
    ext = [vs[0] * 2 - vs[1]] + vs + [vs[-1] * 2 - vs[-2]]
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for s in range(3):
            t = s / 3
            out.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (3 * p1 - p0 - 3 * p2 + p3) * t * t * t))
    out.append(vs[-1])
    return out


def _inner_r(z):
    """Inside wall radius at height z (for placing the coating and the rivets)."""
    pts = [(WALL, 0.69)] + [(a, b) for a, b in reversed(INNER)] + [(0.345, 0.968)]
    for (z0, r0), (z1, r1) in zip(pts, pts[1:]):
        if z0 <= z <= z1:
            return r0 + (r1 - r0) * (z - z0) / (z1 - z0) if z1 > z0 else r0
    return pts[-1][1]


def _handle_frame():
    d = Vector((-math.cos(SLOPE), 0, math.sin(SLOPE)))     # along the handle, away from the pan
    n = Vector((math.sin(SLOPE), 0, math.cos(SLOPE)))      # the handle's "up"
    return Vector((H0, 0, H_Z)), d, n


def _handle(bm, seg=20):
    """Rounded, slightly tapered handle (flattened oval section) from s = 0 (the silver neck shows before it) to 1.14, then a
    flat oval tab with an oval hang hole to H_LEN."""
    start, d, n = _handle_frame()
    y = Vector((0, 1, 0))
    rings = []
    stations = [0.0, 0.04, 0.15, 0.35, 0.55, 0.75, 0.95, 1.08, 1.14]
    for s in stations:
        k = max(0.0, min(1.0, s / 1.14))
        hw = 0.075 + 0.03 * k                 # half width (y): 0.15 -> 0.21 wide
        hh = 0.052 + 0.006 * k                # half thickness (n)
        c = start + d * s
        ring = []
        for j in range(seg):
            a = 2 * math.pi * j / seg
            ca, sa = math.cos(a), math.sin(a)
            # superellipse (rounded rectangle): exponent 2.6
            ex = 2 / 2.6
            px = math.copysign(abs(ca) ** ex, ca) * hw
            pz = math.copysign(abs(sa) ** ex, sa) * hh
            ring.append(bm.verts.new(c + y * px + n * pz))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for j in range(seg):
            i = (j + 1) % seg
            bm.faces.new((a[j], a[i], b[i], b[j]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    # the hang tab: a flat stadium ring (outer 0.21 wide, rounded far end) with an oval hole, as thick as the handle end
    t0, t1 = 1.06, H_LEN
    half_t = 0.058  # as thick as the handle's end: flush

    def stadium(hw, s0, s1, steps=10):
        """Outline in (s, w): straight sides from s0, a half circle of radius hw ending at s1; plus a flat start."""
        pts = [(s0, -hw)]
        cx = s1 - hw
        for i in range(steps + 1):
            a = -math.pi / 2 + math.pi * i / steps
            pts.append((cx + hw * math.cos(a), hw * math.sin(a)))
        pts.append((s0, hw))
        # back along the flat start (same count as the hole outline below)
        return pts

    def hole(hw, s0, s1, steps=10):
        pts = []
        c0, c1 = s0 + hw, s1 - hw
        for i in range(steps + 1):  # far end half circle
            a = -math.pi / 2 + math.pi * i / steps
            pts.append((c1 + hw * math.cos(a), hw * math.sin(a)))
        for i in range(steps + 1):  # near end half circle
            a = math.pi / 2 + math.pi * i / steps
            pts.append((c0 + hw * math.cos(a), hw * math.sin(a)))
        return pts

    outer = stadium(0.105, t0, t1)
    inner = hole(0.04, 1.17, 1.37)
    # resample both outlines to the same count so a rim band can join them
    outer = _resample(outer, 40)
    inner = _resample(inner, 40)
    rings = []
    for pts, off in ((outer, -half_t), (outer, half_t), (inner, half_t), (inner, -half_t)):
        rings.append([bm.verts.new(start + d * s + y * w + n * off) for s, w in pts])
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)):
        for j in range(40):
            i = (j + 1) % 40
            bm.faces.new((rings[a][j], rings[a][i], rings[b][i], rings[b][j]))


def _resample(pts, count):
    """Even resample of a closed (s, w) outline to `count` points, starting nearest angle 0 (the far end)."""
    vs = [Vector((p[0], p[1])) for p in pts]
    lens = [(vs[(i + 1) % len(vs)] - vs[i]).length for i in range(len(vs))]
    total = sum(lens)
    # start where the outline is furthest along s, so outer and inner outlines line up
    start = max(range(len(vs)), key=lambda i: vs[i].x - abs(vs[i].y) * 0.01)
    order = vs[start:] + vs[:start]
    lens = lens[start:] + lens[:start]
    out, acc, i = [], 0.0, 0
    for k in range(count):
        target = total * k / count
        while acc + lens[i] < target:
            acc += lens[i]
            i += 1
        t = (target - acc) / lens[i] if lens[i] else 0
        p = order[i].lerp(order[(i + 1) % len(order)], t)
        out.append((p.x, p.y))
    # both outlines must run the same way round
    area = sum(out[j][0] * out[(j + 1) % count][1] - out[(j + 1) % count][0] * out[j][1] for j in range(count))
    return out if area > 0 else [out[0]] + list(reversed(out[1:]))


def _placement():
    """Pan frame -> final (held) frame: handle down, pan up, inside toward -Y, the grip at the origin."""
    R = Matrix(((0, -1, 0), (0, 0, -1), (1, 0, 0))).to_4x4()  # x -> z, y -> -x, z -> -y
    start, d, _ = _handle_frame()
    grip = R @ (start + d * GRIP_S)
    return Matrix.Translation(-grip) @ R


def build(kit, coll, ghosts):
    black = kit.material("FryingPan_Black", kit.rgb(*BLACK), 0.4)
    grey = kit.material("FryingPan_Grey", kit.rgb(*GREY), 0.8)
    silver = kit.material("FryingPan_Silver", kit.rgb(*SILVER), 0.25, 0.8)
    M = _placement()

    def place(bm):
        bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
        return bm

    # body: the pan (closed solid of revolution about +Z) + the handle, one mesh
    body = bmesh.new()
    kit.lathe(body, _profile(), (0, 0, 0), (0, 0, 1), seg=48)
    _handle(body)
    kit.finish("FryingPan_Body", place(body), coll, black, smooth="auto", angle=35)

    # cooking surface: a thin matte layer on the inside bottom and up the wall to just under the rim. Only ~0.01 above
    # the body's inner floor: in Roblox the two crossed and the body showed through half the grey on the pedestal
    # (Brice, 2026-10-16). The place's copy (ServerStorage.Art.FryingPan) has FryingPan_Inside moved 0.05 toward the
    # opening; a re-export needs the same (lift this layer ~0.05) or that move again.
    inside = bmesh.new()
    up = [(WALL + 0.002, 0.0), (WALL + 0.002, 0.68)]
    for z in (0.08, 0.12, 0.2, 0.26, 0.3):
        up.append((z, _inner_r(z) - 0.004))
    down = [(z + 0.008, r - 0.008) for z, r in reversed(up[1:])]
    kit.lathe(inside, up + down + [(WALL + 0.01, 0.0)], (0, 0, 0), (0, 0, 1), seg=48)
    kit.finish("FryingPan_Inside", place(inside), coll, grey, smooth="auto", angle=35)

    # metal: the neck strip from the pan wall into the handle, and two rivet heads inside by the rim
    metal = bmesh.new()
    start, d, n = _handle_frame()
    a = Vector((NECK_X + 0.01, 0, 0.2))  # starts inside the wall (outer face ~0.945)
    b = start + d * 0.08
    kit.beam(metal, a, b, 0.11, 0.035, up=n)
    for side in (-1, 1):
        z = 0.24
        r = _inner_r(z)
        kit.sphere(metal, (-r + 0.01, side * 0.07, z), 0.032, seg=12, rings=6, scale=(0.55, 1, 1))
    kit.finish("FryingPan_Metal", place(metal), coll, silver, smooth=True)

    kit.robloxian("Scale_Robloxian", ghosts, at=(-3.4, 0, -2.0))  # hand height = the grip; clear of the 2.0-wide pan
