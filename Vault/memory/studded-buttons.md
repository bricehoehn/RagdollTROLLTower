---
name: studded-buttons
description: Brice wants game buttons chunky and studded with square Roblox-style studs (not circles), classic-noob pictures (his pick over emoji), no words on the HUD
metadata:
  type: feedback
  verified: 2026-12-06
---

Buttons are chunky and studded (Brice 2026-10-13 to 10-15; every pick with his words: docs/UI_PICKS.md): "i want it to
look 1-1 to roblox studs!"
- Roblox's own square stud texture, never circles; 3x3 on small HUD buttons, 4x4 on big ones, never a half stud.
- Thin outline in a dark shade of the button's colour, slim lip, shine + two-tone + soft dome; no gloss blob.
- HUD: pictures only (0.8 of the tile), the classic noob doing each button's thing; no words.
**Why:** it matches the game's studded look.
**How to apply:** every new button uses `ReplicatedStorage/Shared/StudUI` (wide ones `StudUI.bar`). New HUD pictures:
same style as marketing/ui-icons/concepts/D_noob.png, through marketing/ui-icons/source/outline_emoji.py. Show him
different styles as options, not one family.
