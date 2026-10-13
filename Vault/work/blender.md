# Blender: fly swatter + grapple hook to be remade from Brice's references; nuke, carpet, balloons, pedestal in the game (2026-10-13)
How-to, style, model list, import state: docs/BLENDER.md.

## Now
- Blender 5.1 open with the live link; every model shows side by side, each with a stand-in character.
- In Studio: masters in ServerStorage.Art (live only in the open place until Brice saves). Nuke, carpet and balloons
  float on working item pedestals in Workspace.Shop.

## Next
- Fly swatter and grapple hook: Brice is sending his reference photos to the Blender chat to remake both (2026-10-13).
  The first drafts (models/flyswatter.py, grapplehook.py, exported, never imported) were made without references:
  rebuild from his photos; overwrite or replace them freely. Studio names stay Art.FlySwatter / Art.GrappleHook.

## Waiting on Brice
- His reference photos for the fly swatter and the grapple hook.
- Boulder trap (button + rolling boulder on a ramp out the west cutout, plan in this chat: step-on pad, ball
  almost ramp-wide, kills on touch): paused after "dont make a step on in blender"; nothing built. Ask whether to
  build it in Studio.

## Watch out
- If Blender was closed, start it again with the live link (command in docs/BLENDER.md); Brice can't run scripts.
- Editing live_link.py needs a reload in Blender (a cmd script that runs it again from a timer).
- Objects in the Blender window are moved into their slots (collection property trt_offset): subtract it when
  measuring.
- Re-import of a changed model: export.py, Brice imports, studio_setup.py + run its luau (old one kept as _old).
