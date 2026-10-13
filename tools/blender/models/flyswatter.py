"""Fly swatter: a giant cartoon fly swatter, the hall's playtime item (Brice, 2026-10-13: "a fly swatter sized larger
like the 5th photo", the reference's slap hand: held up, about as tall as a character). A held item (Tool).
Origin = the grip: where the hand closes on the handle; +Z up (the paddle on top). The paddle is 2.5 wide and 2.7
tall with a grid of square holes; the whole swatter is 5.6 long (a character is 5.2).
Pieces: Swatter_Body (red: paddle frame + grid, its neck and the flat handle, one mesh: a stand-alone round handle
with a knob end is a shape Roblox moderation flags, so the handle is flat and merged), Swatter_Grip (yellow: a
flat rubber sleeve where the hand goes, with a hang hole at the end), Swatter_Fly (black: a squashed fly stuck on
the paddle: body, head, legs), Swatter_Wings (white: its two wings).
"""
import math

import bmesh
from mathutils import Matrix, Vector

PREVIEW = {"target": (0, 0, 2.3), "angle_dist": 10, "side_scale": 7,
           "closeups": [("paddle", (0, 0, 4.0), 20, 10, 3.2)]}

RED = (232, 48, 52)
YELLOW = (250, 205, 45)
BLACK = (28, 28, 32)
WHITE = (240, 244, 250)

T = 0.12  # paddle thickness
PADDLE_W, PADDLE_H = 2.5, 2.7
PADDLE_Z0 = 2.85  # paddle bottom edge (z)
CORNER = 0.42  # paddle corner radius
BAND = 0.16  # paddle frame width
BAR = 0.075  # grid bar width
HOLE = 0.24  # grid pitch (bar centre to bar centre)
HANDLE_W, HANDLE_T = 0.34, 0.14  # flat handle: width, thickness
HANDLE_Z0, HANDLE_Z1 = -0.75, 2.45  # handle bottom, top (the neck widens into the paddle from here)


def _rounded_rect(cx, cz, w, h, r, steps=8):
    """Outline (x, z) of a rounded rectangle, counter-clockwise."""
    pts = []
    for qx, qz, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        ox, oz = cx + qx * (w / 2 - r), cz + qz * (h / 2 - r)
        for s in range(steps + 1):
            a = math.radians(a0 + 90 * s / steps)
            pts.append((ox + r * math.cos(a), oz + r * math.sin(a)))
    return pts


def _band(bm, outer, inner, y0, y1):
    """Flat ring between two outlines with the same point count, from y0 to y1 (thickness along Y)."""
    n = len(outer)
    rings = []
    for (pts, y) in ((outer, y0), (outer, y1), (inner, y1), (inner, y0)):
        rings.append([bm.verts.new((x, y, z)) for x, z in pts])
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)):
        la, lb = rings[a], rings[b]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((la[i], la[j], lb[j], lb[i]))


def _prism(bm, outline, y0, y1):
    """Flat plate with the given (x, z) outline (convex, counter-clockwise), from y0 to y1."""
    a = [bm.verts.new((x, y0, z)) for x, z in outline]
    b = [bm.verts.new((x, y1, z)) for x, z in outline]
    bm.faces.new(list(reversed(a)))
    bm.faces.new(b)
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))


