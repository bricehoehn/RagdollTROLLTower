"""Grapple hook, remade from Brice's photo (2026-10-13): a black grappling gun: a thicker back end, a long barrel,
a muzzle collar with two thin red rings behind it, a pistol grip with trigger and guard, and a three-prong hook
sticking out of the muzzle, its prongs curling back with arrow tips. A held item (Tool).
Origin = the grip: where the hand closes on the handle; the gun points +Y (forward), +Z up. 3.6 long with the hook.
Pieces: Grapple_Body (black: body, barrel, collar, grip, guard, trigger), Grapple_Accent (red: the two rings),
Grapple_Hook (black: shaft + three prongs, its own mesh so the game can fire it out on a rope).
"""
import math

import bmesh
from mathutils import Euler, Vector

PREVIEW = {"target": (0, 1.0, 0.35), "angle_dist": 6, "side_scale": 5,
           "closeups": [("hook", (0, 2.65, 0.42), 35, 15, 1.6)]}

BLACK = (30, 31, 36)
RED = (205, 32, 36)

AXIS_Z = 0.42           # barrel axis height above the grip
BACK_Y = -0.5           # back end
MUZZLE_Y = 2.4          # front face of the muzzle collar
HUB_Y = 2.8             # where the prongs leave the shaft
FWD = Vector((0, 1, 0))
# body outline along the barrel (y, radius): end cap, thick rear, step down to the barrel, muzzle collar
PROFILE = [(BACK_Y, 0.0), (BACK_Y, 0.15), (BACK_Y + 0.02, 0.19), (BACK_Y + 0.06, 0.2), (0.5, 0.2), (0.55, 0.17),
           (0.6, 0.14), (2.08, 0.14), (2.1, 0.17), (2.14, 0.18), (MUZZLE_Y - 0.04, 0.18), (MUZZLE_Y, 0.16),
           (MUZZLE_Y, 0.09), (MUZZLE_Y - 0.04, 0.08), (MUZZLE_Y - 0.04, 0.0)]


def _prong(kit, bm, hub, out, R=0.16, sweep=215, seg=18):
    """A prong leaving the hub forward, curling out and back toward the gun (a circle arc of radius R in the plane
    of `out` and forward), tapering, with a four-sided arrow tip."""
    pts, tang = [], None
    for k in range(seg + 1):
        a = math.radians(sweep * k / seg)
        pts.append(hub + out * (R * (1 - math.cos(a))) + FWD * (R * math.sin(a)))
        tang = (out * math.sin(a) + FWD * math.cos(a)).normalized()
    kit.tube(bm, pts, 0.04, seg=10, bend=0)
    tip_base = pts[-1] - tang * 0.02
    kit.cylinder(bm, tip_base, tip_base + tang * 0.15, 0.075, 0.0, seg=4)


def build(kit, coll, ghosts):
    black = kit.material("Grapple_Black", kit.rgb(*BLACK), 0.45)
    red = kit.material("Grapple_Red", kit.rgb(*RED), 0.45)
    axis = Vector((0, 0, AXIS_Z))

    body = bmesh.new()
    kit.lathe(body, PROFILE, axis, FWD, seg=32)
    # pistol grip under the thick rear, raked back, with a flat end plate
    rake = Euler((math.radians(-14), 0, 0))
    kit.box(body, (0, 0, 0), (0.2, 0.3, 0.86), rot=rake)
    kit.box(body, (0, -0.1, -0.42), (0.23, 0.36, 0.06), rot=rake)
    # trigger guard (a flat loop in front of the grip) and the trigger inside it
    kit.rect_loop(body, (0, 0.34, 0.11), (0, 1, 0), (0, 0, 1), 0.38, 0.26, 0.045)
    kit.box(body, (0, 0.27, 0.13), (0.05, 0.05, 0.15), rot=Euler((math.radians(-15), 0, 0)))
    kit.finish("Grapple_Body", body, coll, black, smooth="auto", angle=35, bevel=0.012, segs=2)

    accent = bmesh.new()
    for y in (1.9, 1.98):
        kit.lathe(accent, [(y, 0.13), (y, 0.155), (y + 0.035, 0.155), (y + 0.035, 0.13)], axis, FWD, seg=32,
                  closed=True)
    kit.finish("Grapple_Accent", accent, coll, red, smooth="auto", angle=35)

    hook = bmesh.new()
    hub = axis + FWD * HUB_Y
    kit.cylinder(hook, axis + FWD * (MUZZLE_Y - 0.2), hub, 0.055, seg=14)              # shaft, into the barrel
    kit.cylinder(hook, hub - FWD * 0.1, hub + FWD * 0.02, 0.085, seg=14)               # collar the prongs leave
    kit.cylinder(hook, hub + FWD * 0.02, hub + FWD * 0.14, 0.07, 0.0, seg=14)          # pointed nose
    for k in range(3):
        a = 2 * math.pi * k / 3 + math.pi / 2  # one prong straight up
        _prong(kit, hook, hub, Vector((math.cos(a), 0, math.sin(a))))
    kit.finish("Grapple_Hook", hook, coll, black, smooth="auto", angle=40)

    kit.robloxian("Scale_Robloxian", ghosts, at=(-2.6, 0, -2.0))  # hand height = the grip
