# Work order: the HUD baseline (Brice, 2026-10-13)

Status 2026-10-14: built and Play-tested (code map: docs/DEVELOPER_NOTES.md "HUD"). The Figma mockup's studs are
drawn stand-ins; the game uses Roblox's studs texture.

Brice's words: "on the left add the starter pack with a value tag, then buttons under it with a shop, then daily
under, then settings. on the right, an admin photo button and animations, using the reference photo. use figma, make
it studded, interactive, hovering over them has a click sound, clicking them has a different prominent click sound,
clicking on something that brings up ui should have an animation that brings it up, as well as when u click out it
has a removing animation, make it clean and interactive, when u press it it goes down like a button ... lets get the
baseline going and we can later add iterations to the ui and stuff inside it like settings."

## His references
- Photo 1 (a Daily Rewards popup): everything Lego-studded, thick dark outlines, chunky white text with a dark
  outline; popup = a colored studded title bar (icon + title) and a red square studded X; tiles with a status pill.
- Photo 2 (a troll tower's HUD): big pictures with no frame and a white outlined label under each, at mid height:
  Starter Pack on the left (a gift box, green "x3 Value" tag above), Admin (a black square logo) and Animations (a
  blocky character in a pose) stacked on the right; a music button bottom right; Roblox's hotbar with drawn icons.
- His picks: studded tiles (Vault/memory/studded-buttons.md); uploads OK for the pictures; Admin's picture = a black
  square with "ADMIN" (our own, not HD Admin's logo). Copy the trend, never the games: our own drawings.

## Build
1. Figma file "TROLL Ragdoll Tower UI": a style kit (studded tile in each color, its pressed state, label, value
   tag, window with studded title bar + red X), the six pictures (gift box, shop, calendar, gear, ADMIN, a blocky
   character in a pose), the HUD at 1920 x 1080 with Roblox's chat box and player list drawn in, a phone layout, and
   the window open / close frames. Brice looks at it; the game gets the same look.
2. Pictures: export each from Figma (PNG, transparent, 512), upload to Roblox (Studio MCP), keep the ids in code.
3. Code: one shared module for the studded look and feel (tile button, window, sounds) so the HUD, the playtime walls
   and later windows look and act the same; a HUD LocalScript that builds the six buttons and their windows.
   - Look: rounded face covered in Roblox's own studs (3 x 3, the Studs surface texture: Brice, 2026-10-14, "1-1 to
     roblox studs"), darker lip under it, dark outline, Fredoka One, white text with a thick dark outline (fills the
     holes in a / o); the picture sits in the middle of the tile, 64% of it (bigger hid the button); label under it.
   - Feel: hover (mouse, gamepad selection) = tile grows a little + a soft hover tick; press = the face sinks onto its
     lip and the tile shrinks a touch; release = springs back + a prominent click (a different sound).
   - Windows: open = backdrop dims + light blur, the window pops up from small with a little overshoot + open sound;
     close (red X, a click outside the window, gamepad B) = shrinks and fades out + close sound. One window at a time
     (opening another swaps). Contents: empty for now ("coming soon"), filled in later passes.
   - Layout (Roblox-Core rule, 1920 x 1080): left column below the chat box (top >= 436 px), right column below the
     player list (top >= 402 px), 16 px from the edges; shrinks to fit shorter screens. Phones: a 2 x 2 grid on the
     left under Roblox's top bar, the right pair top right, clear of the thumbstick and jump button.
   - Every button: mouse, touch, gamepad (GuiService selection: ButtonSelect enters the HUD; B closes a window).
4. Sounds: Brice's RBLX_UI kit ids for hover / click / open / close (src/ReplicatedStorage/RBLX_UI/AudioConfig.luau);
   find Creator Store alternatives (Roblox-licensed libraries) for him to pick by ear.
5. Test in Play: screenshots of the HUD at 1920 x 1080 and on a phone (emulator off right after), hover / press /
   open / close probes; then commit, docs/DEVELOPER_NOTES.md, Vault/work/archive/ui.md.

## Not in this pass
Window contents (shop items, daily rewards, settings toggles, poses, admin commands), music button, hotbar icons,
restyling the ESCAPE / timer / pop-ups. Prices and purchases: Brice's call later.