def build(kit, coll, ghosts):
    red = kit.material("Swatter_Red", kit.rgb(*RED), 0.45)
    yellow = kit.material("Swatter_Yellow", kit.rgb(*YELLOW), 0.7)
    black = kit.material("Swatter_Black", kit.rgb(*BLACK), 0.5)
    white = kit.material("Swatter_White", kit.rgb(*WHITE), 0.35)
    y0, y1 = -T / 2, T / 2
    cz = PADDLE_Z0 + PADDLE_H / 2

    # paddle: rounded frame + a grid of bars inside (real square holes)
    body = bmesh.new()
    outer = _rounded_rect(0, cz, PADDLE_W, PADDLE_H, CORNER)
    inner = _rounded_rect(0, cz, PADDLE_W - 2 * BAND, PADDLE_H - 2 * BAND, CORNER - BAND * 0.8)
    _band(body, outer, inner, y0, y1)
    iw, ih = PADDLE_W - 2 * BAND, PADDLE_H - 2 * BAND
    nx, nz = int(iw / HOLE), int(ih / HOLE)
    for i in range(1, nx):
        x = -iw / 2 + iw * i / nx
        # a vertical bar stops where it meets the rounded inner corner
        room = ih / 2 - max(0.0, abs(x) - (iw / 2 - (CORNER - BAND * 0.8))) * 0.9
        kit.beam(body, (x, 0, cz - room + 0.02), (x, 0, cz + room - 0.02), BAR, T * 0.8, up=(0, 1, 0))
    for k in range(1, nz):
        z = cz - ih / 2 + ih * k / nz
        room = iw / 2 - max(0.0, abs(z - cz) - (ih / 2 - (CORNER - BAND * 0.8))) * 0.9
        kit.beam(body, (-room + 0.02, 0, z), (room - 0.02, 0, z), BAR, T * 0.8, up=(0, 1, 0))
    # neck: the flat handle widens into the paddle's bottom edge
    _prism(body, [(-HANDLE_W / 2, HANDLE_Z1 - 0.3), (HANDLE_W / 2, HANDLE_Z1 - 0.3), (0.62, PADDLE_Z0 + 0.12),
                  (-0.62, PADDLE_Z0 + 0.12)], -HANDLE_T / 2, HANDLE_T / 2)
    # flat handle (rectangular, no knob)
    kit.box(body, (0, 0, (HANDLE_Z0 + HANDLE_Z1) / 2), (HANDLE_W, HANDLE_T, HANDLE_Z1 - HANDLE_Z0))
    kit.finish("Swatter_Body", body, coll, red, smooth="auto", angle=40, bevel=0.025, segs=2)

    # grip sleeve: a flat rubber sleeve around the handle's lower end, ribbed, with a hang hole at the end
    grip = bmesh.new()
    g0, g1 = -0.95, 0.85
    sleeve_w, sleeve_t = HANDLE_W + 0.12, HANDLE_T + 0.1
    kit.box(grip, (0, 0, (g0 + 0.25 + g1) / 2), (sleeve_w, sleeve_t, g1 - g0 - 0.25))
    for k in range(6):
        z = g0 + 0.45 + k * 0.24
        kit.box(grip, (0, 0, z), (sleeve_w + 0.05, sleeve_t + 0.05, 0.08))
    # the end: a flat tab with a round hang hole (a ring, flat, wider than it is long: not a knob)
    kit.ring(grip, (0, 0, g0 + 0.12), (0, 1, 0), 0.26, 0.11, sleeve_t, seg=24)
    kit.finish("Swatter_Grip", grip, coll, yellow, smooth="auto", angle=40, bevel=0.02, segs=2)

    # the fly: squashed flat on the front of the paddle, a little off centre, legs splayed
    fly = bmesh.new()
    front = y0 - 0.02  # the paddle's front face is -Y
    fx, fz = 0.42, cz + 0.38
    kit.sphere(fly, (fx, front - 0.04, fz), 0.2, seg=20, rings=10, scale=(1.0, 0.45, 1.35))       # body
    kit.sphere(fly, (fx, front - 0.05, fz + 0.32), 0.13, seg=16, rings=8, scale=(1.0, 0.6, 0.9))  # head
    for side in (-1, 1):
        for k, (dz, ang) in enumerate(((0.12, 35), (-0.02, 0), (-0.16, -35))):
            a = math.radians(ang)
            p0 = Vector((fx + side * 0.12, front - 0.03, fz + dz))
            mid = p0 + Vector((side * 0.2 * math.cos(a), 0, 0.2 * math.sin(a)))
            tip = mid + Vector((side * 0.12, 0, -0.1 if k == 2 else 0.08 if k == 0 else -0.04))
            kit.beam(fly, p0, mid, 0.035, 0.03, up=(0, 1, 0))
            kit.beam(fly, mid, tip, 0.03, 0.03, up=(0, 1, 0))
    kit.finish("Swatter_Fly", fly, coll, black, smooth=True)
    wings = bmesh.new()
    for side in (-1, 1):
        kit.sphere(wings, (fx + side * 0.27, front - 0.02, fz + 0.12), 0.2, seg=20, rings=8, scale=(1.3, 0.12, 0.6))
    bmesh.ops.rotate(wings, verts=wings.verts, cent=(fx, front, fz + 0.12),
                     matrix=Matrix.Rotation(math.radians(8), 3, "Y"))
    kit.finish("Swatter_Wings", wings, coll, white, smooth=True)

    kit.robloxian("Scale_Robloxian", ghosts, at=(-2.6, 0, -2.0))  # hand height = the grip
