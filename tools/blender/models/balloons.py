"""Balloons: a bunch of four (blue, red, yellow, green) on thin white strings, like Brice's photo (2026-10-12). A
holdable item: the player holds the strings and slowly rises (code later).
Origin = the grip: where the strings meet in the hand (the Tool handle goes here); +Z up. The balloons float
2.4 to 3.2 above it (each about 1.4 across, 1.75 tall), the loose string ends hang ~0.5 below.
Pieces: Balloons_Blue, Balloons_Red, Balloons_Yellow, Balloons_Green (one balloon each, with its tied knot),
Balloons_Strings (white: the four strings meeting at the grip, the loose ends; no tie bead: the hand covers the
grip, and a thin line ending in a ball is a shape Roblox moderation flags).
"""
import math

import bmesh
from mathutils import Vector

PREVIEW = {"target": (0, 0, 2.2), "angle_dist": 9, "side_scale": 7,
           "closeups": [("grip", (0, 0, 0.6), 52, 10, 3.0)]}

STRING = (236, 239, 246)
# balloon centres (from the grip), spaced so neighbours just touch (1.4 apart), the back two higher
BALLOONS = (("Blue", (35, 70, 230), (-0.75, -0.25, 3.3)),
            ("Red", (230, 35, 45), (0.75, -0.35, 3.35)),
            ("Yellow", (245, 225, 35), (-0.55, 0.85, 4.1)),
            ("Green", (45, 200, 70), (0.85, 0.9, 4.05)))
CENTRE_UP = 0.92  # knot -> widest point along the balloon's axis
KNOT = [(-0.14, 0.0), (-0.14, 0.045), (-0.1, 0.07), (-0.05, 0.075), (-0.01, 0.045)]
BODY = [(0.02, 0.04), (0.08, 0.1), (0.2, 0.28), (0.4, 0.5), (0.65, 0.64), (0.92, 0.7), (1.2, 0.68),
        (1.42, 0.58), (1.6, 0.38), (1.7, 0.18), (1.73, 0.0)]
STRING_R = 0.014


def build(kit, coll, ghosts):
    grip = Vector((0, 0, 0))
    strings = bmesh.new()
    body = kit.spline(BODY, 3)
    for i, (name, color, centre) in enumerate(BALLOONS):
        c = Vector(centre)
        d = c.normalized()  # the string pulls the knot straight toward the hand
        knot = c - d * CENTRE_UP
        bm = bmesh.new()
        kit.lathe(bm, KNOT + [(p.x, max(0.0, p.y)) for p in body[:-1]] + [(BODY[-1][0], 0.0)], knot, d, seg=32)
        kit.finish(f"Balloons_{name}", bm, coll, kit.material(f"Balloons_{name}", kit.rgb(*color), 0.25), smooth=True)

        # string: loose end below the hand -> grip -> knot, with a gentle wave
        top = knot - d * 0.14
        side = d.cross(Vector((0, 0, 1)))
        side = side.normalized() if side.length > 1e-6 else Vector((1, 0, 0))
        a = 2 * math.pi * i / len(BALLOONS) + 0.4
        tail = grip + Vector((math.cos(a) * 0.07, math.sin(a) * 0.07, -(0.42 + 0.07 * i)))
        pts = [tail, grip + (tail - grip) * 0.5 + side * 0.02]
        for k in range(21):
            t = k / 20
            pts.append(grip + (top - grip) * t + side * (math.sin(math.pi * t * 1.5 + i) * 0.05 * math.sin(math.pi * t)))
        kit.tube(strings, pts, STRING_R, seg=6, bend=0)
    kit.finish("Balloons_Strings", strings, coll, kit.material("Balloons_String", kit.rgb(*STRING), 0.7), smooth=True)

    kit.robloxian("Scale_Robloxian", ghosts, at=(-2.6, 0, -2.0))  # hand height = the grip
