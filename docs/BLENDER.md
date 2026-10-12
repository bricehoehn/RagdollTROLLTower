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
  (3D Importer, units = studs); uploading needs his OK.
- Units and axes: 1 Blender unit = 1 stud; Blender Z = Roblox up, Blender Y = -Roblox Z.

## Rules
- Our own designs: photo references guide shapes, never copy another game's art (project hard rule).
- Roblox moderation: no stand-alone elongated round mesh with a bulbous end; merge such parts into the main mesh.
- Style for this game: not decided yet (Blocky Wheels used "classic Roblox build look, a little refined"); ask Brice
  on the first model and record it here.
