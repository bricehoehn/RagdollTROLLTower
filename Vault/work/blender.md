# Blender: next model the Frying Pan (needs Brice's reference photos); six models done in Studio (2026-10-15)
How-to, style, model list, import state: docs/BLENDER.md.

## Now
- Masters in ServerStorage.Art (Nuke, MagicCarpet, Balloons, Pedestal, FlySwatter, GrappleHook, SpeedCoil, JumpCoil,
  PoorCarpet, RustyGrapple); all in the game and sold / given (item code: docs/DEVELOPER_NOTES.md "Items").
- Blender 5.1 with the live link shows every model side by side, each with a stand-in character.

## Next: the Frying Pan (Brice, 2026-10-15: "a frying pan sounds funny", picked over a bat, golf club, fishing rod...)
- A new handheld troll item. Wait for his reference photos before building ([[blender-from-his-references]]):
  ask for them first.
- Model (tools/blender/models/fryingpan.py): a cartoon frying pan held in one hand like the fly swatter; size
  against `kit.robloxian` (the swatter is 3.5 long: about that, the pan clearly readable in a hand); origin = the
  grip, the pan pointing +Y like flyswatter.py; ~3-6k tris, smooth and rounded (Brice's style).
- Moderation: the handle must not be a stand-alone long round mesh with a bulbous end: make it flat / angular or one
  mesh with the pan (FryingPan_Body; a second colour only as its own flat piece, e.g. FryingPan_Grip).
- Then: export.py, Brice imports (File > Import 3D, Studs), studio_setup.py parks it as ServerStorage.Art.FryingPan;
  add its row to docs/BLENDER.md.
- After the model (the code chat's part, plan to Brice first): a swing like the fly swatter (Items.server ITEMS entry
  with Handle + HitBox) with a big BONK: the BONK pop-up + stars (Troll.local Fx "Bonk" exists), the head squashed
  flat for a moment, a dizzy stumble, then a ragdoll; how it's sold (pass / pedestal / playtime room) and its price
  are Brice's call.

## Waiting on Brice
- Reference photos for the frying pan.
- Boulder trap idea from 2026-10-13 is superseded: the troll course has its boulder ramp (built in Studio).

## Watch out
- If Blender was closed, start it again with the live link (command in docs/BLENDER.md); Brice can't run scripts.
- Editing live_link.py needs a reload in Blender (a cmd script that runs it again from a timer).
- Objects in the Blender window are moved into their slots (collection property trt_offset): subtract it when
  measuring.
- Re-import of a changed model: export.py, Brice imports, studio_setup.py + run its luau (old one kept as _old).
