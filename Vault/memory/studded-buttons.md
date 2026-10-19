---
name: studded-buttons
description: Brice wants game buttons chunky and studded with square Roblox-style studs (not circles), polished 3D emoji pictures, no words on the HUD
metadata:
  type: feedback
  verified: 2026-10-15
---

Buttons in the game's UI are chunky and studded: a rounded face covered in raised studs, a darker lip under it, white
text with a dark outline (Roblox-classic look). The studs are rounded squares like Roblox's stud texture (a raised
square: lighter top-left edge, darker bottom-right edge), never circles. A picture on a button stays small enough that
the studded button shows around it.

- 2026-10-13, showing a reference's WATCH AD button with a diamond pattern: "the buttons i want studded not like this".
- 2026-10-14, on the HUD mockup (round studs, pictures filling the tile), with a close-up of Roblox's square studs:
  "icons are too large on the buttons they eat up too much of the button and cant see the buttons because of it ... it
  shouldnt be circle it should be just like roblox as seen in SS. see they square".

- 2026-10-14, after square studs drawn from frames: "the buttons dont look like" his close-ups of a real Roblox stud;
  "i want it to look 1-1 to roblox studs! ... remember tht". So the studs are Roblox's own studs texture (the Studs
  surface's tile from the client's PlatformContent/pc/textures/studs.dds, made into a light / shadow overlay), never
  hand-drawn studs.

- 2026-10-14, cleanup passes: "the lines around all the ui however are too strong" (thin outlines in a dark shade of
  the button's own color now, not near-black), "the shadows on the bottom of the buttons look a bit too large" twice
  (the lip is now 0.055 of the tile), "make this look professional": clean, light, nothing heavy.
- 2026-10-14, HUD: "remove the words" (pictures only, no labels under the buttons), and "the emojis need to be nice
  ... the lil emojis are ass" about my flat drawn pictures: now Microsoft's Fluent 3D emoji with a thin dark outline,
  0.8 of the tile (he picked bigger once they were 3D). Text outlines over the world: "too bold" at 0.16.
- 2026-10-14: "make the corners of the ui a little sharper for all of them": tiles 0.15 of the short side (was
  0.22), tags 0.3 (not a full pill), windows 0.05 (StudUI CORNER / TAG_CORNER / WINDOW_CORNER).
- 2026-10-14: "all buttons are 3x3 roblox studs, can we make it 4x4? same exact setup vibe and looks. just more
  studs" (with the real Roblox stud texture; with drawn studs he'd found 4 x 4 "a lil too small"). Then: 3 x 3 on the
  small HUD buttons, 4 x 4 on the big ones; title bars 3 rows, bars 3 rows, more on window bodies ("make all ui have a
  lil more studs"); never a half stud at an edge (he saw them "cut off").
- 2026-10-14: the ESCAPE button was the old kit's flat red: "make this button have studs like all other ui" (now
  StudUI.bar). Then: "the inside of the 2 circles on the 8 doesnt have the black lining around it": letter holes get
  the dark outline too (StudUI.text's Lining copies), never the button's color showing through.
- 2026-10-15, HUD looks page (gloss, shine, pop-out, sticker rim, two-tone, rocking pictures, red dot): "the shine
  and two tone really nice adds depth"; "the gloss would be nice but its poorly made and looks shitty so unless
  improved we wont do gloss" (a white half-face blob over the studs); the red dot on Daily "is a W". Redone gloss
  looks: he spotted inset highlights whose corners didn't follow the outline ("only soft dome actually aligns with
  the lining of the top"): highlights must run parallel to the button's edge. Picked "soft dome but a little less
  strong whiteness" (StudUI Dome).
- 2026-10-15, pictures: Fluent emoji swaps (bags, coin, ferris wheel, wrench...) "all kinda look the same ... there
  isnt variety on the creativity of the icons". Shown four AI styles (brick-built, bold cartoon, glossy candy, noob
  scenes), he picked "the noob ones": the classic noob doing each button's thing; then the Blender dancing noob
  "color is off", so it was remade in the same AI style.
- 2026-10-15, the red dot on Daily: its gentle pulse was "zooming in and out slightly and looks ugly" and "the 1 isnt
  centered": badges stay still, their number optically centered.

**Why:** it matches the game's studded-parts look everywhere else.

**How to apply:** every new button (HUD, shop, prompts, windows) uses `ReplicatedStorage/Shared/StudUI` (square studs,
picture 0.8 of the tile; wide buttons: `StudUI.bar`, as on the playtime walls). New HUD pictures: the classic noob
doing the button's thing, same AI style as marketing/ui-icons/concepts/D_noob.png, cut out and run through
marketing/ui-icons/source/outline_emoji.py; never hand-drawn flat art. When showing options, show different styles,
not one family. Related: [[study-his-reference-photos]].
