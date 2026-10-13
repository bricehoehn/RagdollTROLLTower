"""Fly swatter, remade from Brice's photo (2026-10-13: a black plastic swatter; "the swatter should only be like
2.5 studs ... or 3 studs", then "a bit larger thicker and longer slightly"): 3.5 long. A held item (Tool).
Origin = the grip: where the hand closes on the handle, 0.5 from its end; +Z up (the paddle on top), the paddle lies
flat in the X-Z plane (faces +-Y).
Shape: a paddle 1.15 tall, 1.05 wide at the top tapering to 0.76 at the bottom, rounded top corners, a rim, and a
grid of narrow slots in 5 rows (4 cross ribs, upright bars between them); a short neck; a long flat handle ending
in a flat tab with a hang hole.
Pieces: Swatter_Body (black, everything in one mesh: a stand-alone round handle is a shape Roblox moderation flags,
so the handle is flat and merged with the paddle).
"""
import math

import bmesh

PREVIEW = {"target": (0, 0, 1.25), "angle_dist": 5.6, "side_scale": 4.5,
           "closeups": [("paddle", (0, 0, 2.42), 90, 4, 2.2)]}

BLACK = (30, 31, 36)

T = 0.075                               # plastic thickness
Z0, Z1 = 1.85, 3.0                      # paddle bottom, top
WB, WT = 0.38, 0.525                    # half widths at the bottom, top
R = 0.11                                # top corner radius
RIM = 0.055                             # rim width
ROWS, RIB = 5, 0.036                    # slot rows, cross rib width
PITCH, BAR = 0.066, 0.026               # upright bars: spacing, width
HANDLE_W, HANDLE_T = 0.14, 0.085
HANDLE_END = -0.5                       # handle end (z); the grip (origin) is 0.5 up from it
NECK_Z = 1.6                            # where the neck meets the handle


def _outline(wb, wt, z0, z1, r, steps=8):
    """(x, z) outline, counter-clockwise from the bottom right: tapered sides, square bottom corners, rounded top
    corners. Same point count for any size (so a rim can join two of them)."""
    pts = [(wb, z0)]
    for sx, a0 in ((1, 0), (-1, 90)):  # top right corner, then top left
        cx, cz = sx * (wt - r), z1 - r
        for s in range(steps + 1):
            a = math.radians(a0 + 90 * s / steps)
            pts.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    pts.append((-wb, z0))
    return pts


def _half_width(z, wb, wt, z0, z1):
    return wb + (wt - wb) * (z - z0) / (z1 - z0)


def _rim(bm, outer, inner, y0, y1):
    n = len(outer)
    rings = [[bm.verts.new((x, y, z)) for x, z in pts] for pts, y in ((outer, y0), (outer, y1), (inner, y1), (inner, y0))]
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((rings[a][i], rings[a][j], rings[b][j], rings[b][i]))


def _plate(bm, outline, y0, y1):
    """Flat plate with a convex (x, z) outline, counter-clockwise."""
    a = [bm.verts.new((x, y0, z)) for x, z in outline]
    b = [bm.verts.new((x, y1, z)) for x, z in outline]
    bm.faces.new(list(reversed(a)))
    bm.faces.new(b)
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        bm.faces.new((a[i], a[j], b[j], b[i]))


def build(kit, coll, ghosts):
    black = kit.material("Swatter_Black", kit.rgb(*BLACK), 0.45)
    y0, y1 = -T / 2, T / 2
    bm = bmesh.new()

    # paddle rim
    _rim(bm, _outline(WB, WT, Z0, Z1, R), _outline(WB - RIM, WT - RIM, Z0 + RIM, Z1 - RIM, R - RIM * 0.6), y0, y1)

    # cross ribs split the inside into ROWS rows; upright bars in each row leave narrow slots
    iz0, iz1 = Z0 + RIM, Z1 - RIM
    row_h = (iz1 - iz0) / ROWS
    for k in range(1, ROWS):
        z = iz0 + k * row_h
        hw = _half_width(z, WB, WT, Z0, Z1) - RIM
        kit.box(bm, (0, 0, z), (2 * hw + 0.01, T * 0.9, RIB))
    for k in range(ROWS):
        a, b = iz0 + k * row_h, iz0 + (k + 1) * row_h
        hw = _half_width(a, WB, WT, Z0, Z1) - RIM  # the row's narrow (bottom) end: bars never poke out the sides
        n = int(2 * hw / PITCH)
        for i in range(1, n):
            x = -hw + 2 * hw * i / n
            kit.box(bm, (x, 0, (a + b) / 2), (BAR, T * 0.8, b - a + 0.01))

    # neck: from the paddle's bottom edge down into the handle
    _plate(bm, [(HANDLE_W / 2, NECK_Z), (WB - 0.02, Z0 + 0.03), (-WB + 0.02, Z0 + 0.03), (-HANDLE_W / 2, NECK_Z)],
           y0 * 0.95, y1 * 0.95)
    # flat handle, a little wider toward the end, then a flat tab with a hang hole
    _plate(bm, [(HANDLE_W / 2, NECK_Z + 0.02), (-HANDLE_W / 2, NECK_Z + 0.02), (-0.09, HANDLE_END + 0.14),
                (0.09, HANDLE_END + 0.14)], -HANDLE_T / 2, HANDLE_T / 2)
    kit.ring(bm, (0, 0, HANDLE_END + 0.095), (0, 1, 0), 0.095, 0.036, HANDLE_T, seg=24)
    kit.finish("Swatter_Body", bm, coll, black, smooth="auto", angle=40, bevel=0.009, segs=1)

    kit.robloxian("Scale_Robloxian", ghosts, at=(-2.6, 0, -2.0))  # hand height = the grip
