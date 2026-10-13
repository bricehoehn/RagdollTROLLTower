# Blender: fly swatter + grapple hook remade from Brice's photos, exported; waiting for his import (2026-10-13)
How-to, style, model list, import state: docs/BLENDER.md.

## Now
- Blender 5.1 open with the live link; every model shows side by side, each with a stand-in character.
- In Studio: masters in ServerStorage.Art (live only in the open place until Brice saves). Nuke, carpet and balloons
  float on working item pedestals in Workspace.Shop.
- Fly swatter (black, 3.5 long, thicker) and grapple hook (black gun, red rings, three arrow-tipped prongs) rebuilt from his
  photos, exported (tools/blender/export), not in Studio yet. Studio names: Art.FlySwatter, Art.GrappleHook.

## Waiting on Brice
- Import flyswatter.fbx + grapplehook.fbx (File > Import 3D, Studs, Merge Meshes off, Anchored on); then run
  studio_setup.py's luau to colour them and park them in ServerStorage.Art.
- Boulder trap (button + rolling boulder on a ramp out the west cutout, plan in this chat: step-on pad, ball
  almost ramp-wide, kills on touch): paused after "dont make a step on in blender"; nothing built. Ask whether to
  build it in Studio.

## Watch out
- If Blender was closed, start it again with the live link (command in docs/BLENDER.md); Brice can't run scripts.
- Editing live_link.py needs a reload in Blender (a cmd script that runs it again from a timer).
- Objects in the Blender window are moved into their slots (collection property trt_offset): subtract it when
  measuring.
- Re-import of a changed model: export.py, Brice imports, studio_setup.py + run its luau (old one kept as _old).
