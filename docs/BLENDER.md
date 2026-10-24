# Blender models: how they're made

Started 2026-10-12 (Brice: "open blender and get ready to make some models"; he sends photo references per model).
Same pipeline as Blocky Wheels (its docs/BLENDER.md has the full history of how it was used there).
How every model is made, checked (3 gates) and brought into Roblox: the blender skill. This file: this game's card,
its own scripts (still working, used until its next Blender job) and its models.

## Standard (blender skill)
- Level: Low (Brice 2026-10-24: "ragdoll is def low poly"): up to 10k per item, every mesh under 20k. Exceptions,
  live, kept as they are: nuke 11.9k, carpet 14.7k (Mid).
- Look: smooth, rounded models (Brice 10-12: "high poly but not like crazy triangles"), each built from his photo of
  the item (Rules below). References: his photos, one per model.
- Palette and materials: each model's colours (Models table); SmoothPlastic with a little Reflectance, the carpet
  Fabric, *Glow* pieces Neon (studio_setup.py STYLE).
- Scale: next to the stand-in character (kit.robloxian, 5.2 tall); held items ~3.5 long.
- Front and origin: held items: origin = the grip (Models table says which way each points); others: ground centre.
- Names: <Model>_<Piece> (FryingPan_Body ...), one colour each; the game reads ServerStorage.Art.<Name>.
- Where: tools/blender/models/<name>.py (build(kit, coll, ghosts), this game's own _kit.py); into
  ServerStorage.Art.<Name>; collisions off except ground props (studio_setup.py SOLID).
- Lessons: thin round bits with a bulbous end (tassels, antennas) merged into a bigger mesh (moderation); the pan's
  FryingPan_Inside sat ~0.01 over the body's inner floor and flickered live (fixed in the place only on 10-16; the
  blender skill's gate 1 still finds it in fryingpan.py: move it there too before any re-export).

## Pipeline
- Blender 5.1: `C:\Program Files\Blender Foundation\Blender 5.1\blender.exe`. Start it for Brice with the live link:
  `blender.exe --python tools/blender/live_link.py` (he doesn't run scripts himself).
- Every model is a Python script `tools/blender/models/<name>.py` with `build(kit, coll, ghosts)` (optional
  `PREVIEW`, `MOVING`, `EXPORT_SKIP`, `export_extras`). Saving it rebuilds it live in Brice's window; the report,
  spin test and preview pictures land in `tools/blender/out/` (git-ignored; pictures are for checking, not for Brice:
  he watches the viewport).
- Helpers: `models/_kit.py` (box, beam, cylinder, sphere, ring, torus, tube, slab, materials, `ghost` outlines,
  `robloxian` stand-in for scale: blocky, 5.2 studs, approximate, not measured).
- One-off scripts: write elsewhere, then move into `tools/blender/cmd/` (runs once, output in `out/<name>.log`).
- Export: `blender -b --factory-startup --python tools/blender/export.py [-- model ...]` -> `tools/blender/export/`
  (FBX + OBJ + manifest of each piece's centre / size / pivot / colour in Roblox studs). Brice imports in Studio
  (File > Import 3D, units Studs, Merge Meshes off, Anchored on, into Workspace; importing uploads the meshes, so
  it's his step). Then `python tools/blender/studio_setup.py` writes export/studio_setup.luau: run it with
  execute_luau (Edit): it fits each import to its manifest (any quarter turn the importer added), sets colours /
  materials (pieces named *Glow* = Neon), and parks it as ServerStorage.Art.<Name> (Nuke, MagicCarpet, Balloons,
  Pedestal).
- Units and axes: 1 Blender unit = 1 stud; Blender Z = Roblox up, Blender Y = -Roblox Z.

## Rules
- Our own designs: photo references guide shapes, never copy another game's art (project hard rule).
- Roblox moderation: no stand-alone elongated round mesh with a bulbous end; merge such parts into the main mesh.
- Style (Brice, 2026-10-12): "high poly but not like crazy triangles": smooth, rounded models, about 10-13k
  triangles per model, every mesh under Roblox's 20k import limit. Since 2026-10-24 the budget is Low, up to 10k
  per item (card above). Sized against a Roblox character
  (`kit.robloxian`, standing or `sitting=True`).
- Moderation: thin round bits with a bulbous end (tassels, antennas) are merged into a bigger mesh of their colour.

## Models (tools/blender/models/)
| Model | What | Size | Pieces (one colour each) |
|---|---|---|---|
| nuke.py | Round-bellied cartoon bomb from Brice's desk-model photo | 5.8 long, 2.7 high (a character is 5.2) | Nuke_Body yellow, Nuke_Trim black, Nuke_Metal silver, Nuke_Lights_Glow red Neon; 11.9k tris |
| carpet.py | Magic carpet from Brice's picture: purple, gold edge, diamonds, gems, swirls, curled front, tassels like his photo (knob, head, strand skirt) streaming back as if in the wind | Brice: "only large enough for a player to sit fitting on it": flat 3.6 x 4.4, curl 0.9 high; a character sitting with straight legs (2.5 x 4 footprint with the arms) fits with ~0.3 spare at the sides, 0.55 front and back | Body purple, Trim gold (edge, lines, rims, tassels), Swirls, Gems blue, DiamondsRed, DiamondsTeal; 14.7k tris |
| balloons.py | Bunch of 4 balloons (blue, red, yellow, green) on wavy white strings, like his photo; held in the hand, the player slowly rises (code later) | balloons ~1.4 across, 2.3 to 4.9 above the grip; loose string ends 0.6 below | Balloons_Blue/Red/Yellow/Green, Balloons_Strings white; origin = the grip (Tool handle); 9.9k tris |
| flyswatter.py | Fly swatter remade from Brice's photo (2026-10-13): black plastic, a paddle tapering to the bottom with rounded top corners, a rim and narrow slots in 5 rows, short neck, long flat handle with a hang-hole tab | 3.5 long (Brice: "2.5 ... or 3 studs", then "a bit larger thicker and longer slightly"), paddle 1.05 x 1.15, plastic 0.075 thick, handle 0.14 x 0.085; origin = the grip (0.5 from the end), paddle up, flat in X-Z | Swatter_Body black, one mesh (flat handle merged: moderation); 3.2k tris |
| grapplehook.py | Grappling gun remade from Brice's photo (2026-10-13): black, thick rear, long barrel, muzzle collar with two thin red rings, raked pistol grip + trigger + guard, a three-prong hook in the muzzle, prongs curling back with arrow tips | 3.5 long with the hook; origin = the grip, points +Y | Grapple_Body black, Grapple_Accent red, Grapple_Hook black (own mesh so code can fire it); 4.4k tris |
| fryingpan.py | Frying pan from Brice's photo (2026-10-15): wide shallow round pan, flat bottom, sides curving up to a rolled rim, near-black outside, matte grey cooking surface, two silver rivets inside by the rim, a short silver neck, a long black handle rising 15 degrees, slightly tapered, flat end tab with an oval hang hole | 3.5 long like the swatter (pan 2.0 across, 0.35 deep); origin = the grip, held like the swatter: handle down, pan up, the bottom (hitting face) toward Blender +Y = Roblox -Z, inside toward Roblox +Z | FryingPan_Body near-black (pan + handle in one mesh: moderation), FryingPan_Inside grey, FryingPan_Metal silver (neck + rivets); 6.2k tris |
| pedestal.py | Item display stand from his picture: low round two tiers, dark grey, glowing white bottom band + top disc | 4.4 across, 0.69 high; item floats ~3 above the centre | Pedestal_Base dark, Pedestal_Glow white Neon; 1.8k tris (sparkles / light rays = particles in the game) |
Fly swatter + grapple hook: imported 2026-10-13 -> ServerStorage.Art.FlySwatter, Art.GrappleHook (the importer
turned the grapple 180 degrees, studio_setup put it back; every piece exact; the gun points -Z = its LookVector).
Exported and imported 2026-10-12: masters in ServerStorage.Art (Nuke, MagicCarpet, Balloons, Pedestal; the
importer turned nuke, carpet and balloons 180 degrees, studio_setup put them back: every piece on its manifest
centre, 0.0001 error). Looks: carpet body + swirls Fabric, a little Reflectance on the balloons / gold / gems /
silver, Neon on the nuke lights and the pedestal glow (+ a soft PointLight). The Showcase copies were replaced by
working item pedestals in Workspace.Shop (docs/DEVELOPER_NOTES.md "Item pedestals"). Carpet in the game: a Roblox Seat
sits with bent knees; Brice's sit reference (2026-10-12 photo): upright, legs straight out forward along the
carpet, arms down at the sides, facing the tassel / curl end: a custom sit animation.
- Brice (2026-10-12): "leave ... all models we make viewable in blender for me to look at": the live link shows
  every model side by side along X (name order, 3 apart, each with its stand-in); see `_layout` in live_link.py.
