"""Nuke: a cartoon round-bellied bomb (Brice's photo of a yellow desk model, 2026-10-12), about as long as a Roblox
character is tall (5.8 studs nose to tail). Lies along +X (nose forward), resting on its straps; origin = the ground
point under the middle of the body.
Pieces: Nuke_Body (yellow: body, nose dome, tail box + fins), Nuke_Trim (black: nose collar + lugs, straps, top
lug), Nuke_Metal (silver: bolts, shackle, antennas, tail struts), Nuke_Lights_Glow (red lights, Neon).
"""
import math

import bmesh
from mathutils import Euler, Vector

AZ = 1.38  # axis height: the straps touch the ground
PREVIEW = {"target": (0.4, 0, 1.5), "angle_dist": 13, "side_scale": 9}

YELLOW = (248, 216, 64)
BLACK = (32, 34, 38)
SILVER = (196, 198, 204)
RED = (255, 45, 45)

# body outline (x, radius), nose -> tail; smoothed by kit.spline
OUTLINE = [(2.42, 0.98), (2.25, 1.12), (1.95, 1.22), (1.35, 1.30), (0.65, 1.32), (-0.05, 1.27),
           (-0.75, 1.12), (-1.35, 0.88), (-1.80, 0.64), (-2.15, 0.50), (-2.40, 0.42)]
DOME = [(2.56, 0.58), (2.70, 0.55), (2.82, 0.43), (2.89, 0.24), (2.91, 0.0)]
TAIL_X0, TAIL_X1, H, T = -1.60, -2.88, 1.22, 0.07  # tail box: front, back, half size, sheet thickness
STRAPS = (0.80, 0.05)  # strap centres (x)
SEG = 48


def _radius(curve, x):
    for a, b in zip(curve, curve[1:]):
        if b.x <= x <= a.x:
            t = (a.x - x) / (a.x - b.x) if a.x != b.x else 0.0
            return a.y + (b.y - a.y) * t
    return curve[0].y if x > curve[0].x else curve[-1].y


def build(kit, coll, ghosts):
    yellow = kit.material("Nuke_Yellow", kit.rgb(*YELLOW), 0.45)
    black = kit.material("Nuke_Black", kit.rgb(*BLACK), 0.5)
    silver = kit.material("Nuke_Silver", kit.rgb(*SILVER), 0.3, 0.6)
    red = kit.material("Nuke_Red", kit.rgb(*RED), 0.4)
    curve = kit.spline(OUTLINE, 6)
    C = Vector((0, 0, AZ))

    def r(x):
        return _radius(curve, x)

    def radial(ang):
        """Unit vector out from the axis; ang in degrees, 0 = up, 90 = toward -Y (the side facing the viewer)."""
        a = math.radians(ang)
        return Vector((0, -math.sin(a), math.cos(a)))

    def at(x, ang, dr=0.0):
        return C + Vector((x, 0, 0)) + radial(ang) * (r(x) + dr)

    # --- yellow: body, nose dome, tail box with diagonal fins
    bm = bmesh.new()
    kit.lathe(bm, [(OUTLINE[0][0], 0)] + [(p.x, p.y) for p in curve] + [(OUTLINE[-1][0], 0)], C, seg=SEG)
    dome = kit.spline(DOME, 4)
    kit.lathe(bm, [(DOME[0][0], 0)] + [(p.x, max(0.0, p.y)) for p in dome[:-1]] + [(DOME[-1][0], 0)], C, seg=SEG)
    xm, d = (TAIL_X0 + TAIL_X1) / 2, TAIL_X0 - TAIL_X1
    for s in (-1, 1):
        kit.box(bm, (xm, 0, AZ + s * (H - T / 2)), (d, 2 * H, T))
        kit.box(bm, (xm, s * (H - T / 2), AZ), (d, T, 2 * H - 2 * T))
    diag = 2 * (H - T) * math.sqrt(2) - 0.02
    for s in (-1, 1):
        kit.box(bm, (xm, 0, AZ), (d - 0.02, T, diag), rot=Euler((s * math.radians(45), 0, 0)))
    kit.finish("Nuke_Body", bm, coll, yellow, smooth="auto", angle=30, bevel=0.02)

    # --- black: nose collar + 4 lugs, two straps, top lug
    bm = bmesh.new()
    kit.lathe(bm, [(2.40, 0.56), (2.40, 1.00), (2.60, 1.03), (2.68, 1.00), (2.72, 0.92), (2.73, 0.70),
                   (2.70, 0.56)], C, seg=SEG, closed=True)
    for ang in (45, 135, 225, 315):
        kit.box(bm, C + Vector((2.66, 0, 0)) + radial(ang) * 0.98, (0.16, 0.30, 0.26),
                rot=Euler((math.radians(ang), 0, 0)))
    for xc in STRAPS:
        x0, x1 = xc + 0.13, xc - 0.13
        kit.lathe(bm, [(x0, r(x0) - 0.04), (x0, r(x0) + 0.055), (x1, r(x1) + 0.055), (x1, r(x1) - 0.04)], C,
                  seg=SEG, closed=True)
    lug_x = sum(STRAPS) / 2
    lug_top = AZ + r(lug_x) + 0.18
    kit.box(bm, (lug_x, 0, lug_top - 0.12), (1.05, 0.46, 0.24))
    kit.finish("Nuke_Trim", bm, coll, black, smooth="auto", angle=30, bevel=0.02)

    # --- silver: lug bolts, top shackle, antennas, body bolts, tail struts
    bm = bmesh.new()
    for ang in (45, 135, 225, 315):
        p = C + radial(ang) * 0.98
        kit.cylinder(bm, p + Vector((2.72, 0, 0)), p + Vector((2.79, 0, 0)), 0.065, seg=12)
    kit.rect_loop(bm, (lug_x, 0, lug_top + 0.16), (0, 0, 1), (1, 0, 0), 0.40, 0.36, 0.06)
    for x, ang in ((1.55, 0), (0.95, 125), (0.95, -125)):
        a = math.radians(ang)
        side = Vector((0, -math.cos(a), -math.sin(a)))
        out = (radial(ang) + Vector((0.35, 0, 0))).normalized()
        a0 = at(x, ang, -0.04) - side * 0.08
        b0 = a0 + side * 0.16
        kit.tube(bm, [a0, a0 + out * 0.58, b0 + out * 0.58, b0], 0.028, seg=8, bend=0.06, steps=4)
    for x in (2.22, 2.10):
        kit.cylinder(bm, at(x, 60, -0.03), at(x, 60, 0.04), 0.045, seg=12)
    for ang in (0, 90, 180, 270):
        tip = C + Vector((TAIL_X0 + 0.03, 0, 0)) + radial(ang) * (H - T / 2)
        kit.cylinder(bm, at(-0.55, ang, -0.03), tip, 0.04, seg=10)
    kit.finish("Nuke_Metal", bm, coll, silver, smooth="auto", angle=40)

    # --- red lights (Neon in the game)
    bm = bmesh.new()
    for x in (1.98, 1.86):
        kit.cylinder(bm, at(x, 60, -0.03), at(x, 60, 0.045), 0.05, seg=12)
    kit.finish("Nuke_Lights_Glow", bm, coll, red, smooth="auto", angle=40)

    kit.robloxian("Scale_Robloxian", ghosts, at=(0.3, 3.2, 0))  # behind the bomb: head and shoulders show over it
