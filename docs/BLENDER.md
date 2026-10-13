# Blender models: how they're made

Started 2026-10-12 (Brice: "open blender and get ready to make some models"; he sends photo references per model).
Same pipeline as Blocky Wheels (its docs/BLENDER.md has the full history of how it was used there).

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
  triangles per model, every mesh under Roblox's 20k import limit. Sized against a Roblox character
  (`kit.robloxian`, standing or `sitting=True`).
- Moderation: thin round bits with a bulbous end (tassels, antennas) are merged into a bigger mesh of their colour.

## Models (tools/blender/models/)
| Model | What | Size | Pieces (one colour each) |
|---|---|---|---|
| nuke.py | Round-bellied cartoon bomb from Brice's desk-model photo | 5.8 long, 2.7 high (a character is 5.2) | Nuke_Body yellow, Nuke_Trim black, Nuke_Metal silver, Nuke_Lights_Glow red Neon; 11.9k tris |
| carpet.py | Magic carpet from Brice's picture: purple, gold edge, diamonds, gems, swirls, curled front, tassels like his photo (knob, head, strand skirt) streaming back as if in the wind | Brice: "only large enough for a player to sit fitting on it": flat 3.6 x 4.4, curl 0.9 high; a character sitting with straight legs (2.5 x 4 footprint with the arms) fits with ~0.3 spare at the sides, 0.55 front and back | Body purple, Trim gold (edge, lines, rims, tassels), Swirls, Gems blue, DiamondsRed, DiamondsTeal; 14.7k tris |
| balloons.py | Bunch of 4 balloons (blue, red, yellow, green) on wavy white strings, like his photo; held in the hand, the player slowly rises (code later) | balloons ~1.4 across, 2.3 to 4.9 above the grip; loose string ends 0.6 below | Balloons_Blue/Red/Yellow/Green, Balloons_Strings white; origin = the grip (Tool handle); 9.9k tris |
| flyswatter.py | Giant cartoon fly swatter, the playtime hall's item (Brice: "sized larger like the 5th photo", the reference's slap hand): red paddle with a real grid of square holes, flat handle, ribbed yellow grip with a hang hole, a squashed fly stuck on the front. Draft by the agent 2026-10-13 while Brice was away | 5.6 long (a character is 5.2), paddle 2.5 x 2.7; origin = the grip, paddle up | Swatter_Body red (paddle + neck + flat handle in one mesh: moderation), Swatter_Grip yellow, Swatter_Fly black, Swatter_Wings white; 5.4k tris |
| grapplehook.py | Chunky cartoon grappling gun: charcoal housing + angular raked grip + trigger guard, orange rope reel on top with cream rope, orange stripes, a silver three-claw hook in the barrel (smooth tapered claws). Draft by the agent 2026-10-13 | 3.3 long with the hook, ~2.2 tall; origin = the grip, points +Y | Grapple_Body charcoal, Grapple_Accent orange, Grapple_Rope cream, Grapple_Hook silver; 6.9k tris |
| pedestal.py | Item display stand from his picture: low round two tiers, dark grey, glowing white bottom band + top disc | 4.4 across, 0.69 high; item floats ~3 above the centre | Pedestal_Base dark, Pedestal_Glow white Neon; 1.8k tris (sparkles / light rays = particles in the game) |
Exported and imported 2026-10-12: masters in ServerStorage.Art (Nuke, MagicCarpet, Balloons, Pedestal; the
importer turned nuke, carpet and balloons 180 degrees, studio_setup put them back: every piece on its manifest
centre, 0.0001 error). Looks: carpet body + swirls Fabric, a little Reflectance on the balloons / gold / gems /
silver, Neon on the nuke lights and the pedestal glow (+ a soft PointLight). The Showcase copies were replaced by
working item pedestals in Workspace.Shop (docs/DEVELOPER_NOTES.md "Item pedestals"). Carpet in the game: a Roblox Seat
sits with bent knees; Brice's sit reference (2026-10-12 photo): upright, legs straight out forward along the
carpet, arms down at the sides, facing the tassel / curl end: a custom sit animation.
- Brice (2026-10-12): "leave ... all models we make viewable in blender for me to look at": the live link shows
  every model side by side along X (name order, 3 apart, each with its stand-in); see `_layout` in live_link.py.
