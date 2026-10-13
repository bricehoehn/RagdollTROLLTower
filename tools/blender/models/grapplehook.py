"""Grapple hook: a chunky cartoon grappling gun with a three-claw hook in its barrel (Brice, 2026-10-13: "a grapple
hook in blender"; the reference sells a Grapple Hook on a lobby pedestal). A held item (Tool).
Origin = the grip: where the hand closes on the handle; the gun points +Y (forward), +Z up. 3.4 long with the hook,
1.3 tall from the grip's bottom to the reel's top.
Pieces: Grapple_Body (charcoal: barrel housing, muzzle ring, angular grip, trigger guard), Grapple_Accent (orange:
reel drum, stripes, trigger), Grapple_Rope (cream: rope wound on the reel), Grapple_Hook (silver: the hook's shaft
and three curved pointed claws, one mesh; no thin line ending in a ball, a shape Roblox moderation flags).
"""
import math

import bmesh
from mathutils import Euler, Vector

PREVIEW = {"target": (0, 0.8, 0.4), "angle_dist": 7, "side_scale": 5,
           "closeups": [("hook", (0, 2.4, 0.55), 35, 15, 2.2)]}

CHARCOAL = (52, 56, 64)
ORANGE = (255, 140, 30)
CREAM = (238, 226, 196)
SILVER = (200, 204, 212)

AXIS_Z = 0.62  # barrel axis height above the grip
BACK_Y, FRONT_Y = -0.75, 1.55  # housing back and front (muzzle face)


def _claw(bm, base, out, back, seg=16, ring=12):
    """A curved claw from `base`, curling outward (`out`) and back toward the gun (`back`), one smooth tube tapering
    to a point."""
    pts = []
    for k in range(seg + 1):
        t = k / seg
        a = math.pi * 0.85 * t  # sweeps out and around
        pts.append(base + out * (math.sin(a) * 0.42) + back * ((1 - math.cos(a)) * 0.26 - 0.08 * t))
    n = out.cross(back).normalized()  # the claw curls in the plane of out and back
    rings = []
    for k, p in enumerate(pts[:-1]):
        d = (pts[k + 1] - pts[k - 1] if k > 0 else pts[1] - pts[0]).normalized()
        u = n.cross(d).normalized()
        r = 0.08 * (1 - k / seg) + 0.006
        rings.append([bm.verts.new(p + (u * math.cos(2 * math.pi * j / ring) + n * math.sin(2 * math.pi * j / ring)) * r)
                      for j in range(ring)])
    for a, b in zip(rings, rings[1:]):
        for j in range(ring):
            i = (j + 1) % ring
            bm.faces.new((a[j], a[i], b[i], b[j]))
    tip = bm.verts.new(pts[-1])
    for j in range(ring):
        bm.faces.new((rings[-1][j], rings[-1][(j + 1) % ring], tip))
    bm.faces.new(list(reversed(rings[0])))


def build(kit, coll, ghosts):
    charcoal = kit.material("Grapple_Charcoal", kit.rgb(*CHARCOAL), 0.55)
    orange = kit.material("Grapple_Orange", kit.rgb(*ORANGE), 0.5)
    cream = kit.material("Grapple_Cream", kit.rgb(*CREAM), 0.85)
    silver = kit.material("Grapple_Silver", kit.rgb(*SILVER), 0.3, 0.7)
    fwd = Vector((0, 1, 0))

    body = bmesh.new()
    # housing: a rounded box along the barrel (bevelled by the modifier), slightly taller at the back
    kit.box(body, (0, (BACK_Y + FRONT_Y - 0.25) / 2, AXIS_Z), (0.62, FRONT_Y - 0.25 - BACK_Y, 0.66))
    # barrel: a round tube to the muzzle with a thick muzzle ring
    kit.lathe(body, [(0.0, 0.26), (0.2, 0.26), (0.24, 0.31), (0.36, 0.31), (0.4, 0.27)],
              center=(0, FRONT_Y - 0.4, AXIS_Z), axis=fwd, seg=28)
    kit.ring(body, (0, FRONT_Y, AXIS_Z), fwd, 0.27, 0.13, 0.06, seg=28)  # the muzzle face (hollow)
    # grip: angular, raked back, from under the housing down past the hand
    rake = Euler((math.radians(-14), 0, 0))
    kit.box(body, (0, -0.08, -0.05), (0.36, 0.5, 1.15), rot=rake)
    kit.box(body, (0, -0.18, -0.62), (0.42, 0.62, 0.14), rot=rake)  # flared end plate (flat, not a knob)
    # trigger guard: a flat loop in front of the grip
    kit.rect_loop(body, (0, 0.4, 0.14), (0, 1, 0), (0, 0, 1), 0.6, 0.4, 0.1)
    kit.finish("Grapple_Body", body, coll, charcoal, smooth="auto", angle=40, bevel=0.05, segs=2)

    accent = bmesh.new()
    # reel drum on top, across the housing, with side plates
    reel_c = Vector((0, -0.15, AXIS_Z + 0.48))
    kit.cylinder(accent, reel_c - Vector((0.36, 0, 0)), reel_c + Vector((0.36, 0, 0)), 0.2, seg=28)
    for s in (-1, 1):
        kit.cylinder(accent, reel_c + Vector((s * 0.36, 0, 0)), reel_c + Vector((s * 0.42, 0, 0)), 0.34, seg=32)
    # stripes round the housing and the barrel
    kit.box(accent, (0, 0.7, AXIS_Z), (0.66, 0.1, 0.7))
    kit.lathe(accent, [(0.0, 0.275), (0.08, 0.275)], center=(0, FRONT_Y - 0.36 + 0.02, AXIS_Z), axis=fwd, seg=28)
    # trigger
    kit.box(accent, (0, 0.3, 0.16), (0.1, 0.12, 0.28), rot=Euler((math.radians(-10), 0, 0)))
    kit.finish("Grapple_Accent", accent, coll, orange, smooth="auto", angle=40, bevel=0.03, segs=2)

    rope = bmesh.new()
    for k in range(5):  # the wound rope: rings across the drum
        x = -0.28 + k * 0.14
        kit.torus(rope, reel_c + Vector((x, 0, 0)), (1, 0, 0), 0.24, 0.06, seg=28, seg2=8)
    kit.finish("Grapple_Rope", rope, coll, cream, smooth=True)

    hook = bmesh.new()
    tip = Vector((0, FRONT_Y + 0.75, AXIS_Z))
    kit.cylinder(hook, (0, FRONT_Y - 0.3, AXIS_Z), tip, 0.11, seg=16)          # shaft (runs into the barrel)
    kit.lathe(hook, [(0.0, 0.11), (0.08, 0.17), (0.2, 0.17), (0.3, 0.0)], center=tip - fwd * 0.08, axis=fwd, seg=20)
    for k in range(3):
        a = 2 * math.pi * k / 3 + math.pi / 2
        out = Vector((math.cos(a), 0, math.sin(a)))
        _claw(hook, tip + out * 0.1 - fwd * 0.02, out, -fwd)
    kit.finish("Grapple_Hook", hook, coll, silver, smooth=True)

    kit.robloxian("Scale_Robloxian", ghosts, at=(-2.0, 0, -2.0))  # hand height = the grip
