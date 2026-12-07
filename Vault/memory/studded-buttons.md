---
name: studded-buttons
description: Brice wants game buttons chunky and studded with square Roblox-style studs (not circles), classic-noob pictures (his pick over emoji), no words on the HUD
metadata:
  type: feedback
  verified: 2026-12-06
---

Buttons are chunky and studded (Brice 2026-10-13 to 10-15; each pick with his words: docs/UI_PICKS.md):
- Studs: Roblox's own square stud texture, 1-1 ("i want it to look 1-1 to roblox studs! ... remember tht"), never
  circles or hand-drawn; 3 x 3 on small HUD buttons, 4 x 4 on big ones, more on windows; never a half stud at an edge.
- Clean and light: thin outlines in a dark shade of the button's own colour, slim lip, a little sharper corners,
  shine + two-tone + "soft dome" (highlights parallel to the edge); no gloss blob.
- HUD: pictures only, no words; pictures 0.8 of the tile; the classic noob doing each button's thing (his pick over
  emoji); letter holes get the dark outline too; badges stay still with their number centred.

**Why:** it matches the game's studded-parts look everywhere else.

**How to apply:** every new button (HUD, shop, prompts, windows) uses `ReplicatedStorage/Shared/StudUI` (square studs,
picture 0.8 of the tile; wide buttons: `StudUI.bar`, as on the playtime walls). New HUD pictures: the classic noob
doing the button's thing, same AI style as marketing/ui-icons/concepts/D_noob.png, cut out and run through
marketing/ui-icons/source/outline_emoji.py; never hand-drawn flat art. When showing options, show different styles,
not one family. Related: [[study-his-reference-photos]].
