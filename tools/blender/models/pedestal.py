"""Display pedestal for items (Brice's reference picture, 2026-10-12): a low round two-tier stand on the ground,
dark grey, a glowing white band round the bottom edge and a glowing white disc on top (the light shining up at the
item; sparkles and rays are particle effects in the game, not mesh).
Size: 4.4 across, 0.69 high (an item like the carpet floats above it; a character is 5.2 tall).
Origin = the ground point under the centre. Item display point: centred over it, about 3 studs up.
Pieces: Pedestal_Base (dark grey, both tiers), Pedestal_Glow (white Neon: the bottom band + the top disc).
"""
import bmesh

PREVIEW = {"target": (0, 0, 0.6), "angle_dist": 8, "side_scale": 7,
           "closeups": [("edge", (1.6, -1.6, 0.3), 60, 18, 2.6)]}

DARK = (52, 54, 62)
GLOW = (255, 255, 255)
SEG = 64

# (height, radius) from the bottom centre up: bottom tier 4.4 across x 0.4, top tier 3.0 across x 0.25,
# small chamfers on every edge
BASE = [(0.0, 0.0), (0.0, 2.17), (0.03, 2.2), (0.37, 2.2), (0.4, 2.16), (0.4, 1.5), (0.62, 1.5), (0.65, 1.46),
        (0.65, 0.0)]
BAND = [(0.06, 2.19), (0.06, 2.225), (0.16, 2.225), (0.16, 2.19)]                 # round the bottom tier's side
DISC = [(0.64, 0.0), (0.64, 0.62), (0.67, 0.62), (0.69, 0.58), (0.69, 0.0)]        # on the top tier


def build(kit, coll, ghosts):
    bm = bmesh.new()
    kit.lathe(bm, BASE, (0, 0, 0), (0, 0, 1), seg=SEG)
    kit.finish("Pedestal_Base", bm, coll, kit.material("Pedestal_Dark", kit.rgb(*DARK), 0.5), smooth="auto", angle=30)

    bm = bmesh.new()
    kit.lathe(bm, BAND, (0, 0, 0), (0, 0, 1), seg=SEG, closed=True)
    kit.lathe(bm, DISC, (0, 0, 0), (0, 0, 1), seg=SEG)
    kit.finish("Pedestal_Glow", bm, coll, kit.material("Pedestal_Glow", kit.rgb(*GLOW), 0.3), smooth="auto", angle=30)

    kit.robloxian("Scale_Robloxian", ghosts, at=(3.6, 0, 0))
