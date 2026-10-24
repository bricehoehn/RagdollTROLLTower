# Blender: frying pan done (imported, in the game); seven models in Studio (2026-10-15)
How-to, style, model list, import state: docs/BLENDER.md.

## Now
- Masters in ServerStorage.Art (Nuke, MagicCarpet, Balloons, Pedestal, FlySwatter, GrappleHook, SpeedCoil, JumpCoil,
  PoorCarpet, RustyGrapple, FryingPan); all in the game and sold / given (item code: docs/DEVELOPER_NOTES.md "Items").
- Frying pan COMPLETE (2026-10-15): Brice imported it, studio_setup coloured it (near-black body, grey inside, silver
  neck; fit error 0.0000) and parked it as Art.FryingPan; the code chat made it the playtime hall's room 3 item (an
  overhead slam, 5 damage: docs/DEVELOPER_NOTES.md "Frying Pan"). Held in game it reads well: nothing to redo.
- Blender 5.1 with the live link shows every model side by side, each with a stand-in character.

## Next
- Nothing queued. A new model waits for Brice's reference photos ([[blender-from-his-references]]).

## Waiting on Brice
- Ctrl+S in Studio (Art.FryingPan and room 3's pedestal live only in the open place until he saves).
- Boulder trap idea from 2026-10-13 is superseded: the troll course has its boulder ramp (built in Studio).

## Watch out
- Every Blender job (2026-10-24): the blender skill (this game's card at the top of docs/BLENDER.md, 3 gates). The
  live_link.py lines below still work until the next Blender job switches. fryingpan.py still has the Inside
  flicker the place fix solved (card Lessons): fix the script before any re-export.
- If Blender was closed, start it again with the live link (command in docs/BLENDER.md); Brice can't run scripts.
- Editing live_link.py needs a reload in Blender (a cmd script that runs it again from a timer).
- Objects in the Blender window are moved into their slots (collection property trt_offset): subtract it when
  measuring.
- Re-import of a changed model: export.py, Brice imports, studio_setup.py + run its luau (old one kept as _old).
