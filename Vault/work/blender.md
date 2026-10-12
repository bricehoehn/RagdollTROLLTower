# Blender: nuke, carpet, balloons, pedestal built; waiting on Brice's look (2026-10-12)
How-to, style, model list: docs/BLENDER.md.

## Now
- Blender 5.1 open with the live link; every model shows side by side (balloons, carpet, nuke, pedestal), each
  with a stand-in character; the view jumps to the one last built.
- Nuke, magic carpet (just fits a straight-legged sitter), balloons (grip = origin), pedestal: built and
  exported (tools/blender/export), waiting for Brice's Studio import.

## Waiting on Brice
- Exported; Brice imports the 4 FBX files in Studio (steps in docs/BLENDER.md), then run studio_setup.luau.
- Boulder trap (button + rolling boulder on a ramp out the west cutout, plan in this chat: step-on pad, ball
  almost ramp-wide, kills on touch): paused after "dont make a step on in blender"; nothing built. Ask whether to
  build it in Studio.

## Watch out
- If Blender was closed, start it again with the live link (command in docs/BLENDER.md); Brice can't run scripts.
- Editing live_link.py needs a reload in Blender (a cmd script that runs it again from a timer).
- Objects in the window are moved into their slots (collection property trt_offset): subtract it when measuring.
