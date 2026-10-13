# Blender: all six models in Studio (ServerStorage.Art); fly swatter + grapple hook remade from his photos (2026-10-13)
How-to, style, model list, import state: docs/BLENDER.md.

## Now
- Blender 5.1 open with the live link; every model shows side by side, each with a stand-in character.
- In Studio: masters in ServerStorage.Art (live only in the open place until Brice saves). Nuke, carpet and balloons
  float on working item pedestals in Workspace.Shop.
- Fly swatter (black, 3.5 long) and grapple hook (black gun, red rings, three arrow-tipped prongs) rebuilt from his
  photos and imported: ServerStorage.Art.FlySwatter / Art.GrappleHook, on the lobby shop pedestals 3 + 4 for sale
  (passes, R$ 199 placeholders); their item code is the code chat's (Vault/work/code.md Next).

## Next
- Speed Coil model from Brice's photo (2026-10-13: the reference's pink coil on a "Speed Coil 8" pedestal): replace
  the stand-in ServerStorage.Art.SpeedCoil (parts, attribute StandIn; code: Items.server ITEMS SpeedCoil). Keep one
  part named Coil_Handle (the Tool's Handle) and the origin at the grip, front -Z, up +Y.

## Waiting on Brice
- Ctrl+S in Studio (Art lives only in the open place until saved).
- Boulder trap (button + rolling boulder on a ramp out the west cutout, plan in this chat: step-on pad, ball
  almost ramp-wide, kills on touch): paused after "dont make a step on in blender"; nothing built. Ask whether to
  build it in Studio.

## Watch out
- If Blender was closed, start it again with the live link (command in docs/BLENDER.md); Brice can't run scripts.
- Editing live_link.py needs a reload in Blender (a cmd script that runs it again from a timer).
- Objects in the Blender window are moved into their slots (collection property trt_offset): subtract it when
  measuring.
- Re-import of a changed model: export.py, Brice imports, studio_setup.py + run its luau (old one kept as _old).
