# Blender: frying pan built from Brice's photo and exported, waiting for his import (2026-10-15)
How-to, style, model list, import state: docs/BLENDER.md.

## Now
- Masters in ServerStorage.Art (Nuke, MagicCarpet, Balloons, Pedestal, FlySwatter, GrappleHook, SpeedCoil, JumpCoil,
  PoorCarpet, RustyGrapple); all in the game and sold / given (item code: docs/DEVELOPER_NOTES.md "Items").
- Blender 5.1 with the live link shows every model side by side, each with a stand-in character.

## Next: the Frying Pan (Brice, 2026-10-15: "a frying pan sounds funny")
- Model done from his photo: tools/blender/models/fryingpan.py (3.5 long like the swatter, origin = grip, row in
  docs/BLENDER.md); exported to tools/blender/export/fryingpan.fbx; studio_setup.py knows it (-> Art.FryingPan).
- After his import: run studio_setup's luau (parks ServerStorage.Art.FryingPan), then the code chat's part (plan to
  Brice first): a swing like the fly swatter (Items.server ITEMS entry with Handle + HitBox) with a big BONK (the
  BONK pop-up + stars exist in Troll.local Fx "Bonk"), head squashed flat a moment, dizzy stumble, ragdoll; how it's
  sold and its price are Brice's call.

## Waiting on Brice
- Import tools/blender/export/fryingpan.fbx (File > Import 3D, Studs, Merge Meshes off, Anchored on).
- Boulder trap idea from 2026-10-13 is superseded: the troll course has its boulder ramp (built in Studio).

## Watch out
- If Blender was closed, start it again with the live link (command in docs/BLENDER.md); Brice can't run scripts.
- Editing live_link.py needs a reload in Blender (a cmd script that runs it again from a timer).
- Objects in the Blender window are moved into their slots (collection property trt_offset): subtract it when
  measuring.
- Re-import of a changed model: export.py, Brice imports, studio_setup.py + run its luau (old one kept as _old).
