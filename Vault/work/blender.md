# Blender: nuke, carpet, balloons, pedestal imported and on show by the spawn (2026-10-12)
How-to, style, model list, import state: docs/BLENDER.md.

## Now
- Blender 5.1 open with the live link; every model shows side by side, each with a stand-in character.
- In Studio: masters in ServerStorage.Art (live only in the open place until Brice saves). The Showcase is gone:
  nuke, carpet and balloons now float on working item pedestals in Workspace.Shop (code chat).

## Next (Brice, 2026-10-13: "i will have u make ... soon": wait for his go)
- A grapple hook, and a fly swatter sized big like the reference's playtime Slap hand (a held item about as tall as
  the character, raised overhead on its pedestal): ours is a fly swatter instead of the hand.

## Waiting on Brice
- Code for the items (carpet ride + straight-leg sit, balloons lift, nuke, pedestal displays) when he asks.
- Boulder trap (button + rolling boulder on a ramp out the west cutout, plan in this chat: step-on pad, ball
  almost ramp-wide, kills on touch): paused after "dont make a step on in blender"; nothing built. Ask whether to
  build it in Studio.

## Watch out
- If Blender was closed, start it again with the live link (command in docs/BLENDER.md); Brice can't run scripts.
- Editing live_link.py needs a reload in Blender (a cmd script that runs it again from a timer).
- Objects in the Blender window are moved into their slots (collection property trt_offset): subtract it when
  measuring.
- Re-import of a changed model: export.py, Brice imports, studio_setup.py + run its luau (old one kept as _old).
