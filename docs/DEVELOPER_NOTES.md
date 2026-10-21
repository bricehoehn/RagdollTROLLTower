# Ragdoll Troll Tower: Developer Notes (current-state technical reference)

> Living-notes rule: any change to architecture, remotes, save data, config or tooling updates this file in the same
> change. Describe the current state only; this is not a changelog (history lives in git).

## State (2026-10-13)
- No game code from v1. Brice scrapped game v1 (the whole game + map) to start over and bring parts back one at a time.
  Everything is in `archive/game-v1/` (README: each part, its files, what it needs; v1's full code map:
  `archive/game-v1/docs/DEVELOPER_NOTES.md`) and in git tag `game-v1`.
- `src/ReplicatedStorage/RBLX_UI`: Brice's UI kit (ModuleScripts only); `Troll.local.luau` uses it for the grab / throw HUD
  (timer, hints). ESCAPE and SET DOWN are StudUI.bar buttons (Brice, 2026-10-14: "make this button have studs like all
  other ui"; red 235,70,70 / green 53,199,89, 300 x 104). New UI uses `Shared/StudUI` (below).
- Prices on screen (Brice, 2026-10-15: "all areas of the game showing a price should reflect the price THEY pay, if
  they have a discount"): `Shared/Prices.luau` (client) asks MarketplaceService:GetProductInfoAsync from the player's
  own game for every ShopItems pass / product at the start (one at a time, 3 tries) and for outfit bundles on first
  ask; PriceInRobux = what they pay (a bundle answers only UserBasePriceInRobux and PriceDiscountDetails: base minus
  the discounts). Measured on Brice's account in Studio: Roblox Plus 20% (Nuke 89 -> 72, carpet / grapple 399 -> 320,
  Admin 799 -> 640, spins 25 / 99 -> 20 / 80, unlock 16 -> 13, Escape 8 stays 8, doll bundle 175 -> 140). Until it
  answers, the list price in ShopItems shows. Used by: the Shop / Starter Pack buttons (StoreUI), the Admin pitch,
  Daily's buy bars, ESCAPE, the playtime walls' button and prompt, the lobby pedestals' price lines (Pedestals.local,
  the Nuke's too) and the outfit room's Try On / Buy prompts (Pedestals.local rewrites the server's text). The Starter
  Pack's "% OFF" tag still compares list prices.
- HUD (Brice, 2026-10-13; work order docs/archive/HUD_PROMPT.md; design: the Figma file "TROLL Ragdoll Tower UI",
  figma.com/design/xbqEkMpJjO5VVEo3hNGF6m): `StarterPlayerScripts/Hud.local.luau` builds ScreenGui `Hud` (DisplayOrder 8,
  IgnoreGuiInset) with six buttons, each opening its own window (contents below, else "COMING SOON!"): left Starter Pack
  (green value tag from StoreUI.packTag(), pulsing), Shop, Daily, Settings; right Admin (black, "ADMIN" on it), Animations. Layout: PC / console:
  left column from y 436 (under Roblox's chat box: it can't go higher), the right pair in the screen's bottom quarter
  (centred at 84% of the height, between 70% and 16 px from the bottom; Brice, 2026-10-20: Roblox's player list grows
  over anything higher in a full server and can't be shortened; 87.5% sat "too close to bottom"; at 1920 x 1080 Admin
  y 799-902, Animations 913-1016), 12 px in, scale = screen height / 1080 (max 1.3, fitted to the room left; under
  0.8 the left four become a 2 x 2 grid); phones (touch, no keyboard): one column down the left side, all one size,
  centred at 45% of the height between Roblox's top bar and 72% (the thumbstick), the right pair level with it (above
  62%: the jump button), 10 points from the sides with ScreenInsets None (the device safe area kept them ~65 points
  in). Every button at SIZE 0.75 at most, PC / console x PC_BIGGER 1.25 (Brice, 2026-10-19: "ui is too small on pc";
  also the windows up to 1.25 x 760 wide, the toasts and the held / holder buttons at 1.0 instead of 0.8 on PC;
  phones unchanged). Bottom left, `Stats` (Brice, 2026-10-20, his reference photo: a troll face + "14 Kills" over a
  cash stack + "3,200"): two rows, a picture (1.3 x the row tall) + outlined words: StudUI.Icons.Trolls (a purple devil
  face) "N Trolls" (the leaderstats Lifetime Trolls column) over StudUI.Icons.Cash (the noob on a cash pile) "$3,200"
  (Cash via Shared/Money); 300 x (2 x 60 + 26) design px at the tiles' scale (the gap keeps the pictures 8 px apart:
  Brice, "theyre touching" at 6); press the cash row = the Shop. PC: 12 px
  in, 16 px off the bottom (281 x 137 at 1920 x 1080); phones: right under the left column. Every Troll (remote
  Trolled from Server/Trolls, with the Cash paid): a pop at 34% height, centred, the cash stack (StudUI.Icons.CashStack;
  the devil face when nothing was paid) + "+$100" (green; "+1 TROLL" when it
  paid nothing), springs in 0.35 s, waits, flies 0.55 s into the cash icon (the troll icon when nothing was paid),
  shrinking, words fading; then the row bounces and counts up 0.4 s. Sounds (Shared/Sounds): TrollCash as it pops
  up when it paid (the cha-ching, 79092241399434), TrollTing as it lands (Roblox GUI - Purchase). The cash number waits for pops in flight (a
  new balance waits 0.3 s for its pop). Pictures: Brice's picks from two Figma AI sheets (marketing/ui-icons/concepts/
  E_stats_noob.png #4, F_stats_3d.png #6; 2026-10-20), cut out + outlined like the HUD's (marketing/ui-icons/Trolls.png,
  Cash.png). The layout
  re-runs when GuiService.TopbarInset changes (its height is 0 for a moment on join)
  (Brice, 2026-10-17: "the buttons are huge", then "centered, maybe slightly
  upwards but not too high, lined up on the left side ... the other 2 admin n stuff on the right"; a ~390-point-tall
  phone: ~44-point buttons with all four, more without the Starter Pack). Tested in Studio: PC and phone layouts. Pictures only, no words under
  the buttons (Brice, 2026-10-14: "remove the words"; StudUI.button still takes a Label for other uses). The left
  column sits EDGE in from the left, like the right pair from the right (not centered under the Starter Pack). The
  Starter Pack button hides for good once OwnsStarterPack (0.8 s after buying: its window closes, the rest move up);
  the creator owns every pass, so in Studio set workspace attribute DevShowStarterPack = true to see it. Studs:
  4 x 4 on the big buttons (size >= 100: Starter Pack, Admin, Animations), 3 x 3 on Shop / Daily / Settings.
  Two-tone and shine (Brice, 2026-10-15, from a looks page: "the shine and two tone really nice adds depth"; gloss was
  turned down; then "soft dome but a little less strong whiteness" of four redone gloss looks): each spec's top /
  bottom colors (its `color` stays the window's title bar), and a glint every 4.8 s,
  each button 0.37 s after the one before. A red dot on Daily (StudUI.dot) counts what waits there: Spins + 1 while the
  free claim is ready (DailyAt + Daily.Every passed, or never claimed); checked every second and on attribute changes.
  Windows with contents (a spec's `fill`): Starter Pack and Shop (`Shared/StoreUI.luau`); the rest say COMING SOON.
- Shop window (`StoreUI.shop`): a scrolling 3-wide grid of cards for `Shared/Store.luau` Order (Nuke, MagicCarpet,
  GrappleHook, FlySwatter, SpeedCoil, JumpCoil, Escape; Store.Blurb = each card's line): a 3D preview (a ViewportFrame
  of ReplicatedStorage.StorePreviews.<key>, copies of ServerStorage.Art made by Shop.server: streaming can unload the
  lobby's pedestals), the name, the line, and a StudUI.bar: green R$ price, gray OWNED for a pass you own (player
  attribute Owns<Key>), gray SOON in the live game while its Id is 0. Escape's card: a red tile, "You have N".
  Buying: remote ShopBuy(key) -> Shop.server `use` (an owned pass: nothing; Studio + Id 0: granted free).
- Starter Pack (`StoreUI.starterPack`; ShopItems StarterPack, a pass, R$ 29, Brice 2026-10-14: "Both coils + 3
  Escapes"): its window shows the three things in it, "Worth R$ 40 on their own", the buy button. Owning it (bought
  or checked on join) sets Owns for its Includes (SpeedCoil, JumpCoil) and calls Saves.giveStarterEscapes (3, once
  ever). The HUD tag reads StoreUI.packTag(): how much less than one by one, floored: "27% OFF" (29 for 40).
- The UI for other games: `Documents/RBLX_Creations/RBLX_UI` (Brice, 2026-10-14: "replace the old ui file with this
  ui that we have made in this game ... easily recyclable"; updated 2026-10-15 at master 4749cb6: "save this in my UI
  file all the updates ... including my wheel"): StudUI (same code) + StudUI.Hud (Hud.local's columns / phone grid /
  windows, made generic: specs with fill / visible / onClick / top / bottom / dot, Ready, OnOpen, Shine) + StudUI.Wheel
  (DailyUI's wheel, made generic: Wheel.new / spinTo / odds, Wheel.pick for the server) + StudUI.Settings
  (SettingsUI's toggles and slider, made generic: rows on player attributes, OnChange to save) + a demo + the icons and
  outline_emoji.py. The old Midnight kit is kept beside it. A UI fix here may belong there too.
- `Shared/StudUI.luau`: the studded look and feel. `button(props)`: a holder TextButton (the hit box) > Body (UIScale:
  hover 1.07, press 0.95) > `tile`: Shadow (black 0.82, SHADOW_DROP 0.035 lower) + Lip (the base: the whole button's
  shape in the lip color, LIP 0.055 of the face's height showing under it (Brice: 0.12, then 0.085, looked too big), the only outline
  (EDGE 1/32 of the face's height, in a dark shade of the button's color: Brice found 1/22 near-black "too strong"), its width following the size) + Face (no outline: Brice saw notches where a face
  outline met the lip's; a UIGradient shines it toward the top) with Roblox's studs (an ImageLabel tiling
  `StudUI.STUDS`, props.Studs across a tile (default 3), 3 rows on a bar, 3 on a title bar, 15 down a window body;
  always whole studs: the count across is rounded so none is cut at the right or bottom edge) + picture (0.8 of the tile) / centered text; label under it; tag.
  Every tile (buttons, bars, title bars, the X) and plate (toasts) is two-tone with a soft dome (Brice, 2026-10-15:
  the HUD's look on every button): the face fades top -> bottom, from props.Bottom when given (the HUD's hand-picked
  pairs), else `StudUI.twoTone(color)` (HSV: top s x0.8, v x1.12 + 0.06, hue 0.03 toward yellow; bottom s x1.15, v x0.84,
  hue 0.03 away); lip and outline take the bottom's shade. The glint stays HUD-only. props.Shine = delay:
  `glint` adds a white sheet the face's shape (a child of Studs: over them, under the picture) whose UIGradient
  band (rotation 20, 0.29-0.71, peak 0.3) slides Offset -1 -> 1 every 4.8 s: no clipping needed, so it never shows
  outside the rounded corners. `dome` (every tile and plate) adds a white sheet the face's shape (also a child of Studs) whose
  vertical UIGradient fades transparency 0.74 at the top -> 0.93 at 0.3 -> 1 by 0.55: a soft light that follows the
  outline (the mock had 0.62; Brice wanted it a little less white). `StudUI.dot(button)` -> set(count): a red dot with a count on the top right, still (Brice: its pulse "looks ugly"),
  a 1 nudged left (Fredoka's 1 draws right of middle).
  `StudUI.text`: Roblox's text UIStroke only draws a hairline inside the holes of 8 / o / e / a (they showed the color
  behind: Brice, 2026-10-14, "the inside of the 2 circles on the 8 doesnt have the black lining"), so each label gets
  a `<Name>Lining` frame beside it (one ZIndex under, following its box, text, size, SizeConstraint and visibility) holding 8 dark copies
  of the text nudged around a circle by half the outline's width: the holes are lined like the outside. Every outlined
  rounded shape (lip, tag, window body) gets a `<Name>Backing` frame in the outline's color, 1 px bigger, one ZIndex
  under it, following its position / size: Roblox leaves a see-through hairline between a rounded fill and its
  UIStroke on the curves (Brice saw the world through the bottom corners while hovering). Press = the
  face and the top of the base sink by the lip's height (no lip left showing) + `click` sound; mouse hover / gamepad selection = grows + `hover` tick
  (gamepad selection also turns the outline white). `windows(gui)` = the layer (black backdrop 0.5 + Lighting
  StudUI_Blur 10, Modal frees the mouse; a click on it closes); `window(layer, props)` = 760 x 500 design (setSize
  keeps the shape): a tinted body with faint studs filling the whole window (one outline all round), the studded
  title bar inset 8 px inside it (Brice: a full-width bar's round bottom corners didn't line up with the body's
  sides), picture + title, red X, `Content` frame (x 0.04, y 95 / 500, 0.92 x 378 / 500: a 1.85-wide box);
  open pops UIScale 0.2 -> 1 (Back out 0.32 s) + `open`, close 1 -> 0 (Back in 0.18 s) + `close`, gamepad B closes,
  one window at a time. Body and title bar are TextButtons: an Active Frame let clicks through. The backdrop is
  only a dim Frame (not a button), so a right-click drag on it still turns the camera (Brice, 2026-10-14); a short,
  still click or tap that no button took (UserInputService, gameProcessed false) closes the window; a hidden
  FreeMouse TextButton carries Modal (frees the mouse in first person / shift lock). The Shop's grid sizes its cards
  from the scroll's width without the windows' UIScale (StoreUI unscaledWidth): the pop's overshoot made 2 a row.
  Sounds: Roblox's own UI sounds (Small Click / Bright Click / Cute Pop / Paper Swipe, the RBLX_UI kit's ids).
  Pictures: `StudUI.Icons` = the classic noob doing each button's thing (gift box, shopping bag, prize wheel, wrench
  and gear, dancing; Brice, 2026-10-15, picked these of four AI styles after Fluent emoji swaps "all look the same";
  made with Figma AI: marketing/ui-icons/concepts/, cut out of their grey background, then the thin dark outline and
  soft shadow of marketing/ui-icons/source/outline_emoji.py; PNGs in marketing/ui-icons/). Lock is still a Fluent
  3D emoji (MIT: marketing/ui-icons/FLUENT_EMOJI_LICENSE.txt). The studs image = Roblox's Studs surface
  tile (client PlatformContent/pc/textures/studs.dds, tile 0: 2 x 2 studs) made into a light / shadow overlay
  (flat grey 128 = clear; darker = black, lighter = white, alpha = the difference): marketing/ui-icons/StudsOverlay.png.
  Text: Fredoka One, white, outline 0.16 of the box height over the world (fills the holes in a / o / e; an i's dot
  makes a lump in it, so the window placeholder reads COMING SOON!), ON_COLOR 0.1 on buttons, tags and windows.
  `bar(props)`: a wide button (Aspect = width / height), two rows of softer studs (0.35), text centered (an icon and
  the text centered as a group); the same feel (`feel`). Playtime.local's wall buttons (R$ / WATCH AD) are bars.
- Camera: Roblox's own (Brice, 2026-10-14, after trying lens looks: "make the camera stock like it usually is"; the
  lens script Camera.local was removed, it's in git history before this). Zoom-out limit: the place's StarterPlayer 128.
- `src/StarterPlayerScripts/Chevrons.local.luau`: the moving floor arrows (see ChevronPath below).
- `src/StarterPlayerScripts/Swings.local.luau`: the troll course's swings (see Workspace.TrollCourse below).
- HUD buttons wait for Shop's pass check (player attribute PassesChecked, set at the end of checkPasses): an owner's
  Starter Pack flashed on spawn before (Brice, 2026-10-14). Tested: not shown before the check, buttons after it.
- Chevrons.local: the lobby's arrows (paths inside Workspace.Base) are off (LOBBY_ARROWS false, Brice: keep the code);
  the coil course belt's still show.
- `src/StarterPlayerScripts/TrollButtons.local.luau`: the coil course's sweeper bar and conveyor belt (see Workspace.CoilCourse).
- Daily Rewards wheel (Brice, 2026-10-14; GameConfig.Daily, odds Brice OK'd): `Server/Daily.server.luau` owns it,
  remote Daily. "Claim": Saves.claimDaily gives the streak day's spins (day N = N spins, 1-7, then day 1 again) once
  Daily.Every (24 h) after the last claim; claimed again within Daily.Grace (48 h) the streak goes on, else day 1
  (agent's pick). "Spin": costs 1 Spins, the server rolls Daily.Prizes by Chance and answers ("Result", slice); a
  Forever / Spin prize is given at once (leaving mid-spin keeps it), the rest after SpinTime + 0.2 s. Forever ->
  Saves.markWon (already owned: Daily.Duplicate 3 spins); Life -> ItemTake free (MagicCarpetTop also sets
  OwnsMagicCarpetTop); Grant -> ItemGranted (Escape x1 / x3, PlaytimeSkip, Nuke); Spin -> +1. Chance <= Daily.Rare (1%)
  -> a toast to the whole server. Bought spins: products Spins1 (3718533179, R$ 25) / Spins5 (3718533265, R$ 99),
  ShopItems Spins = count, PaidRandom = refused in Shop's ShopBuy where PolicyService says
  ArePaidRandomItemsRestricted (Studio: allowed if the check fails). Studio only: workspace DevDailyReady = true skips
  the 24 h once. `Shared/DailyUI.luau` (Hud's Daily spec, window width 960): the wheel never turns as a GUI object
  (Roblox stops clipping inside rotated things: Brice saw colors spill); buildWheel's setAngle redraws it each frame:
  two half-wheel holders (ClipsDescendants) each painted with round half-discs cut by a hard-step UIGradient
  (Rotation = a - 180 leaves a .. a + 180 opaque), first the slice across the holder's start, then each slice starting
  inside it by start; lines (over everything), pictures and words on spokes turned to their angle. Pictures:
  DailyUI.roundIcon (the store icons are 150 x 150: middle 132 px, rounded), sized to fit inside their slice
  (ICON_AT 0.35 out, 2 * ICON_AT * sin(STEP / 2) * 0.95 across). The spin eases out (quint) 5 rounds onto the
  slice in Daily.SpinTime with a tick per slice; then a pop-up, confetti, a gold flash for a rare prize. Right
  column: day tiles, spins, SPIN, CLAIM / countdown, buy bars (hidden where restricted), ODDS (% and 1 in N).
  Tested in Play with real clicks: claim gave 1 (day 1), DevDailyReady claim gave 2 (day 2); spins landed where the
  server rolled (spin again +1, fly swatter in hand, carpet till you die in hand, playtime room opened, 1 escape
  0 -> 1); saved Spins / DailyAt / Streak and loaded back after a rejoin; 100,000 rolls of the server's method
  matched every Chance; the wheel looked right at rest and mid-spin (screenshots). Not tested: a real Robux spin buy,
  a forever win / duplicate, the rare toast, the nuke prize.
- Settings window (Brice, 2026-10-14: music, sound effects, the aim line; he said no to a shake / flash switch,
  hiding players and low effects): `Shared/SettingsUI.luau` (fill, Hud's Settings spec): three rows. Music volume:
  a studded slider 0-100% (drag or tap; steps of 5%), SettingMusicVolume 0..1 (nil = 0.5 = Music.Volume, 100% =
  twice that, 0 = off). Brice dropped the Music ON / OFF row and the corner mute button for it. Sound effects and
  Throw aim line: a studded ON / OFF bar, SettingSounds (Sounds.play skips every effect; StudUI.muted +
  UiFx.setMuted silence the button clicks) and SettingAim (Troll.local hides the aim line). All are your own player's
  attributes, which only your game sees (nil = on). Distance blur (2026-10-20, Brice: "a button that disables and
  enables it in settings"): SettingBlur turns the place's Lighting.DepthOfField on / off on your screen only. Four
  rows: ROW_TOP 0.073, ROW_PITCH 0.235, ROW_H 0.17 (centred, measured on a screenshot). Tested with real
  clicks and a drag: the toggles went OFF and effects stopped; dragging the slider to 80% set the music to 0.12.
- Sounds (Brice's picks, 2026-10-14; options and ids: docs/SOUNDS.md): `Shared/Sounds.luau` holds the effects and
  play(name, at?, scale?) (client only; every effect at LOUDNESS 0.75 of its listed volume: Brice, "all sounds 25
  percent quieter", the UI clicks in StudUI / RBLX_UI AudioConfig too; a 3D Sound on a part / attachment / spot, or everywhere when `at` is nil;
  Boom gets an EQ bass boost and a reverb tail and plays at 0.7 speed, ~5.8 s). Each game plays its own copy from what
  it already sees, nothing extra on the network: `StarterPlayerScripts/Sfx.local.luau`: Fx "Boom" (the nuke) ->
  Boom; Fx "Hit" with "SWAT!" -> Swat on the one hit, "BONK!" (the frying pan) -> Pan1 or Pan2 at random (Sounds.hit;
  the swinger's own game plays its hit at once and skips the server's: Items.local, HitHeardAt); a swatter or pan
  swing (any character's SwingAt change; your own set locally first, the server's echo skipped within 0.25 s):
  Whoosh1 or Whoosh2 at random, started so it's loudest (WHOOSH_PEAK 0.11 s in, played from 0.10) at SWING_PEAK
  (swatter 0.2 s: the sweep; pan 0.35 s: the slam, before the clank at ~0.39); tested: 9 swings, 9 whooshes on the
  hand, each started 0.24 s after the pan's SwingAt; any limp body (TrollCharacter + Ragdolled) whose torso was
  falling faster than 28 studs/s and stopped 24 of it in one frame (or faster than 28 overall and lost over half and
  24 of it: a wall) -> Land, always full volume (Brice), 0.35 s between two; only the clip's first slam (from 0.09 s:
  its silent start measured with AudioAnalyzer; to 0.6 s: its later stair thumps cut). Clip parts: Sound
  PlaybackRegion / LoopRegion (`from` / `to` in Sounds.List). Sounds.preload() (Sfx.local) keeps one loaded copy of
  each sound in SoundService.SfxTemplates and every play clones it: a brand-new Sound took 0.2 s+ to load before it
  made a sound; a clone starts in 1-2 frames (measured). Round 2 (Brice's picks): Fx "Throw" / "SuperThrow" -> Throw,
  "Grab" -> Grab, "Escape" -> Escape, "Hit" + "ROCKET!" -> Rocket, "AdminSpin" (Admin.server's spin, with SpinTime)
  -> Spin looped that long, "AdminJail" (Admin.server's jail) -> Jail, "Nuke"
  -> NukeSiren (0.45, its first 2.6 s looped through the warning + fall) + NukeFall when it drops, everywhere,
  "NukeReward" -> Bought, "TrollPress" (TrollButtons.server on a press, the cap) -> TrollPress, "Bought" (Shop's
  grant, to the buyer only, passes and products) -> Bought (a ding, everywhere). Tested in Play: every sound starts
  within 2 frames at its trimmed start; a real step on a TROLL pad played TrollPress; Spin looped and was gone after
  its time; the others from fake Fx. Not tested: a real Robux buy's ding (Studio's buy prompt), a real admin spin. Items.local's shoot(): GrappleShot at the muzzle, GrappleZip on the hook when it catches (hold > 0).
  Admin BOOM keeps Roblox's own Explosion sound.
  `StarterPlayerScripts/Music.local.luau`: GameConfig.Music: the APM track(s) in Tracks in turn (just Funky Disco
  Beats since Brice dropped the other two), Volume 0.075 (Brice halved it), everywhere
  (LobbyOnly false since Brice asked; true = full inside LobbyMin / LobbyMax, the Base box, faded out elsewhere over
  Fade 1.5 s); only the Settings slider sets its volume. Tested in Play: all 8 ids load; Funky Disco Beats loops at
  0.075 on the coil course too; Boom (EQ + reverb, 5.8 s), Swat and Land played from a fake Fx / a real throw; a real grapple
  shot played GrappleShot then GrappleZip on the hook.
- Admin pass (Brice, 2026-10-14; ShopItems Admin, pass 2037182315, R$ 799; GameConfig.Admin): the HUD's ADMIN window is
  `Shared/AdminUI.luau` (fill): without the pass, what it gives + a studded R$ bar (ShopBuy "Admin"; Shop's `sold`
  allows it); with it (player attribute OwnsAdmin, set by Shop's pass check) a panel (Brice, 2026-10-14: list on the
  left, buttons on the right): PLAYERS, a vertical ScrollingFrame on the left (x 0.02, w 0.28; YOU first, then by name;
  rows sized in pixels from the list, ~5.3 in view, rebuilt 0.15 s after the list's size settles; mouse wheel / swipe);
  on the right TROLL THEM five power bars (3 + 2, ROCKET / FLOP / JAIL / SPIN / BOOM), SIZE five bars (x0.5-x2), TIME
  2 x 2 (Morning 7 / Day 14 / Sunset 18 / Night 0); while a power cools down its bar wears a dark StudUI.cover over the
  whole tile with the countdown (its word hidden) and is off (holder attribute Disabled: no grow, sound or click); sizes
  have no countdown. Tested in Play: 12 rows scroll with the wheel, x2 from the new spot works.
  `Server/Admin.server.luau`: remote AdminUse(power, who, value): pass, per-power cooldown (Cooldown table: the five
  powers 60 s, Brice 2026-10-14; Size 0.5 only against spam; Time 10), a target in the server not in a spawn bubble or held / holding (yourself allowed). Rocket = Throw.fly up
  RocketUp 170; Ragdoll = Throw.fly 6 up ("FLOP!"); Jail = an anchored 18-part cage (floor, roof, 16 bars, scaled
  with the body) for JailTime 10, character attribute Jailed; Spin = an AngularVelocity on the root (the server makes
  it, the player's own game spins the body) for SpinTime 3, then Throw.fly ("DIZZY!"); Explode = an Explosion (looks
  only, BlastPressure 0) + Throw.fly sideways 70 + up 55 ("BOOM!", fire); Size = Model:ScaleTo (until death; not while
  limp), then WalkSpeed, JumpHeight and JumpPower put back (ScaleTo scales them: x0.5 walked 8, x2 32; Brice:
  every size walks and jumps like x1; tested through the real panel: x2 and x0.5 both 16 studs/s, JumpHeight 7.2,
  JumpPower 50); Time = Lighting.ClockTime tweened, back to the place's own when the admin who set it leaves. Refusals: a
  toast (Remotes.notify); an admin being held (Carried) can't use any power until let go (Brice, 2026-10-14; tested:
  FLOP refused with the toast while held). Throws blame the admin (Trolls). Troll.local: a rainbow ADMIN BillboardGui above the
  Trolls count, and TextChatService.OnIncomingMessage puts a rainbow [ADMIN] before an owner's chat messages.
  Tested in Play (Brice owns the pass as the creator): the window opens with the panel; JAIL caged me (the bar showed
  54), a real click on ROCKET launched me limp, x2 -> scale 2.00, SPIN turned me at 24 rad/s then I went limp, Night
  -> ClockTime 0, BOOM threw me limp (44 studs/s) and a second BOOM inside its cooldown was refused, FLOP answered.
  Not tested: on another player (2-player test), the time going back when its admin leaves.
- Analytics (`Server/Analytics.luau`, started by Main; Brice 2026-10-14: first actions, where they leave, what they open):
  journey "Visit" (places every 1 s after 2 s there: Lobby, Tower levels 2-4 / 5-7 / 8-10, Top room, the rooms, courses
  and arena by per-piece boxes, Lava, Outside; plus actions, windows, buys, Left game; first 40 steps a visit), onboarding
  funnel for new players (PlaytimeBefore 0: Joined, 1 / 5 / 10 / 15 / 20 / 30 min), funnel "Tower climb" per life
  (Spawned, Level 2-10, Top room), funnels "Troll course" / "Coil course" per life that goes there (Brice, 2026-10-14:
  the side routes made the climb funnel unfair: Entered, milestones = the builders' section Models grouped (ROUTES in
  Analytics: troll course 10 steps, coil course 8), End box, Took the prize = an ItemTake while in the end box; boxes
  are each section's bounds + 3 / 20 / 3, steps only go forward; tested in Play: all steps in order, a death starts a
  new life's funnel), custom event "Route" (Tower when a life reaches level 2, or the side course entered), funnel "Shop" (Looked: a store window or the first buy press; Buy prompt from
  Shop.use; Bought from ItemGranted for passes / products), custom events Action / Window opened / Admin power /
  Bought / Left game with the detail in CustomField01. Remote UiOpened(key) from Hud.local's toggle (whitelisted, 0.5 s).
  Studio sends nothing: lines go to workspace attribute AnalyticsLog (last 40). Tested in Play: places, Grab, Throw,
  Settings opened, shop Looked + Buy prompt (Nuke), Tried on outfit, Outfit buy prompt, Left game; no errors. Not
  tested: a real purchase's Bought step, live data in Creator Hub.
- Pop-ups (Brice, 2026-10-14: "any pop ups at the top ... just like our buttons ... aside from the shadow at the bottom
  since they arent pressable"): every message is `Shared/StudUI.toast(text, {Color, Duration})`: a studded plate
  (`StudUI.plate`: a button's face, shine, studs and thin outline; no lip, no shadow) in its own ScreenGui StudToasts
  (DisplayOrder 50) at the top middle, sized with the screen like the HUD, up to 3 stacked (the oldest goes), popping
  in and shrinking away; it returns a dismiss function. Users: the server's Remotes.notify(player, text, kind) (kind
  "error" red, "success" green, else blue: Troll.local), the shop's ShopNotice (green for "Bought / Got ...":
  Pedestals.local; it was Roblox's grey corner notification), the throw tip (green, two lines). Roblox's own chat and
  purchase prompts can't be restyled. Tested in Play: a red, a green and the two-line tip stacked at the top, all gone
  after their time, no errors.
- Ragdoll + grab / carry / throw, back from v1 unchanged except where noted (how each works: v1's code map,
  archive/game-v1/docs/DEVELOPER_NOTES.md "Grab, carry, throw"): `ReplicatedStorage/Ragdoll` (the reusable ragdoll),
  `Shared/GameConfig` (all the numbers), `Shared/CarryPoses` (7 poses; everyone uses Classic until the Animations
  menu comes back), `Server/Remotes` (Notify, Fx, Grab, Throw, SetDown, SaveSettings, Escape), `Server/Ragdolls` (big falls
  ragdoll you mid-air, flailing via `Shared/Flail`; `burn`: the lava sea, Workspace.Lava below), `Server/Carry`, `Server/Throw`,
  `Server/DevTools` (Studio: the test noob + switches, docs/STUDIO_TESTING.md), `Server/Trolls` (the Trolls count),
  `Server/Main.server.luau` (starts Ragdolls, Trolls, Carry, DevTools), `StarterPlayerScripts/Troll.local.luau`
  (click / tap / R2 input, the holder's timer, the ESCAPE button, carry poses, aim line, Trolls over heads, pop-ups).
  Changed from v1: the controls and feel below (Brice, 2026-10-13; numbers in GameConfig Grab + Throw); throws are
  still counted (player attribute Throws) but not shown or saved.
  A thrown body flies its held end first (Brice, 2026-10-19): each carry pose's Lead (Shared/CarryPoses; Classic =
  Head, held by the shoulders) is the part the throw pushes; Throw.fly(opts.Lead) spins it toward the flight (Throw
  LeadTurn) and an AlignOrientation "ThrowLead" on the torso keeps it pointing along the velocity (up the arc, then
  diving; LeadTorque) until the first hit (losing 6 studs/s in a frame), a near stop or 4 s. Poses without Lead, swats,
  pan hits and admin powers keep the random tumble. Tested on the noob: head 9-20 degrees off the flight all the way.
  A flying body (Throw.fly: throws, swats, pan hits, admin powers) goes through the walls its player can walk through
  and only those (Brice, 2026-10-16): the group wall (tag GroupWall) when InGroup, each playtime wall (tag
  PlaytimeWall) Shared/Playtime.isOpen says is open: NoCollisionConstraints (folder PassWalls in the character) until
  the flight ends. Those walls stay solid on the server (each client opens them for its own character). Tested: swatted
  at the group wall, not in the group: bounced back (7 studs in front); in it: flew through (1.9 past); constraints
  picked the group wall + playtime walls 1-2 when those were open, none when not, gone after getting up.
- Trolls (Brice, 2026-10-13): above every player's head "1 Troll" / "N Trolls" = players who died because of you this
  life; nothing at 0; dying sets yours back to 0 (player attribute Trolls; Troll.local's BillboardGui TrollCount,
  hidden at 0, tier colors 10 / 50 / 100 / 500; it, the BountyTag and the AdminTag sit at StudsOffset (straight up on screen: the head-relative StudsOffsetWorldSpace slid them sideways while limp; fixed + tested lying down 2026-10-21) and follow a new Head when an outfit try-on swaps it: pinned to the destroyed head they floated at the map's origin, fixed + tested 2026-10-14; a label is also destroyed when its body leaves Workspace, so none outlives a death). `Server/Trolls.luau`: Trolls.blame(victim, by) from Throw.fly
  (throws, the swatter, the grapple's yank), knockNear (a thrown body knocking someone over: the thrower), Carry.grab
  (dying in your arms or dropped somewhere deadly) and the nuke (the buyer); Trolls.freed when they get up
  (Ragdoll.Changed off) or are put back on their feet (Carry.letGo). A death (Humanoid.Died of any TrollCharacter)
  counts for the blamed player if the victim hadn't been back up for more than 3 s (GRACE). Tested in Play: slapped
  the noob, killed it while limp: Trolls 1, "1 Troll" over my head; killed after it had been up ~5 s: no count; I
  died: 0, label hidden. At GameConfig.Trolls.Outline (5) the server puts a Highlight TrollOutline on your character
  (Brice: "a red line around the curves of ur body when u get 5 trolls"; outline only, OutlineColor red, DepthMode
  Occluded: not seen through walls; Roblox's outline width is fixed, thin); removed below 5, so dying (count 0)
  takes it off. Tested: 4 none, 5 on, 6 still one, 0 off, died at 5: off, the new body has none.
- Grabbing: a click (tap, R2) fires Grab(target?) with the nearest player the client sees within Grab.GrabRange (8,
  root to root; Brice: "about a stud further than the length of the arms"; measured: the lunge's fingertips reach 2.66
  in front of the root, and 6 already grabbed at 5.8; tested: grabbed at 6.8) and
  not behind (a protected one only if nobody else is there) and plays the swing at once (predicted). Moving faster
  than 2 studs/s when the swing starts (Moves.grabMoving, decided once: checked every frame, a body slowing down
  mid-swing flickered between lunge and walk), the swing leaves the hips, knees and Root to the walk animation (only
  the arms and waist swing; Brice: "the legs stop walking when ur going to grab someone"); standing, the full lunge
  (tested: walking + R2, the right hip cycled 6-72 degrees every frame through the swing, never at rest; standing,
  it reached the lunge's 52). A swing that catches nobody, and the throw's follow-through, ease in from and out to
  the animation (moveArms returns blend weights, overlay merges them; not on the carpet or a body with no animation
  playing, which keep the old mix to standing): eased out to a standing pose, the walk took the arms back in one
  frame (Brice: "abruptly resets ur arm positions"; measured 13 and 31 degrees at the end and start of one swing, up
  to ~70 mid-stride). Tested: walking + a missed R2, the joints moved at most 6 degrees a frame at both ends (the
  walk's own pace); a catch eased into the hold; a throw eased out at most 5 a frame. Server: swing
  cooldown, then `Carry.grab` if `refusal` allows (range ServerRange, cooldown, states, the spawn bubble: ProtectedUntil
  or any ForceField on the target; Carry.Start turns SpawnLocation bubbles off, ours: see "Spawn drop" below; the pair block), else just GrabAt (a swing at nobody; "apart" gets a toast, a protected target no words: Brice). `Carry.grab` welds the body where
  it stands (CarryWeld attributes From / Hold = its C0 there / in the arms) and sets GrabAt; every client plays the
  swing (arms shoot out, settle into the hold by Grab.Lunge, or back down on a miss) and glides a caught body in with
  a little hop (Grab.PullIn, timed from when that client first sees the weld); the server sets C0 = Hold after PullIn.
  The held pose (CarryPoses Target) blends in over the same PullIn from the pose each joint was in on the first
  carried frame (Moves carried / carriedStart / carriedFrom; Brice: the body changed to the held pose before the grab
  began: measured, the arms jumped 138 degrees in one frame). Tested side-on on the noob: the arm rose 0 -> 168 over
  0.24 s, at most 8 degrees a frame; the body's turn into the arms 1-5 a frame; thrown, it got up at rest. (The
  server still poses it at once: Transform doesn't replicate, only its own copy, for a throw's limp start.)
- Carrying: the pose's Offset, CarrierHip, the throw swing (SwingMove), the charge lean and the aim line's start are
  multiplied by the carrier's GetScale() (Admin Size; Brice 2026-10-14: enlarged, the body wasn't in your hands; tested
  hands-to-chest x0.5 0.15 / x1 0.40 / x2 0.98 studs). Grab reach with sizes (Brice: "a x2 person can grab a .5
  person without affecting how a 1.0 would grab"): client and server compare roots as if on one floor (+3 x the scale
  difference in y) and the range x max(1, your scale); tested by real clicks: x2 grabbed a x0.5 7 studs away (the old
  rule missed at 8.3), x1 vs x1 still grabs at 7.9 and not at 8.5. Up to Grab.MaxSeconds (120). Arm-held poses (CarryPoses Torso = true) weld the body to the carrier's
  UpperTorso (C0 from the rig's rest attachments), so it moves with the arms; clients soften the carrier's Root +
  Waist walk animation to Grab.CarryBob. Pose loops run on server time on every client, and the server poses carried
  bodies too (Carry's PreSimulation loop), so a throw / drop goes limp from the pose everyone saw (it used to snap to
  the standing pose: the server never saw the client-side pose). Only the carrier's screen shows the timer (bottom
  middle, lifted above Roblox's hotbar: holder at 1, -86 PC / -66 phones). The throw tip ("Hold click, let go to
  throw / Press E to set down"; R2 + X on gamepads; touch: SET DOWN) shows at the top middle for 3.5 s, then fades,
  on your first 3 holds each visit (Brice 2026-10-14: it sat under the hotbar). Any let-go blocks those two from
  grabbing each other for Grab.PairCooldown 3 s, Grab.SetDownPairCooldown 1 s after a SET DOWN (Brice, 2026-10-15),
  none after an Escape (`Carry`'s `apart` table; DevTools' DevDummyGrab / DevPlayerGrab clear it with
  `Carry.forgetApart`: test the wait with the real Grab remote, `Remotes.Grab:FireServer(noob)` from the client).
- Set down (Brice 2026-10-14: "a set down button where they arent ragdolled ... smooth like when picking up"; "drop
  someone rather than throw by pressing E"): E / gamepad X (Grab.SetDownPad; ButtonB is Roblox's own) / a green SET
  DOWN button on touch screens (ESCAPE's size, under the timer) -> remote SetDown -> `Carry.setDown`: SetDownAt on
  both bodies, CarryWeld attribute Down = the C0 of `standSpot` (Grab.SetDownAhead 3.5 x the carrier's scale in front,
  facing them, feet on the carrier's floor); every client glides the body Hold -> Down over Grab.SetDown (0.2 s, a
  0.4-stud lift; 0.3 until 2026-10-15), the held pose eases to standing and the carrier's arms back to the animation;
  the server sets C0 = Down and `letGo("SetDown")` 0.03 s after (was 0.1; on their feet, not limp; the other let-gos
  use standSpot too). The carrier's own screen starts it on the key press (Troll.local predictSetDown: the same
  standSpot math, the carry pose's CarrierHip taken off; m.downPredicted / m.predictDown; the server's SetDownAt doesn't
  restart it and its Down takes over mid-glide; measured: within 0.13 studs and 2 degrees of the server's) (Brice,
  2026-10-15: "it doesnt feel very responsive": it waited a round trip, then 0.3 s, then 0.1 s; now the body moves on
  the first frame after E and is let go at 0.26 s in Studio). While you
  hold someone the client turns ProximityPromptService off (E is the prompts' key too) and binds E / X at High
  priority; no throw or charge while setting down (both sides). Analytics action "Set down". Tested in Play: E ->
  0.3 s glide, at most 0.08 studs a frame, a 0.09-stud settle at the let-go, the noob standing (Running), facing me,
  3.5 in front, prompts back on; gamepad X the same; phone (iphone_17_pro simulated) tap on SET DOWN the same (a
  missed tap throws, like any tap on the screen while holding).
- Being held: the client turns Roblox's reset button off (SetCore ResetButtonCallback false, retried until it works)
  and shows ESCAPE R$ <ShopItems.Escape.Price>, or ESCAPE (n) while the player attribute Escapes = n > 0 (Brice,
  2026-10-15: with the price on it "they wont know they have any") (gamepad X). Escape remote: a bought escape left over (player
  attribute Escapes) is used, else ServerStorage.ShopUse buys one (Shop.server.luau: Id 0 = free in Studio, "coming
  soon" live; else the product prompt). ItemGranted "Escape" adds one and uses it at once if still held (letGo
  "Escape": back on their feet, the carrier stays on their feet and no PairCooldown between the two (Brice, 2026-10-15:
  "the other person doesnt ragdoll, that way u can get payback on them"; it knocked them over before),
  ProtectedUntil = now + Grab.EscapeProtection 10 s: like the
  spawn bubble, nobody can grab or knock them; Fx "Escape": "ESCAPED!" and Troll.local's addLocks pops StudUI.Icons.Lock
  pictures around them every 0.22 s for those 10 s, each grows, drifts out and fades in ~1 s).
- Throwing: hold the click (screen, R2) to charge, let go to throw (a touch that moves > 24 px is a camera drag and
  cancels). Remote Throw(power 0..1) -> `Carry.throw`: ThrowAt on the carrier, C0 jumps to the swing's end
  (Throw.SwingMove), `letGo("Throw")` after Throw.Swing -> `Throw.launch(target, thrower, power)` one Heartbeat after
  the weld goes (every screen has the body loose before it flies; flung in the same frame, the thrower's own game could
  still hold it welded while it flew off), and for Grab.ReleaseApart 0.6 s the thrown / dropped body can't touch the
  one who let it go (`keepBodiesApart`: NoCollisionConstraints across every part of both bodies, 256 for R15; it left
  the arms overlapping them and the push moved the thrower, mostly mid-air: Brice, 2026-10-15, "sometimes their own
  body will grab me and pull me with them slightly"; not reproduced in Studio, both causes suspected; tested: ground and
  mid-air throws fly as before, the thrower doesn't move). 2026-10-16, Brice's live clip of a throw while walking and
  jumping ("i get lifted with the character"): the root parts had been left out, and a walking player's
  HumanoidRootPart is solid; now in, and 0.35 s -> 0.6 s (live the body reaches the thrower's screen a ping late).
  Still not reproduced in Studio (with 0.2 s fake lag a walk + jump + throw rose 7.53 studs, the same as a plain
  jump, before and after); cause suspected; tested after: 256 pairs (31 with a root part), gone after 0.60 s:
  The x2 Throw pass (ShopItems.StrongThrow, 2037842320, R$ 49, sold in the HUD Shop): ThrowPath.strength(player) =
  Throw.PassBoost (sqrt 2: twice as far) for an OwnsStrongThrow player, used by Throw.launch and Troll.local's aim
  line. Tested: owning it took the full throw from 24.0 to 48.0 studs; its Shop card shows (no picture yet: "x2").
  `Shared/ThrowPath.velocity` toward the thrower's HumanoidRootPart facing (not the camera), distance from MinPower
  (a tap) to the full throw over ChargeTime. Half the thrower's own motion carries over, but only along their facing
  (and up / down): strafing with shift lock + A / D slid the throw and its aim line sideways (Brice, 2026-10-13: "it
  should only ever throw them exactly where ur player is facing"). Tested strafing at 16 studs/s (AutoRotate off):
  the aim line stayed 0.02 degrees off the facing, the throw landed 47 studs ahead, 0.5 to the side. Clients draw the swing (the thrower's own starts at release, predicted)
  and, for you, a wind-up while charging; the aim line is one white Beam (attachments in Terrain, curve sizes = the
  exact parabola) to where the throw lands, from ThrowPath.
- `Throw.fly` (every throw, slap, pan hit, yank, admin knock): limp with joint friction x (1 - Throw.Floppiness 0.8)
  (20% of Roblox's: 0.85 until 2026-10-15, Brice "slightly more firm"; the nuke too), bouncy (elasticity Throw.Bounce
  0.8) only while it flies: slower than LandSpeed 4 for LandHold 0.25 s puts the parts' own properties back, faster
  than Rebounce 15 (hit again, a floor gone) makes it bouncy again (Brice, 2026-10-15: lying still the body "appears
  to jitter a little"; measured on its own screen, a bouncy resting body's limbs twitched up to 4.2 degrees a frame,
  not bouncy 1.0). The restore goes over every part: it went over the saved properties, which hold nothing for
  Roblox's defaults, so a thrown body stayed bouncy until it respawned (fixed). Tried and dropped: locking a resting
  body into one piece (welds across its joints): it rocked as a whole 0.4-1.5 degrees a frame, no stiller than
  floppy; limbs not colliding with each other: worse (they slid through each other).
- RestFreeze (Ragdoll Settings, 2026-10-15; Brice: resting bodies "jitter in place after settling", then "sure try it
  ... prep to revert it"): a limp body whose every part has been slower than RestFreezeSpeed 2.5 studs/s and
  RestFreezeSpin 4 rad/s for RestFreezeHold 0.5 s (1 s until 2026-10-16, Brice saw that second of wobble live: "sure
  .5 lets do it"; tested with 0.2 s lag: froze 1.4 s after the torso stopped, 0.13 studs at the freeze on its own
  screen (1 s: 0.07), still while frozen, a swat moved it after 0.022 s), with ground under the torso, gets every body part anchored by the
  server in its average pose over that second. Why: every screen but the one simulating a resting ragdoll gets it
  through Roblox's network smoothing, which guesses between updates and snaps back on each (measured in Studio: the
  receiving side's torso wandered ~0.5 studs, limbs jumped 4-6 degrees a frame, while the simulating side lay still
  within 0.02; the same with the old bounce / joint settings, and whoever simulated it). Anchored parts aren't sent
  that way: every screen shows one still pose. Unfrozen at once by Ragdoll.start (on a limp body) / claim / fling /
  stop, so hits, yanks (the grapple), throws, the nuke, the lava, grabs (Carry.grab stops the ragdoll) and getting up
  all act on it the same frame; by a moving unanchored thing touching it (faster than 2 x RestFreezeSpeed: a player
  walking into it, a body landing on it); by the ground under it moving, losing CanCollide or going; or by the body
  being moved more than 0.5 studs (a teleport, a jail). Anchoring every part, not one per assembly: R15's root joint
  still moved the lower torso 0.17 studs. Tested in Studio: froze 1.9-5 s after going limp (its flight, then 1 s
  still), nothing moved while frozen (all 16 parts), on its own screen the freeze is one frame of 0.05 studs / 1.4
  degrees; a swat while frozen moved it within 1 frame; getting up while frozen stood up normally, nothing left
  anchored, the body its player's again; the noob froze ~3 s after a throw and got up by itself; the floor moved under
  it: unfrozen in 0.11 s; a ball rolled into it: 0.13 s; a dropped, frozen noob grabbed: carried. Not tested: two
  players (how it looks on another screen live), a real grapple yank (same path as the swat). Off: RestFreeze = false
  (one line). The RBLX_Ragdoll kit doesn't have it. Backup rule RestFreezeLoose 1.5 s (2.5 until 2026-10-16; 2026-10-15, after Brice's live
  clip: a thrown real player lying on the floor snapped its upper body up and down ~15 times a second on his screen,
  the same smoothing wobble, stronger over a real network): the torso alone slower than RestFreezeSpeed that long
  freezes it too, in case live limb speeds read too noisy for the main rule. Tested with Studio's
  IncomingReplicationLag 0.2: froze 1.86 s after going limp, nothing moved while frozen, a swat moved it after 0.022 s,
  0.07 studs at the freeze on its own screen; with the main rule forced off, the backup froze it once the torso had
  been slow 2.51 s. Brice (2026-10-15): the test noob doesn't act like a real player (the server simulates it): test
  ragdoll behaviour on your own character (DevSwatMe), with lag, and still say what only a live test can show.
- The ragdoll for other games: `Documents/RBLX_Creations/RBLX_Ragdoll` (Brice, 2026-10-14: "extract the code in which
  the physics for ragdolling works so we can implement it in a new game"; reusable scripts live in RBLX_Creations), as
  it went live (d295385): the core module (same code), Config, Flail (no CarryPoses), RagdollServer (falls + flailing
  from Server/Ragdolls), RagdollClient (startClient, Falls.local, Troll.local's stand-up blend); game attributes
  swapped for NoFallRagdoll / NoFlail / NoStandBlend. Its README: install, API, tests. A ragdoll fix here may belong
  there too.
- Getting up (`ReplicatedStorage/Ragdoll`): a Settle ragdoll waits MinTime (every ragdoll here: Falls.MinTime /
  Throw.MinTime 0.5; the nuke too), then for the body to rest SettleHold 0.5 plus Settings.GetUpDelay (0 here): 1 s at
  the earliest (Brice, 2026-10-14: "make it 1s"; 2 s before, from 2026-10-13's "too long, make it like 2 seconds", and
  3.2 / 4.2 before that; tested: CanGetUp 1.02-1.03 s after going limp in a fall); then NPCs stand up and players get CanGetUp = true and stay limp until they jump, or stand up by
  themselves Settings.AutoGetUp 7.5 s after going limp (Brice, 2026-10-14: "auto stand up from ragdoll after 10
  seconds", 2026-10-15: "make auto stand 15 seconds", 2026-10-16: "7.5 seconds"; tested 2026-10-15: a swat, no jump: up by itself at 15.05 s,
  frozen from 1.94 s, nothing left anchored; counted from the latest knock; carried bodies aren't Settle ragdolls, so holds are untouched; tested: a
  fall, no jump: CanGetUp at 2.1 s, up by itself after 10.04 s limp, Running) (Ragdoll.startClient sends UserInputService.JumpRequest to the folder's GetUp RemoteEvent; the server checks
  CanGetUp). Troll.local shows "Press Space / Tap jump / Press A to get
  up". Ragdolled bodies also carry the tag Ragdolled: when it goes, every client nudges the body's joints for one frame
  (a client doesn't re-pose a body it doesn't simulate: the noob kept its limp arms ~0.5 s after getting up).
  The settle loop stops as soon as the body is up or limp again (it used to finish its 0.1 s wait and set CanGetUp
  back on after getting up). Standing up looks smooth on every screen (Brice: "a smooth look for both the player and
  those watching"): the server still stands the body up in one step (root part upright, joints on), and
  Troll.local's standUp blends every joint over Falls.StandBlend 0.5 s from the last limp frame (Moves.limp: each
  part's spot, kept while limp) to its pose now; the root joint is blended in the world, from where the lower torso
  lay to where it stands on the root part, turning the same way round every frame (turnLerp: a body face down turns
  ~180 degrees, and CFrame:Lerp's shortest way flipped sides mid-blend: an 80-degree jump in one frame). The camera
  glides from the lying body to where Roblox's camera follows a standing character (Ragdoll CAMERA_HANDBACK 0.5 s)
  before handing back (it jumped ~2 studs). Tested: my torso rose 0.67 -> 3.47 over 0.5 s, turning 540 deg/s at
  most (the expected peak for 180 degrees), twice; the noob watched from my screen: 362 deg/s at most, joints at
  rest after.
- Falls (`Server/Ragdolls` fallLoop + `StarterPlayerScripts/Falls.local.luau`, GameConfig.Falls): limp mid-air once
  you've dropped RagdollHeight (20) studs below your highest point since leaving the ground while falling faster
  than FallingSpeed (40). Your client watches its own fall (exact) and fires FallRagdoll(cframe, velocity); the server
  checks it (within 40 studs of its view, falling) and ragdolls you with `Owner = player` (Brice OK'd the exception
  to "server-owned", 2026-10-13): your own game keeps simulating your limp body, so there's no mid-air pause (the
  server taking it over paused it ~0.24 s; measured after: the fall speed carries on frame to frame). The body gets
  RagdollSelf = true; your client puts your humanoid in Physics while you're Ragdolled (`Ragdoll.startClient`;
  without it the humanoid went Landed / Running mid-air and braked the fall 90 -> 30 studs/s). Since 2026-10-15 it
  stays in Physics every frame while limp (keepPhysics: the server's Heartbeat for bodies it simulates, the player's
  PreSimulation for their own): in any other state a limp humanoid stands up and walks with its joints off (Brice:
  after a swatter hit someone looked "ragdolled ... like theyre falling" while walking, every screen saw it, and the
  swatter then did nothing to them). Physics used to be set once, when the body went limp; the body moves between
  the server and its player while limp and a state from the other side can come with it (suspected cause: not seen in
  Studio; tested: a forced Running on the server-simulated body was back to Physics the next frame, on the
  player-simulated one too; getting up by Space and by AutoGetUp, swatted off a carpet: all normal) and flails your limbs
  (`Shared/Flail` from Falls.local; the server's pull didn't reach a body it doesn't simulate). Anything
  another player causes takes the body back to the server: a knock (`Ragdoll.start` without Owner) or `claim`; a grab
  stands you up first (`Carry.grab` -> `Ragdoll.stop`), so the throw after it is server-owned as before. The server
  also checks on its own as a backstop, also with Owner (it sees you ~16 studs late; its humanoid state is useless for
  a player's character: it read "Climbing" all the way down).
- Flailing (Brice, 2026-10-13: falling limp looked stiff; "arms and legs kind of swing like someone naturally would
  do as they fall and they're scared"): nothing bends a body in free fall, so it kept its standing pose (the old
  spin waves barely moved it: under 1 rad/s against the joints' friction). `Shared/Flail`: while a limp body flies
  faster than Flail.MinSpeed (18; until below RelaxSpeed 10), each R15 joint (shoulders, elbows, hips, knees, neck,
  waist) gets a soft AlignOrientation (child part "FlailAlign", TwoAttachment from the joint's own rig attachment to
  a "FlailTarget<joint>" attachment on the parent, ReactionTorque on, Flail.Torque 2000, Response 50) toward a
  scared pose on a wave (arms flung up and windmilling, legs kicking, head back; Flail.Speed 9). The joints' limits
  still win (the joint upgrade's: shoulders 110, hips 40, elbows 20, knees 5 degrees). Flail.relax switches them
  off: landed, got up (Server/Ragdolls on Ragdoll.Changed off), carried, or simulated elsewhere. Rigs without the joint
  upgrade keep spin waves. Tested in Play (a 200-stud own fall): limbs moved 15-22 degrees per 0.1 s (8-15 at Torque
  400 / Response 25), switched off on landing; a picture frozen mid-air (gravity off on my screen) showed arms up,
  legs apart. Not tested: a server-simulated body (a throw) flailing, a 2-player view.
  Looks to compare (Brice, 2026-10-21: "more ragdoll-y as it falls"): GameConfig.Flail.Style "Pose" (the above, until
  2026-10-21 the default; now "Natural", below), "Loose" (the same pose pulled softly: LooseSpeed 5, LooseTorque 500, LooseResponse 12) or "Wind" (no
  pose: each limb gets air drag against its own motion, Drag 0.0045 x speed squared x mass, hands / feet 1, lower
  limbs 0.8, upper 0.6, head 0.3, plus a sideways Wobble 0.25; the torso takes the total back at the drag's weighted
  centre, so the fall keeps its speed and the drag can't flip the body head first). Studio: workspace attribute
  DevFlail = "Pose" / "Loose" / "Wind" switches live. Tested 2026-10-21 own spawn drop: all land in 2.0 s; Wind keeps
  the head up (0.4-1.0; before the centre fix it went head first, -1.0), hands rise above the shoulders. Not tested: a
  thrown (server-simulated) body with Wind, 2 players.
  "Natural" (Brice, 2026-10-21: "i want it to ragdoll as it falls and look natural"): no pose; while flying the joints'
  friction drops to Flail.Friction 6 (hips / knees / ankles LegFriction 12; 2 / 8 until Brice found it too loose; each socket's own kept in attribute
  FlailFriction, put back on landing), the torso eases (TumbleEase 1.5) toward a slow turn on a drifting axis (Tumble
  1.2 rad/s), and Wind's drag runs with the legs at LegDrag 0.35, never harder than at DragCap 110 studs/s (uncapped,
  a 330-stud drop's 360 studs/s folded the legs up to chest height). Tested 2026-10-21 own spawn drop: hands above the
  shoulders, feet under the body, body leans slowly (up 0.75-0.98), lands in 1.9 s.
  Landing (Brice, 2026-10-21: "slightly less bounce"): the body slowing by Impact 40 studs/s in one frame along its
  way = a hit: the ragdoll's own joint friction back and no tumble for ImpactHold 1 s (a throw or knock speeds it up,
  so it doesn't count). Tested spawn drop: skid after landing 60 -> 13 studs/s, bounce ~1 stud, still 0.5 s after.
- Smoothness (measured frame by frame with the noob in Play, 2026-10-13): flying ragdolls move their limbs smoothly
  (now the flailing pull above; before it, eased spin waves: the old random 22 rad/s kicks every 0.12 s doubled the
  limb twitch). Your camera follows a smoothed point while you're limp
  (`Ragdoll.startClient`; a "RagdollCameraFocus" part under the camera is the CameraSubject): it moves on at the
  body's reported speed (which only changes at each network step) and closes in on the torso at CAMERA_FOLLOW 6 / s,
  never getting ahead of the torso along its motion (was an alpha-beta filter on the torso: Brice, 2026-10-13, "your
  player camera kind of twitches"; then "when ur falling and hit the ground ur camera goes under the map for a
  second": a point still carried on by the fall's speed went 3.4 studs into the floor; tested after: drops from 60
  and 120, the camera stayed above y 3.7, the point at most 0.5 under the torso). While your own game simulates the body (RagdollSelf:
  your own falls, the spawn drop) the point sits on the torso itself (a gap left from before closes over ~0.3 s):
  Brice, 2026-10-21, saw the spawn drop "studdery"; a body moves in whole 240 Hz physics steps, never in between, so
  the trailing point let it bob ~0.18 studs on screen every frame at any fall speed (capping the fall at 100 studs/s
  didn't help: "just falls slower"); locked, 0.000 over 351 limp frames incl. the landing bounce, camera back on the
  Humanoid after getting up. Measured on a thrown body
  (server-simulated, ~15 steps a second in Studio): the torso's step changed up to 2.1 studs from one frame to the
  next, the camera's 0.14. The body itself shows those steps on your screen while it slides (6-9 frames over 10
  degrees a throw). Self-flown throws (GameConfig.Throw.SelfFly, Brice OK'd the rule change 2026-10-21 after a
  300-ping throw looked "super studdery"; Server/Throw + Falls.local): a thrown player's body goes to their own game
  the frame after the launch (Ragdoll.giveTo) with remote ThrowSelf(token, velocity, spin); their game launches it
  once it simulates it (RagdollSelf and torso ReceiveAge 0) and answers ThrowSelf(token); no answer in SelfTimeout
  1.5 s = the server claims and flies it. Until the answer the body knocks nobody; after it, only while it stays within
  launch speed x t + gravity + SelfSlack 12 studs of the launch and no faster, else the server claims it back. The
  held end's ThrowLead is steered by their game (the server stops setting it). Admin powers, slaps and swatter hits
  go through Throw.fly too. NPC targets: the server, as before. Tested 2026-10-21 Studio with 0.2 s lag, noob throws
  me: handed over at 0.01 s and never taken back (2.6 s), on my screen steady 1-2 studs a frame from the first frame
  (before, no lag: still ~0.25 s, then a 4.8-stud jump, then ~16 Hz pulses). Not tested: a self-flown body knocking
  someone over (a moved dummy goes limp first), 2 real players, the thrower's view (it may hang a moment longer).
  SelfFly is OFF since 2026-10-21 (live for one publish, a4ddc3f): Brice saw the bodies he threw "suuuper jitery"
  (their game -> server -> his: twice the network). Instead: smooth copies (BodyCopy.local, GameConfig.Smooth).
  Since 2026-10-21 (Brice: "no jitter, clean ragdolling" for the viewer and the one ragdolled, "sure do it"): the
  server keeps every thrown or knocked body until it gets up (Ragdoll Settings.HandBack = false: each owner switch
  stalled the body on other screens, then jumped it), and every screen, theirs too, shows each limp body it doesn't
  simulate as a local look-alike (the character cloned, scripts / sounds / joints / effects / tags stripped, anchored,
  no collisions, in Workspace.BodyCopies; the real parts hidden, re-hidden after Roblox's camera script, which showed
  your own body for a frame when you were thrown) from the moment it goes limp until it is frozen at rest. The copy
  plays the body's network updates as a timeline Delay 0.1 s behind the newest: each update's time = the last one's +
  how far it moved / the faster of their two speeds (over TimeBySpeed 4 studs/s; slower: when it arrived), nudged
  Drift 0.2 of the way back to real time; the clock runs up to 25% faster / slower (CatchUp 1.5) to stay Delay behind
  and jumps if over MaxBehind 0.5. Between two updates it glides on a curve through both with their speeds (slow:
  straight); past the newest it carries on along the arc (gravity, spin, at most Ahead 0.3 s; meeting a wall or floor
  it slides along it, at most Clearance 1 off). The copy moves with the timeline's speed (its own momentum carried it
  past walls the timeline stopped at, then pulled it back) and eases onto its place (Follow 25/s fast, FollowSlow 8
  /s slow, by speed up to FastSpeed 20; limbs Pose 20/s); frozen at rest, it settles onto the body over Blend 0.25 s
  and the real one shows. Over MaxGap 15 studs off it jumps (a teleport). Head tags, stars and pop-ups (PlayerGui
  BillboardGuis on the body's parts) move onto it, and so do Roblox's name and health bar over another player's head
  (the real Humanoid's DisplayDistanceType / HealthDisplayType go to the copy's, the real one's are off until the
  copy ends; Brice's live clip, 2026-10-21: the name stayed at the thrower's arms, then hopped about the flying copy);
  for your own body an ObjectValue "SmoothTorso" points Ragdoll's camera at it. Throws: Server/Throw fires remote Launch(character, torso CFrame, velocity, spin) to every screen; the
  timeline restarts at once on that exact arc (LaunchAhead 1.5 s; not Delay behind: it sat still in the thrower's arms
  that long) and ignores updates until the body has left the launch spot on that screen by LaunchWait 2 studs (or
  LaunchHold 1 s). Studio: workspace attribute DevSmooth = false / true. Probe: tools/studio/body_copy_probe.luau.
  Tested 2026-10-21 Studio, 0.2 s lag, 3-4 throws each: thrown by the noob, the biggest frame-to-frame change 0.33-0.59
  studs (before: 1.2-2.2 in the first frames), the copy ends 0.00-0.07 off the frozen body, frozen 1.8-2.8 s after
  the throw, gets up; throwing the noob into the open, 0.39-0.44; into the base's wall a few studs away, one snap of
  1.1-1.3 at the hit (its updates say it hit the wall only after the copy flew on: 0.2 s late). Copy lag behind the
  body: median 0.08-0.18 s. Not tested: 2 real players, real 150-300 ping bursts, fire / smoke on the real torso (it
  stays on the hidden body: a little off the copy). Seen once in Studio: a server-kept body lying on flat ground crept
  0.3-2.6 studs/s for 7 s and never froze (its copy follows it; other runs froze in 1.5-3 s).
  Hand-back (Ragdoll Settings.HandBack, off since 2026-10-21; Brice OK'd the rule change): once the body had landed
  and was under HandBackBelow 2 studs/s for two checks in a row (0.2 s), its own player simulated it (RagdollSelf).
  With it the server sent its pose (Ragdoll RemoteEvent Pose) and the player's game put every part there the frame
  it took over; for HandBackGuard 1 s a torso more than HandBackDrift 4 studs from the hand-back spot went back to
  the server (state.kept). Live (Brice's clip, 150 ping) that stopped the second fling but a small pop stayed: why
  it's off. The code stays for a switch back.
- Known: right after release the thrower's screen can hold the body still for ~0.1-0.25 s (the body goes from the
  thrower's physics to the server's; Studio Play solo shows it most, server physics arriving ~15 times a second
  there). Measured in Play, 2026-10-13.
- Falling out of the world while limp kills you (`Ragdoll`: losing the Head, torso or HumanoidRootPart while limp sets
  Health 0; RequiresNeck is off while limp, so Roblox didn't, and the body lay there with no parts, no respawn and no
  working reset). Measured in Play, 2026-10-13: own fall and thrown off the map both died as the parts went
  (FallenPartsDestroyHeight -500) and respawned 3 s later (Players.RespawnTime).
- Group room (Brice's group, GameConfig.Group = bbrriicceeWorks 564265): Workspace.Base.GroupRoom.Door (built in
  Edit, 2026-10-13): GroupWall (the see-through studded glass, x 40-41, y 0-20, z -12..8, like WallSouth: T 0.5, no
  collide / query), GroupWallBlocker (invisible, collides, tag GroupWall), GroupSign (SurfaceGui on the glass, y 12-19).
  `Server/Group.server.luau`: player attribute InGroup (IsInGroup on join; GetGroupsAsync again on GroupJoined),
  Balloons (ItemGranted "Balloons": a Tool "Balloons" in the Backpack, not StarterGear, so it's gone on death; the
  Art.Balloons clone with the strings as Handle, the rest Welded to it, Grip = upside down in the hand with the strings'
  knot (the model's origin; short tails hang below it) 0.1 into the fist (Brice, 2026-10-14: the tails' ends at the
  fingertips left the knot a stud above the hand: "too far"). Equipped: a
  LinearVelocity on the root (Line: up at GameConfig.Balloons.Rise, eased to TopY and held; Vector: sliding out at
  Balloons.Drift toward the nearest spot with 30 studs of open sky when something is within 4 studs over your head)
  and an AlignOrientation keeping you upright; character attribute Balloons. Unequipped / Carried / Carrying /
  Ragdolled: lift off (UnequipTools). No grabbing while floating (Troll.local and Carry). Members' rays ignore the
  GroupWall). `StarterPlayerScripts/Group.local.luau`: on members' own clients GroupWall parts CanCollide off and the wall's
  whole model (the Door) hidden (parts LocalTransparencyModifier 1, SurfaceGuis off; streamed-in parts too); a
  non-member's touch or the server's GroupPrompt opens GroupService:PromptJoinAsync, Joined -> GroupJoined. From
  inside (Brice 2026-10-14: someone thrown in "can get out by joining"): each client copies the door's GroupSign to
  the wall's inner face (GroupSignInside, faces flipped, "to get out"; hidden for members like the door; made when the
  sign streams in), and a non-member inside the room's box bumping any of its parts gets the join prompt. Tested:
  DevGroup "out", inside: the sign read "Join bbrriicceeWorks to get out"; walking into WallNorth opened the prompt (a
  second PromptJoinAsync said "already in progress"). The server's grapple sight check looks past GroupWall parts for
  InGroup players and past PlaytimeWall blockers a player has opened (Items.server `seeThrough`; Brice: through the
  group wall "my grapple stops working": the yank was refused there while his screen showed the hook out). Tested:
  from outside, hooked the noob inside the room -> accepted (Fx Player); a non-member body still stops at the wall
  (the server's blocker stays solid: a member's thrown body would too).
  Troll.local poses a floating body: right arm straight up, body straight, legs dangling. Shop: Kind "Group" items are free for InGroup players
  (label GROUP; others get a toast + the join prompt). Studio: DevGroup = "in" / "out" fakes it.
- Item pedestals (reusable: sell or give any item): `Shared/ShopItems.luau` lists the items (Kind Free / Pass /
  Product, Id from Creator Hub, 0 until created; Art = model in ServerStorage.Art; Price; optional Tilt). Any Model
  tagged ItemPedestal with an Item attribute (a ShopItems key) is set up by `Server/Shop.server.luau`: a floating
  copy of the art (child Display, 1.2 above the pedestal's top, tag FloatSpin, attributes FloatCenter / FloatPivot),
  an E / ButtonX prompt (Buy / Take, range 10) and a name + price BillboardGui; changing the attribute swaps the item.
  Items with no Art (Escape) are sold by other server code through ServerStorage.ShopUse (player, key).
  Getting an item: player attribute Owns<Key> (Free + Pass; passes re-checked on join and after purchase) and
  ServerStorage.ItemGranted (BindableEvent: player, key, item, credited) fires for gameplay hooks (products too). Id 0: Studio
  gives it free as a test, live says "coming soon". This script owns MarketplaceService.ProcessReceipt: a product
  with Escapes / Spins (ShopItems) is written to the save with its PurchaseId first (Saves.creditPurchase: UpdateAsync,
  save field Receipts keeps the last 50) and only then acknowledged; a re-sent receipt isn't paid twice; credited =
  true tells Carry / Daily not to add it again. Not saved yet (store down, save not loaded): NotProcessedYet, Roblox
  re-sends it. The nuke and Unlock Now act at once (nothing saved). Tested with DevReceipt: saved at once, a repeat
  ignored, the 10 s save didn't add it again. Daily Claim: one per player every 2 s and no store call while DailyAt
  says it isn't ready (tested: 20 fast claims = 1). Carrying: the carrier's game moves the welded pair, so a carrier
  moving sideways faster than 150 studs/s (checked every 0.25 s) drops the body where they were (Carry
  watchCarriers; tested: walking kept it, a 200-stud teleport dropped it 3 studs from the old spot). `StarterPlayerScripts/Pedestals.local.luau` turns (60 deg/s) and bobs the displays on each
  client and shows ReplicatedStorage.ShopNotice messages as Roblox notifications (the HUD look is another chat's).
  Held items (ShopItems Equip: MagicCarpet, FlySwatter, GrappleHook, SpeedCoil, JumpCoil). Owned from before (join
  check, a gift, a wheel win): nothing on spawn; the pedestal's prompt says Take for its owner and a press puts the
  Tool in the hotbar, never in the hand (Brice, 2026-10-14: "i dont want them to always be in hot bar when theyre perm
  owned.. walk up to it and put it in ur inventory rather than immediately equipping"; for a few minutes they were
  stocked every spawn, which he didn't want). Bought during the visit: Shop `grant` puts it (and the Starter Pack's
  coils) in the hotbar at once. Both go through ServerStorage.ItemTake (player, key, free, stow = true): Items /
  Carpet `give` parent the Tool to the Backpack without EquipTool; Analytics skips stow (no "Took"). A pass's label
  (Shop.server `label`) has a red PERMANENT line between its name and price (Brice, 2026-10-14; not the nuke, a
  product); owned: PERMANENT hides and the price says OWNED (moved up under the name), for the owner only
  (Pedestals.local: the prompt's part PromptPoint is tagged ShopPrompt with the Item attribute). Free held items (the
  top room's carpet, PoorCarpet, the playtime rooms, the daily wheel's "till you die" prizes) still go straight into
  the hand. Tools live in the Backpack (not StarterGear): gone on death. Gifted passes (Roblox can't hand out a pass): GameConfig.Gifts
  (UserId -> keys) are set Owns<Key> in Shop's join check before PassesChecked, same as owning them; first:
  bela075466 (11436451905) the Grapple Hook (Brice, 2026-10-14); indeednt, display name Jonchu (1816205948), Admin
  (Brice, same day: "give jonchu aka indeednt admin powers"; the panel, powers and rainbow tag all read OwnsAdmin).
  Remove a line to take a gift back.
  Tested in Play 2026-10-14: join -> empty hotbar (his save's wheel-won grapple too); the grapple pedestal's real
  prompt said Take / OWNED, a press -> Grapple Hook in the hotbar, hand empty; a second press: still one; died ->
  empty. Not tested: a real purchase (Studio can't buy his passes).
  Workspace.Shop (Brice's layout, 2026-10-13, rearranged 2026-10-15; built in Edit): a row along the platforms' east
  side, x -24: in front of Platform3 (z -36..-16) MagicCarpetPedestal z -37, GrappleHookPedestal -30,
  FryingPanPedestal -23 (Painful Pan pass, a clone of the swatter's pedestal), FlySwatterPedestal -16 (7 apart); in
  front of Platform2 (z -12..0) NukePedestal "KILL EVERYONE" centered at z -6 (Brice: "center kill everyone with
  this"). Prices: ShopItems; MagicCarpetTopPedestal (ShopItems MagicCarpetTop, Kind Free: one press grants it and puts the same carpet
  in your hand) centered in the top room, pivot (0, 346, 0) (Brice: buy it in the lobby for good, or "claim it for
  free but u have to get to the top"); SpeedCoilPedestal (36, 0, 12) and JumpCoilPedestal (36, 0, 19) (passes 8)
  against the lobby's east wall, just south of the group room's doorway (Brice drew the spot, 2026-10-13); Balloons (Kind Group) in the group room's middle (50, 0, -2); PlaytimePedestal1-4 in the hall's
  rooms, x 50 / 70 / 90 / 110, z -26 (Item = PlaytimeSwatter / PlaytimeJumpCoil / PlaytimeFryingPan / PlaytimeRustyGrapple). A pedestal with no Item attribute stays empty (no warning) until it gets one.
  Tested in Play: the items float + turn, E takes the balloons, buys the nuke; E on the grapple's pedestal bought it
  (Studio test) and relabelled it Equip / OWNED, E again put it in the hand; again with it held: no copy; put away,
  E took it from the hotbar; after dying the hotbar was empty and the items still owned.
- Outfit room (Brice, 2026-10-13: podiums like the reference's, "clicking them adds the buyable items all in one"):
  Workspace.Base.OutfitRoom.Podiums (built in Edit): 26 Podium01-26 Models, each a 4 x 1 x 4 studded brown Base
  (two shades on the tile grid) with a green "BUY 🛍️" SurfaceGui on its front face, tag OutfitPodium, attribute
  Slot (1-10 west wall from the entrance, 11-16 back wall, 17-26 east wall from the back; the entrance row is free).
  2026-10-14 (Brice sent photos of the ones he likes; "the women bodies type is a hit"; "make all characters white
  skin"): the 3 women he didn't show (Cutecore, Y2K Baddie, Witchy) and 5 weak others (Silly Duck, Anime Hero, Cozy,
  Preppy, Pumpkin) became 8 new women on doll bodies (Pink Princess, Y2K Hot Pink, Lavender Doll, Red Bow, Choco Doll,
  Leopard Baddie, Pink Sporty, Strawberry), each with a different top-selling cute face (Face = { Bundle, Head }: the
  face bundle's dynamic head on the look; Buy adds the face bundle); 14 women, each her own shade of white (Skin), and
  Outfits.Skins (the rest) all light. Then the guys (Brice: "masculine, trendy, cool looking fits ... mostly r15"):
  Blocky Emo, R6 Scene, Troll, Rockstar and Blonde Prince became Flannel Grunge, Blue Y2K, Denim Fit, Varsity and Plaid
  Emo (items on R15, bestselling boy shirts / jeans / hair / chains / headphones), and Korblox King became Shark Hoodie
  (the Korblox pack's own armor and wings didn't match: Brice); 14 women and 12 men, alternating
  woman / man around the room from slot 1 (the last two, by the entrance, both women). Analytics logs "Outfit tried on" / "Outfit buy prompt" with the name, to replace
  the least used later.
  Changing looks: Brice's rules are in Vault/memory/outfit-room-preferences.md. Method that worked: in Studio,
  AvatarEditorService:SearchCatalog (CatalogSearchParams: AssetTypes, SearchKeyword, SortType Bestselling, MinPrice 1)
  returns the right item types (the web catalog search mixes types: "bangs combo" hair items are FaceAccessory / Hat
  pieces, not hair; full hair is AssetTypeId 41, check with GetProductInfo); picture sheets from thumbnails.roblox.com
  (one numbered sheet per kind) to pick by eye; render the looks on a temporary platform in Play
  (CreateHumanoidModelFromDescription, idle pose) to show him; a face bundle's dynamic head is its AssetTypeId 79 item.
  `Shared/Outfits.luau`: List[slot] = { Name, Skin?, Bundle?, Price?, Face?, Items = { { catalog asset id, kind } } }: 26 whole
  looks built from that week's Marketplace bestsellers (Brice, 2026-10-14: "the most popular presets", "entire kits",
  girls on girl body styles; emo / vkei / goth / Y2K / cutecore, streetwear, maid, igari, cozy, preppy, troll,
  Halloween; 14 on a body bundle: girl dolls, blocky, R6, Headless, Korblox; no knock-offs; all 116 items for sale).
  A Bundle look = AssetService:GetBundleDetailsAsync -> its UserOutfit -> Players:GetHumanoidDescriptionFromOutfitId
  (cached), each kind the outfit's Items have replacing the bundle's, colored with the mannequin's skin (the bundles
  come gray) or, tried on, the player's own colors; Buy adds the bundle (AvatarBundle) to the bulk prompt; prompts
  show "Name  R$ price" for bundle looks. Tested: all 26 stand dressed, idle pose (arm 14 degrees off the torso).
  `Server/Outfits.server.luau`: a mannequin per podium
  (Players:CreateHumanoidModelFromDescription, anchored, no name / health, facing out); it stands in the R15 idle's
  pose: anchored bodies didn't show animations on clients (the server played it; screens kept the T-pose), so the
  server plays the idle for 4 frames, builds each joint's Transform into Attachment1 / C1 and re-parents the model.
  Buy: ClickDetector on the base and on the mannequin, or the "Buy outfit" prompt (F / ButtonY) ->
  MarketplaceService:PromptBulkPurchase (server only, max 20 items, 1 s cooldown). Try On (E / ButtonX): your own
  description (GetAppliedDescription, taken before your first try-on and kept per player) with every accessory /
  shirt / pants replaced by the outfit's (body, head, face, skin stay); again or RESET = back to yours (player
  attribute TryingOn = slot); not while limp / carried / carrying. It stays on through death (Brice, 2026-10-14: "when
  u die u keep ur clothes ur wearing? but u can still use the reset button"): on CharacterAdded `respawned` applies the
  outfit again once the body is in Workspace (TryingOn stays set, so Analytics logs no new try-on). Tested in Play
  2026-10-14: Goth Angel on, died, came back in it (same head / shirt / torso / hair), grabbed + thrown by the noob:
  limp and got up fine; RESET -> own look; died -> own look. Every look change goes through `applyLook`: an
  Admin-sized body goes to x1 first, gets the look, then its size back (walk speed / jump kept): ApplyDescription on a
  sized body rebuilt it at normal size while GetScale kept the old number, so the next Size press scaled from the
  wrong base (Brice: "x2 ... reset ... x2 again they are x4"; measured scale 2 with x1 parts). Tested: x0.5 + try on
  -> still x0.5 (head 0.56); then x2 -> head 2.25; x2 pressed at a respawn in an outfit -> head 2.25; x1 -> 1.12. Prompts reach 5 studs (podiums are 4 apart: at 8 the neighbour's
  answered). `StarterPlayerScripts/Outfits.local.luau`: the worn outfit's prompt says Take Off. Troll.local: a click /
  tap on a ClickDetector in reach isn't a grab swing. Tested in Play: all 26 load dressed and stand in the idle pose;
  click -> the bulk prompt listed the outfit's items (seen in CoreGui), no swing; E dressed me in the one I faced, E
  again put my own look back.
- Poor Man's Carpet (ShopItems.PoorCarpet, Kind Free, in the troll course's end box; Brice, 2026-10-13): Carpet.server
  KINDS: its own Tool "Poor Man's Carpet" and model ServerStorage.Art.PoorCarpet (a copy of MagicCarpet in worn
  browns, Fabric, the gems torn off, 4 thin Patch parts on its top at the pivot's height), dusty brown smoke;
  character attribute FlyScale = Carpet.PoorScale 0.325 = 26 studs/s (Brice: half, "a little slower", then "like 26";
  set without a test at his word, he was testing), which Carpet.local multiplies into Speed and Rise. Tested at 0.4:
  taken from its pedestal (FREE): in hand, flying, top speed 32.0 (the magic one 80).
- Magic Carpet (ShopItems.MagicCarpet pass 399 in the lobby, MagicCarpetTop free in the top room; player attributes
  OwnsMagicCarpet / OwnsMagicCarpetTop): `Server/Carpet.server.luau` makes
  a Tool "Magic Carpet" (no handle) when an owner takes it from its pedestal (ItemTake), straight into the hand (so
  they sit on it and fly at once); equipped, a clone of Art.MagicCarpet is welded
  (Welds with C0, massless, no collide) under the HumanoidRootPart at GameConfig.Carpet.Seat facing your front, and
  the character gets Flying = true (Troll.local's overlay sits everyone on it: legs straight out, arms at the sides,
  Brice's 2026-10-12 reference; the old bent-knee carpet pose replaced). Unequip / carried / carrying / limp: off.
  `StarterPlayerScripts/Carpet.local.luau` flies your own body (your game simulates it): PlatformStand, a local
  LinearVelocity = (camera look x forward + right x sideways) x Speed 80 (Brice: x3 to 120, then a third slower; + Rise 44 while jump is held;
  MoveDirection from Roblox's controls, so keys, thumbstick and touch stick all work); at rest (no move, no jump) it
  bobs: the height follows restY + Bob x (1 - cos) / 2 over BobTime (0.45 studs, 3.2 s; Brice: "slowly lifts and
  lowers like its hovering", then "a little less aggressive" than 0.8 / 2.5), only above where you stopped so never
  into the floor (tested: 0.45 high, peaks 3.2 s apart, at most 0.004 studs a frame; smooth from a stop); a dive slowing to a stop ~0.4
  above the floor under the carpet (the ray looks |down speed| / 12 further ahead; down speed capped at room x 12;
  tested: a 45-degree dive at 120 bottomed out at root y 1.88), and an AlignOrientation turning you (and the welded carpet) the way the camera looks, tipped up
  / down with it (Brice: "if u look up u and the carpet looks up"; at most Carpet.Pitch 50), Responsiveness
  Carpet.Turn 50 (12 couldn't keep up with sharp turns). No grabbing while flying (Brice, 2026-10-13: "make it
  where you cant grab someone"; its Tool has no CanGrab, so Troll.local grabSwing and the server's Grab refuse), but
  someone you already hold stays held when you get on, and you throw them from the carpet (holding and throwing don't
  look at the tool; the carpet isn't an Items tool, so holding doesn't put it away). Grabbed or limp gets you off.
  Tested: grabbed the noob, took the carpet: flying and still holding; flew, hold + let go threw it ~45 studs, still
  flying; flying 2.6 studs from the noob, two R2 presses: no swing sent, nobody grabbed. Smoke trail
  (Brice: "a lil smoke trail"): a ParticleEmitter CarpetSmoke on an attachment under the carpet's back edge (built-in
  smoke texture, pale grey puffs growing 1 -> 2.8 and fading, drifting up), tag RiddenCarpet; Carpet.local sets every
  carpet's Rate on each screen to its speed (Carpet.Smoke 80 a second at full speed, none under 4 studs/s): tested,
  hovering 0, flying 80, puffs seen behind it. No walking sound on a carpet (Brice, 2026-10-14: "remove walking sound
  when flying a carpet"): Roblox's RbxCharacterSounds (every screen, every character) doesn't stop its running loop for
  PlatformStanding and plays it while the body moves (measured: Playing at 77 studs/s), so Carpet.local mutes the
  root's Running sound of every character with Flying (Volume 0, its own kept in attribute CarpetVolume) and puts it
  back after; tested: silent while flying, 0.65 again after getting off. Tested in
  Play: W flew 40 studs/s toward the camera, Space rose 22, no input hovered; along the floor the root stayed at 1.9
  (it dove to 0.6 before the floor stop); getting off at y 58 went limp at 36; camera 30 up / 35 down tipped the
  carpet 30 / -35; a sharp 90-degree camera turn: within 10 degrees after 0.17 s.
- Grapple while limp (Brice, 2026-10-14): Items.server limpOnly (ragdolled, not held / holding) keeps a grapple in
  hand (the Heartbeat unequip skips it) and lets UseItem through for kinds Wall / Miss; a Wall catch calls
  Ragdoll.stop first (up mid-air, the body yours again). Troll.local grabSwing: limp + holding a grapple = Activate.
  Items.local: limp = no player targets, no facing turn, the pull waits up to 0.8 s past the catch for the server's
  stop. A grapple put away because you were grabbed (reEquip) is equipped again once you're limp and not held.
  Tested in Play: the noob grabbed and threw me holding it: back in hand 0.15 s after the throw; limp, a click on
  the lobby wall 8 studs away caught it, got me up and pulled me 5.6 studs toward it.
- Frying Pan (2026-10-15; Brice: "work just like the fly swatter", the playtime hall's room 3): ShopItems FryingPan
  ("Painful Pan", pass 2037032574, R$ 89, Equip: sold on FryingPanPedestal beside the swatter's and in the HUD Shop
  after it) / PlaytimeFryingPan (Step 3, Gives FryingPan, free until you die; PlaytimePedestal3's Item attribute, set
  in the place). A hit knocks twice the swatter's Push / Up (GameConfig.FryingPan.Force 2: "x2 the strength of
  ragdolling like the force of the swatter"; tested: the noob flew 12.8 studs, the swatter's 4-7). Items ITEMS.FryingPan: Handle FryingPan_Body (Art.FryingPan: docs/BLENDER.md), Use "Swat" (the
  swatter's whole path below and GameConfig.Swatter's numbers: Range, Push, Cooldown 0.8, safe time), plus Tool
  attributes Swing "Slam", HitFrom 0.28 and HitUntil 0.5 (the hit window: Items.local and swatHit read it before
  Swatter.HitWindow) and HitText "BONK!". The pan sits 10 degrees below the hand's line (Hold: -100 about X; its
  bottom faces down when the arm is out). Held: Troll.local's overlay poses the right arm while a Swing "Slam" Tool is
  out (PAN_HOLD shoulder 25 / yaw 20 / roll 15, elbow 120, wrist 45: the handle over the right shoulder, the pan
  behind it beside the head, eased in over 0.2 s; heldSince per body), instead of Roblox's arm-out tool hold (Brice,
  2026-10-15: walking around like that "doesnt look natural"; the hip carry was the other option shown). While it
  rests the handle also tips back in the fist (PAN_GRIP_TILT 85: every screen turns the RightGrip weld's C1 from the
  Tool's Grip), straight again by 0.18 s into the swing and tipping back from 0.46 s, so the wrist bends 45 (the first
  shoulder pose bent it 80, "almost 90", and put the pan in the back of the head). Picked by searching shoulder /
  elbow / wrist / grip angles in Play with the arm's own joints (forward kinematics from the rig attachments): the
  handle on the shoulder top, no point of the pan in the head or torso box, the hand below the chin and right of the
  face, the least wrist; then Brice's "rotate clockwise" a few degrees (seen from behind on the right: the shoulder 10
  back, the grip 10 more; the head clears the pan by 0.2 studs). Every pan and swatter pose moves the forearm
  ELBOW_NUDGE -0.01 studs toward the body: bent, the upper and lower arm's side faces lay on one plane and flickered
  between the shirt and the skin (z-fighting; Brice: "theyre on the same plane"); 0.04 left a step he saw ("make this
  .1 stud not .4": read as 0.01); at 0.01 no flicker close up or from ~12 studs, the step a hairline. Swing (SLAM_KEYS / slamPose, from PAN_HOLD and back): key poses
  for RightShoulder / RightElbow / RightWrist / Waist, each joint eased on its own (the waist leads, the elbow and
  wrist trail): the elbow out widest at 0.15 s (shoulder roll 38), lifted by 0.30 s (shoulder 170 with roll 30, elbow
  50, wrist tipping the pan in toward the head -30; leaning back, turned right), the slam ("in", 0.10 s) bringing the
  elbow back in across the body (yaw 12, roll -8) through the head of someone in front (the hit) down to the top of
  their torso, the pan flat, by 0.40 s (shoulder 85: "it hitting the top of the head looks odd when u arent hitting
  anything"; 97 stopped at the face, 125 just touches the head), a bounce to 0.46, back on the shoulder by SLAM_TIME
  0.66; the waist weighted in
  and out at the ends (the hold leaves it to the walk). Brice's notes it answers: "too linear ... the arm goes up and
  down only ... ur elbow is slightly bent, the item is facing towards the inside of ur body a little, and when u swing
  up ur arm elbow kinda swings outwards from ur body in", "swing up a lil slower than when it swings down", "a little
  lower", the slow drift back "looks odd". Poses tuned on screenshots with a posing probe (a PreSimulation handler
  writing joint Transforms; PostSimulation writes get overwritten by the animator; to win over Troll.local's own pose,
  clear the Tool's Swing attribute on that screen first). Items.local
  counts hits only from HitFrom (not on the way up). The clank: your own game plays it the moment it reports the hit
  (Sounds.hit by the Tool's HitText; marks the victim HitHeardAt on its own screen so Sfx.local skips the server's Fx
  for it): Brice heard it "like half a second late"; measured in Studio the server's sound came 0.02 s after the
  server got the hit, so live the delay is the round trip; now it starts at 0.388 s with the pan reaching the head top
  at 0.396 s. A hit: Throw.fly straight away (no push to the left), Fx "Hit"
  "BONK!", then TakeDamage(GameConfig.FryingPan.Damage 5) after the knock (Throw.fly blamed you: a knock-out is your
  Troll). Tested in Play on the noob 3.6 in front: 5 hits, each 5 damage, each knocked limp 4.4-8 studs; clanks
  heard 4 times (Pan1 once, Pan2 three times); the pan held into the noob for 3 s without a click: no damage; a swing
  at the noob 7 away: nothing; the HitBox went up over the head to 2.1 behind by 0.15 s, down through head height at
  0.19-0.20 s (the first, stiffer swing); room 3 with DevPlaytime 1300: Take put it in hand (Free). The keyed swing:
  screenshots of the shoulder hold (front, behind, his camera's side) and the low finish on the noob; a hit: 5
  damage, 5 studs, one clank (the server's echo skipped); the swatter after the clank change:
  one Swat, a knock. Not tested: a real 2-player hit (whether the other player hears it once).
- Fly Swatter + Grapple Hook (ShopItems FlySwatter / GrappleHook, passes 199): `Server/Items.server.luau` makes their
  Tools from Art.FlySwatter / Art.GrappleHook on ItemTake (Handle = Swatter_Body / Grapple_Body, the other parts welded,
  Grip = the model's origin in the hand, front -Z where the arm points, turned by ITEMS Hold: the swatter points along
  the arm, 20 degrees up: held still its net is level with your face (Brice, 2026-10-14: "aimed down more" from 45 up,
  over people's heads, to 10 down, then "point upwards a lil more even with the face"). Holding it, Troll.local softens
  the run's Root / Waist bob to Swatter.HoldBob 0.4 (the net moved 1.54 studs up and down running, now 0.59). Flat
  side facing sideways, and gets an invisible HitBox welded over its net (ITEMS HitBox, model space 0, 2.3, 0, size
  1.3 x 1.5 x 1.2, thick along the sweep); the grapple's Handle gets a Muzzle attachment
  where its hook sits), attributes Item and Use ("Swat" / "Grapple"), ManualActivationOnly: Troll.local's click / tap
  / R2 calls Activate instead of a grab swing when a Use tool is held (any other tool = hands full; Carry refuses grabs
  from a character holding a Tool). `StarterPlayerScripts/Items.local.luau` answers Activated and fires UseItem(name,
  at, ...); the server checks the Tool is held and owned, the holder isn't limp / held / holding, and the cooldown.
  Swat (GameConfig.Swatter; Brice: "more of a slap, from right to left so it has a bit more range"): SwingAt /
  SwingKind "Swat". Held (2026-10-15, Troll.local SWAT_HOLD, the same held-item code as the pan: HELD by swing kind):
  low at the right side, the hand by the hip, the swatter pointing forward ("rather than rest on the shoulder ... the
  arm bent down, with the swatter facing forward", then "hold it lower down at my side"), instead of Roblox's arm-out
  hold. The slap (SWAT_KEYS): raised out to the right by 0.15 s, swept across to the left by 0.30 s (shoulder 85,
  yaw -70 to 65, the waist twisting; 92 aimed "like half a stud too high"), lowered to the side again by 0.55 s. Hits
  count from HitFrom 0.1 to HitUntil 0.34 (held low and forward, someone close was already in the box: it hit at
  0.005 s, before any slap; now 0.22 s). The whole swatter hits, handle
  and net (Brice, 2026-10-14: first "only the tip part", then "make the entire thing slap"; HitBox along all 3 studs):
  for Swatter.HitWindow 0.3 s after the click, Items.local checks
  the HitBox where the swing puts it (PostSimulation, after Troll.local's PreSimulation pose) with
  GetPartBoundsInBox and reports the first catchable player: UseItem(name, at, "Hit", nil, victim). The server
  (swatHit) takes it only for that player's last swing, unhit, within HitWindow + 0.4 s + their lag (lagOf: ping +
  0.1, at most MAX_LAG 0.25: Brice, "laggy players shouldnt be rewarded"; 0.5 at first), the victim hittable, within Range 9 (root to root, the closest point along the victim's last
  `lag` seconds of movement: someone running or flying is further on by the time the report arrives; measured with
  0.2 s of Studio lag: a noob running at 32 studs/s was 4 studs in front on screen, 7.9 on the server) and not behind
  (facing >= -0.3). Swings are spaced by the clicks' own `at` (Cooldown x 0.85), not by when requests arrive (a lag
  spike made the server drop a normal second swing that the swinger's screen still played and clanked: suspected
  cause of Brice's "it will make the sound but they wont knock out", 2026-10-15); then Throw.fly((away - your right) x Push + up x Up, Fx "Hit"
  "SWAT!"): knocked away and to your left. Measured: idle, the net sits 4.4 in front, 1.2 right, 0.3 up; the swing
  takes it out to 5.3 right by 0.13 s, across to 3.0 left by 0.27 s, back by 0.45 s. Tested on the noob: in front
  at 4 and front-left at 4.1: hit (0.24 s); 1.6 in front (only the handle passes): two swings, no hit. A Tool given
  free (a playtime room's: Tool attribute Free) works like a bought one: UseItem took only owners before (Brice and a
  friend's swats never landed: the suspected cause, a free swatter). A hit sets the Tool's LastHit (their name) and
  LastHitSafeUntil (server time) = when the one hit could get up at the earliest (Throw.MinTime + Ragdoll SettleHold +
  GetUpDelay = 2 s) + Swatter.AfterGetUp 1 s: until then your swatter goes through them (the client's sweep skips them,
  the server refuses them) but you keep swinging every Cooldown 0.8 and can slap anyone else (Brice, 2026-10-14: "u
  can still hit, it just doesnt affect the person u last hit ... so they have about a second to get up and respond";
  before, every slap was locked out). Not the grapple's yank: Brice took that back (2026-10-13), it keeps its 1 s
  between shots. Tested: hit the noob, put it back in front: a swing 1.1 s later did nothing to it, one at 2.8 s
  (landing 3.05 s after the first hit) hit it again; swings went out each time. Overlay weights: Troll.local mixes a weighted joint from the animation's pose this frame.
  A joint it stops posing goes back to rest only on a body with no animation playing (a noob): animations rewrite
  every joint each frame (resetting a player's showed one frame of the rest pose: the arm snapped back after the
  swing). It can't compare the joint with what it wrote: a Transform reads back rounded (0.001 rad came back
  0.000977), and an exact compare left a thrown noob standing in its carried pose (Brice's screenshot); the
  Ragdoll's get-up redraw nudge compares by angle now for the same reason. Tested: after a grab + throw the noob's
  joints on the client were back to rest (0.00 degrees; before: 130 / 174). Grapple (GameConfig.Grapple): the client aims (mouse / last unprocessed tap / screen middle on gamepad),
  takes a player within 3.5 studs of the aim line, in Range and in sight, else the first solid thing (RespectCanCollide,
  players excluded) on the line from the root toward the aim, else a miss at Range. "Player": the server re-checks
  (in range, nothing solid between, no bubble, not carried) and at hook arrival Throw.fly's the victim in an arc that
  lands YankLand in front of the hooker (SpareBy: their flight never knocks the hooker over), "YOINK!". Hooked from
  more than YankBelow below you (Brice, 2026-10-14: they hit the ledge under you): Items yankArc sends them up to
  YankOver above your middle, YankPast behind you, where a re-fling stops them going forward (YankDrop) and they drop
  behind you; rising all the way to you, the arc stays above the hook's line of sight, so it clears your ledge.
  Tested: a 10-stud ledge, the noob 17 out and 10 below: 5.3 over my middle above me, landed 4.5 behind me on top
  (aimed at me, it bounced off me and slid back off the edge). "Wall": the
  owner's client pulls its own body (LinearVelocity toward the spot + 2 studs off the wall, or standing on a floor
  top; Pull, at most MaxPull, eased in; then Hop up), character attribute GrapplePull (local, Falls.local) and
  Grappling (server, set for the pull's length: Server/Ragdolls' fall backstop and FallRagdoll ignore it). Every
  client draws the hook flying out on a Beam rope and back (a clone of Grapple_Hook; the gun's own hides meanwhile)
  from Fx "Grapple" (character, kind, point, victim, at, hold); GrappleAt / GrappleTo / GrappleFor point the arm at it
  (Troll.local). Limp / held / holding: UnequipTools. Throw.fly opts gained SpareBy. Holding the grapple, a click
  with someone grabbable close in front (Troll.local grabTarget) grabs them instead of firing (Tool CanGrab; Brice,
  2026-10-13; the swatter has no CanGrab: always slaps): tested, the noob 4 in front got grabbed, the grapple went
  back to the hotbar. Tested in Play: the grapple
  held level pointing forward; hooking a wall 17 studs away pulled me up 15 studs at 110 studs/s (hook out in 0.06 s,
  back after), hop, dropped 16.5 without going limp; hooking the noob 40 studs away: limp at once, flew in an arc and
  landed ~1 stud short of the aim point, then slid 8.5 past me (aim was 4 in front then; now YankLand 6); the slap:
  the swatter's tip went out right (4.7 studs), across to the left (2.2), back to the hold by 0.44 s with no jump
  between frames after it (largest 0.01 studs); the noob 6 in front went limp, 6.3 studs away and to my left (push
  12 / 18; the old smash moved it 19 at 30 / 22, 7.6 at 15 / 20); R2 (gamepad) swats like a click; grabbed while
  holding the grapple: back to the hotbar. Holding the grapple you never go limp from a fall (Tool SafeFall: Falls.local
  and Server/Ragdolls treat it like standing; Brice: "if u fall with it in hand u can still use it to click and save
  yourself"); hits still ragdoll you. Tested: a 165-stud fall with it in hand, no ragdoll; fired mid-fall at y 220
  falling 177 studs/s, the hook caught a wall and pulled me up to y 226. Not tested: touch taps, a 2-player view of
  the rope, grappling onto a floor top.
- Speed Coil / Jump Coil (ShopItems SpeedCoil / JumpCoil, passes 8 R$, Tilt 90 stands the spring up on the
  pedestal; Brice 2026-10-13: "find a roblox coil ... red one for speed blue one for larger jump both 8 robux"):
  Items.server ITEMS (Handle Coil_Handle, CanGrab: clicks still grab, Boost, Wear: stays on while you hold someone,
  Brice 2026-10-14; tested: grab and throw with the Jump Coil on, grab with the Speed Coil on, both stayed equipped
  with their boost); out, WalkSpeed =
  GameConfig.SpeedCoil.WalkSpeed 32 / JumpHeight = GameConfig.JumpCoil.JumpHeight 18, put away back to StarterPlayer's
  (16 / 7.2). The Jump Coil also has SafeFall (Brice, 2026-10-14: "when jumpcoil is equipped ragdolling from falling
  shouldn't happen"): out, a big fall doesn't make you limp (throws and hits still do); tested: a 75-stud drop with it
  out, no ragdoll; put away, ragdoll. Worn, not held (Brice, 2026-10-13: "cover the entire arm like the arm is wearing it not hold it"): the
  Tool has no Handle (RequiresHandle false, so Animate plays no arm-out hold pose); on the first equip Items.wear clones
  Coil_Handle into two Sleeves welded around the right arm (R15: the upper arm, and the lower arm + hand bending at the
  elbow; R6: the whole arm), 1.55x the arm's width, the mesh scaled to each length; they stay in the Tool. Tested:
  sleeves on RightUpperArm / RightLowerArm, arm hanging, WalkSpeed 32. Free ones: ShopItems SpeedCoilFree /
  JumpCoilFree (Kind Free, Gives = the coil: Shop equips the Gives item with free = true, never owned) on
  Workspace.Shop.SpeedCoilFreePedestal (200, 23, -224) / JumpCoilFreePedestal (212, 23, -224) in the coil course's
  end box, facing south. ServerStorage.Art.SpeedCoil / JumpCoil: a Part Coil_Handle (1.3 x 1.3 x 2.4, centered 0.7 in front of
  the grip) with a SpecialMesh of Roblox's classic coil (mesh 16606212, texture 99170547 red / 16606141 the gravity
  coil's blue; ids read from two Creator Store coils, whose scripts weren't kept). Limp / held / holding: back to
  the hotbar (every Items tool). Tested: jump coil in hand: JumpHeight 18; speed coil: WalkSpeed 32; put away: 7.2 /
  16; both stand upright on their pedestals (R$ 8).
- KILL EVERYONE (ShopItems.Nuke, product, 99): reworked 2026-10-16 (Brice: "more rewarding", "<username> has nuked
  the server", "super cinematic"; his picks: kill everyone, +1 Troll each; username banner + chat; 3-2-1; cameras
  watch it; a huge smoke shockwave). `Server/Nuke.server.luau` on ItemGranted "Nuke" sends Fx "Nuke" (buyer, USERNAME,
  landAt = server time + GameConfig.Nuke.Warn 3 + Fall 2.6) and copies ServerStorage.Art.Nuke to
  ReplicatedStorage.NukeFx for the clients; at landAt: Fx "Boom" (Troll.local's flash + camera shake) and every
  TrollCharacter but the buyer and anyone in a bubble (held ones let go first: Carry.free / the buyer's own Carry.letGo)
  goes limp, flung away from the lobby's middle (Out 45) and up (Up 100), and dies KillAfter 1.2 s later in the air:
  Trolls.blame makes each one a Troll for the buyer; then Fx "NukeReward" (nil, count) to the buyer.
  `StarterPlayerScripts/Nuke.local.luau` (every text <= 42% of the screen wide, clear of PC chat / player list):
  banner "💣 USERNAME NUKED THE SERVER!" + the same line in chat (RBXSystem DisplaySystemMessage), "☢️ NUKE INCOMING ☢️"
  and a 3-2-1 with the screen edges flashing red each beat; the nuke x5 waits at y 420 through the warning, then falls
  nose first on server time trailing fire + smoke (ParticleEmitters), while every camera watches it (Watch: Roblox's
  camera paused, the camera 14 back from your head away from the blast and 6 up, looking past you at the nuke; walls
  pull it in; turning in place under it showed your own character from below, Brice). It stays on the blast until
  everyone hit has died (Brice: "keep it on the POV of the bomb until everyone dies"): from the landing it holds still,
  looks from 15 up the fireball to 100 up the mushroom cloud over 1.6 s, shakes 2.2 studs dying away over 1.4 s, and
  lets go KillAfter + 0.7 s after the landing, your old view put back (tested: held to +1.90 s, deaths at +1.2). The blast: Explosion (look only), a light pillar shooting up, fireball 110-130 studs, three shockwave
  rings (260 / 200 / 320), a smoke shockwave (2 rings of 36 balls rolling out 170-230 studs, glowing then grey,
  fading), 18 tumbling debris chunks, the mushroom cloud, NukeTint + NukeBlur. The buyer: "💥 YOU NUKED n PLAYERS! 💥"
  + "+n TROLLS" popping in gold / green 0.8 s after the boom, the Bought ding. Sounds (Sfx.local): the siren looped
  through warning + fall, NukeFall when it drops, Boom + a softer second Boom 0.7 s later. Tested 2026-10-16 in Play:
  3-2-1 a second apart, the trail at 3.0 s, the camera on the nuke at 3.1 s, the boom at 5.6, the noob dead at 6.81 s
  (3 + 2.6 + 1.2), Trolls 1 -> 2, the reward "YOU NUKED 1 PLAYER! +1 TROLLS", the buyer untouched; standing under it:
  the camera 15 from the head, 6 above, the head out of the shot, back to the normal view (12.5 behind, 3 above)
  after. Not tested: several players.
- `src/ServerScriptService/Server/Obby.server.luau`: tag Kill (glowing white strips) takes GameConfig.Obby.StripDamage
  (35%) of a player's full health per touch, once per StripEvery (1 s) per body (character attribute StripHitAt;
  TakeDamage, so a spawn bubble blocks it; Brice, 2026-10-13: 33%, not 100; 35 so three quick touches kill: tested
  65 -> 31 -> 0, at 34 the third left 1); tag
  Vanish (white stairs) fades out fully 0.35 s after a player touches it, can't be stood on for 3 s, comes back.
- Workspace.TrollCourse (Brice, 2026-10-13, the trend from his reference's outside course, our own layout; then "turn
  and go straight", the boulder down a ramp, small green studded pads, studded balls, "roughly triple the length";
  built by tools/studio/build_troll_course.luau in Edit, rebuilds from scratch; 390 parts): from the west cutout's
  landing 3 hop tiles west to a Corner landing (x -92..-80, z -32..-20), then north (f = studs north of z
  -32, w = east of x -92, the course w 0..12), turning east at PlankBridge (below), sky blue whole 4 x 4 checker tiles (all 2 thick; the
  platforms were 4 until Brice had their bottoms shaved, 2026-10-13): Blocks (3), BoulderRamp (a 12 x 12 foot, a ramp 12 wide climbing 20 over 48: 13 tiles along the slope on a
  WedgePart body, a 12 x 12 top with the Boulder pad; BoulderDrop = the spot 12 below the top, its up = the ramp's,
  Roll south), Pads (5), Bubbles (4 studded balls, tag TrollPop group Bubbles; a 12 x 12 with the Pop pad), StripLane
  (4 steps, a Kill strip each), Zigzag, TrussClimb (a 4-deep, 12-high truss block), Swings (Brice: "swinging parts ... bars suspending
  them": a peg, then 3 boards of six 4 x 4 tiles (8 deep, the path's 12 wide; Brice, 2026-10-17, the funnel lost half here
  with 4-deep boards) on two 16-stud ropes, 2.25 apart at rest, under a frame of 4 posts on the
  platforms either side, 2 edge beams and a bar over each; each board's Model tagged Swing, attributes Pivot / Axis /
  Phase, StreamingMode Atomic: `StarterPlayerScripts/Swings.local.luau` swings them on each client by server time in
  PreSimulation, boards level, velocity set so riders are carried; GameConfig.Swings Period 4, Angle 7 (~2 studs each way); the server's
  copy hangs still), PlankBridge (6 white
  planks 4 deep with 3-stud gaps, Brice: "spread these out"; tag TrollPop group Planks; the Pop pad after), Tiny (6), Balls (5 studded), BigBlocks (4, up 2 each),
  WhiteStairs (4, tag Vanish), EndBox (the top room's size, floor top y 71, x 156..184, z -412..-384, walls outside
  the floor, open west, ceiling sheet). The turn (Brice, 2026-10-13: "L shaped like shown"): PlankBridge's first
  platform (center -86, -398) is the corner; PlankBridge through EndBox are built north, then turned a quarter about
  it to run east. 372 studs north, then 264 east. No floor under it yet (Brice: later).
  Workspace.Shop.PoorCarpetPedestal in the box's middle (170, 71, -398), facing west.
  `Server/TrollButtons.server.luau`: Models tagged TrollButton (a thin dark studded Frame, a 2.8 x 2.8 studded Cap you
  step on; attributes Effect, Target): green, a step by a living player (not limp or held) presses it: the cap turns
  red and sinks 0.15 for TrollButtons.Cooldown 10 s, its sign (BillboardGui Sign) says "<name> trolled! n", then
  green / STEP ON ME. Boulder: an 11-across studded ball from 60 above Target (a pulsing red circle on the ramp
  marks the spot), each body it touches: Trolls.blame on the presser, TakeDamage(MaxHealth x BoulderDamage 0.5),
  then Throw.fly away (Fx Hit "CRUSHED!"); on landing it's pushed along Roll at 22 and rolls down; gone after 9 s.
  Pop: every TrollPop part of group Target vanishes (no collide, invisible, a sparkle burst) for PopTime 3 s; whoever
  stands on one is blamed on the presser. Tested in Play: the boulder landed on the ramp, rolled down it and hit the
  noob climbing it 1.5 s after the press (100 -> 50), then rolled off the start; the pad turned red, green again
  after 10 s; the plank pop: gone at once, back after 3 s; the earlier course's bubble pop dropped the noob (my
  Trolls went up). Not tested: a full run by a player (no obby bot tests), two players.
- Workspace.Arena (Brice, 2026-10-13, drawn: "a gladiator arena ... a circle ... small enough where 2-3-4 people can
  fight on it and throw someone off"; tools/studio/build_arena.luau, rebuilds from scratch): a green Walkway (the
  exit path's shades, 1 thick, x 20..36) from the coil course's start (z -96) north to a round floor centered (28, 0,
  -196), 72 across (36 first, then Brice: "x2 as large"; a full throw flies ~49): a red Ring cylinder, a thin green
  disc 64 across (the walkway's darker green; sand first, Brice: "kinda ugly"), studded on top by a Texture (round parts
  show no stud surfaces: image 7447638591 from Creator Store decal 7447638611, 1 stud a tile, tinted the part's color) and a red center Mark sitting in its top (none shares the ring's bottom face: it flickered); no rail; a stone arch with ARENA where the walkway meets it (the walkway's last row 0.01 lower, under the
  ring). Fighting = the normal grab / throw. Not tested with players.
- Workspace.Base.FloorSigns (Brice, 2026-10-14, circled on a screenshot: "a gui/ui thingy that shows the poor mans
  magic carpet on the ground with a red arrow pointing outside to the left. same with the coils to the right";
  tools/studio/build_floor_signs.luau, rebuilds from scratch): two see-through parts lying on the floor, each with a
  top SurfaceGui: the free item's own 3D model (ServerStorage.Art copy in a ViewportFrame, rolled 90 so it stands upright
  for someone looking the arrow's way) and a red arrow with a dark outline (Creator Store decal 16704091830, image
  16704091749, see-through; 8 dark copies make the outline) pointing at the way there. Both 10 x 7 on the lobby floor
  just north of the spawn (Brice, same day, boxes drawn on a screenshot: "make them smaller and be in this placement";
  first 9 x 11 on the west steps' landing and 9 x 14 at (14, 0, -18); then moved again by his circles):
  CarpetSign at (-34, 8, -30) on the west steps' top landing, pointing west out the wall's opening onto the troll
  course (its end has the Poor Man's Carpet), CoilsSign at (28, 0, -31) just in front of the north-east doorway,
  pointing through it onto the coil course (free coils at its end). The picture's camera backs off just far enough that
  every corner of the items' box stays inside its frame (FILL 0.9; a fixed distance cut the coils off at both sides).
  MagicCarpetSign (14 x 9, (0, 0, -14), just north of the spawn: Brice, 2026-10-15, "move this here so more see it";
  it was at (0, 0, 17), south of it; Brice, 2026-10-14: "make the magic carpet say UP with bold
  lines just as thick as the ones on the arrows"): the Magic Carpet and "UP" (it's free at the top of the tower) in red
  Fredoka One Bold with 8 dark copies as far out as the arrows' outline; reads from the south looking north (Toward
  east, Roll 0). Its SurfaceGui is 20 px a stud (spec.PX): scaled text stops at 100 px, 2.5 studs at 40 (a UIScale
  doesn't get past it). FloorSigns is ModelStreamingMode Persistent: with streaming, one coil hadn't arrived when the
  client copied the sign and only the other showed. A ViewportFrame draws nothing in a SurfaceGui left on its part (measured: the arrow showed, the item didn't)
  and cameras don't replicate: `StarterPlayerScripts/FloorSigns.local.luau` copies each sign's SurfaceGui into your
  PlayerGui adorned to the part (the item draws there), turns the part's own off, and makes each picture's camera from
  its attributes CameraCFrame / CameraFOV. Built in the place: lives in Studio until Brice saves.
- Workspace.Lava (Brice, 2026-10-14: "do lava", over toxic slime / clouds / soft ground; tools/studio/build_lava.luau,
  rebuilds from scratch): 9 parts LavaSea (2048 x 4 x 2048, the largest allowed; a 3 x 3 grid centred (44, -156),
  ~3000 studs out), top at y = -51: 50 studs under the base, the course starts and the arena (flush under them first,
  then Brice: "drop the lava like 50 studs down"), so a fall into it ragdolls you on the way down before it burns;
  Fabric (40, 20, 15; rough: SmoothPlastic showed a white sun glare, Brice: "remove the shine off lava") under a Top Texture, image 81966121622783 (70 studs a picture), tag Lava. The picture
  (tools/lava_texture.py): Brice's pick, Creator Store decal 17893658813 (dark rock, glowing cracks), whose edges didn't
  match (straight lines) and looked uniform ("twist and turn them randomly"): 3 x 3 pieces of it turned 0-315 in 45s or
  flipped, blended along wavy edges, wrapping seamlessly; uploaded with his OK. Plain Neon glared the whole screen white
  (Bloom): never Neon. `StarterPlayerScripts/Lava.local.luau` drifts the textures (GameConfig.Lava.Drift 0.6 studs/s, a
  third of that sideways). Touch (Server/Obby.server.luau, tag Lava) -> Ragdolls.burn: limp, flung up (Lava.Launch 75)
  with Fire + Smoke on the torso and the "HOT HOT HOT!" pop-up, then Health = 0 after Lava.Time 1.3 s while still limp
  (a spawn bubble doesn't save you; a death a throw caused counts as a Troll), back in the lobby after RespawnTime 3 s.
  A carried body doesn't burn (its carrier burns first and drops it). Anything that used to fall to -500 lands in it.
  Tested in Play: dropped at the base's edge -> limp at 0.6 s, on fire at 0.8 s, dead at 2.1 s lying on the lava's
  surface (only the invisible root falls on through), respawned in the lobby; the texture drifts. Not tested: a thrown
  player's death counting as a Troll (needs 2 players), carpet / grapple over it.
- Workspace.CoilCourse (Brice, 2026-10-13, drawn: "another line of obbys" the other way, not ending too close, "2
  troll buttons ... be creative, something different", the free coils at the end; built by
  tools/studio/build_coil_course.luau in Edit, rebuilds from scratch; 256 parts; light purple, agent's pick): off the
  end of Base.ExitPath (z -84) east along z -96..-84 (e = east of x 36, s = south of z -96): Start (16 x 12, x 20..36,
  top 0), 3 hop tiles (the last off to the side so a body the reversed belt throws off misses it), Treadmill (Model
  Conveyor, tag Belt: 10 x 3 dark tiles named Belt, x 64..104, top 4, and Arrows, a ChevronPath part facing east;
  BeltEnd with the Belt pad), Tiny (6), Balls (4), Corner (center 206, -90, top 8), then north (built east, turned a
  quarter about the corner like the troll course): Sweep (Model Sweeper, tag Sweeper: a 28 x 28 floor at top 10
  centered (206, -114), a Hub post 2 x 6 x 2, a red Bar 28 x 1.6 x 1.6 1.2 above the floor, non-colliding; SweepEnd
  with the Sweeper pad), Pads (3), WhiteStairs (4, Vanish), EndBox (28 x 28, floor top 23, x 192..220, z -208..-236,
  open south) with the two free coils. Server/TrollButtons: Belt (Speed attribute on the model and Arrows, tiles'
  velocity set on the server too; trolled: -BeltTroll 50 for 3 s, everyone over it blamed) and Sweeper (server-side
  hit check every Heartbeat over the angle swept since the last frame, both halves, body within 1.3 studs, root less
  than 5 above the floor = not jumped over; Throw.fly along the bar's way + a bit outward, "SWEPT!", blamed on the
  presser only while trolled; one hit a second per body). Chevrons.local reads Speed every frame (below 0: arrows run
  and point backward). Tested in Play: the belt carried me 12 studs in 2 s; its pad flipped it to -50 and swept me off
  its start in 0.6 s, back to 6 after 3 s, sign "trolled!"; the bar knocked me limp 2.9 s after I stood in its way,
  1.1 studs from the bar my screen drew; the sweeper pad: rate 5 for 6 s, then 1.05. Not tested: two players (who
  gets blamed), a full run.
- Workspace.Obby (built by tools/studio/build_tower_obby.luau, run in Edit; it rebuilds from scratch): Level01..10,
  one lap per level counter-clockwise from the NW corner (level 1, the lobby band: from a start block in the SW
  corner over the doorways: S, E, N), 12 x 12 corner landings (tiles 2 thick), 56-stud wall runs of pieces up to 12
  out from the wall, each run climbing 8 (level 1: 2 -> 10 -> 24 -> 32); TopLanding at y = 320 (the walls' top).
  Obby.Top: a spiral of 4 x 4 steps (2 thick, facing the axis) from the top landing: one step off its south edge,
  then 9 steps 1.25 turns around (-26, -10), radius 8, +2.5 each (324 -> 344), ending 2 west of the TopRoom's open
  side, plus one step beside it in front of the doorway's middle (-18, top 344, 0); TopRoom: 28 x 28 floor (x / z
  -14..14, top y = 346) and roof (top 367) of whole tiles, walls N / S / E outside the floor from 345 to 367 (N / S
  end flush with the open edge at x = -14: no lip), open to the west, plain ceiling sheet, two ConfettiThrowers (1 x 1 x 2 aqua nozzles in the doorway's top corners; 7 ParticleEmitters on the Tip attachment,
  one color apiece, 1 a second each, falling to about the floor's level then fading; white square image
  rbxassetid://241685484 from Creator Store decal 241685485); color = level 2's aqua (the one after green).
  Piece colors: the level's wall color (saturation x1.5, value x0.93), checker shades lerped 10% white / 6% black.
  Kinds: Blocks, Pads, Tiny, Pegs, Balls, WhiteStairs (Vanish), KillLane (Kill strips), Truss (plank, truss climb,
  plank), Ledges (8 x 8 slabs against the wall; Brice: no bars or ropes), Zigzag; gaps grow with the level. Each level's
  runs and kinds: the PLAN table in the builder. Tested: built (1068 parts, every level ends at the next band),
  stair vanish and kill strip in Play; not walked through end to end.
- The place (built in Studio, not from code: Brice saves it with Ctrl+S): Workspace.Base (Model), Brice's new base:
  floor 80 x 80 (x / z -40..40), walls 1 thick alongside it (x / z +-40..41: 82 x 82 outside) from y = -1 (beside
  the floor) to 32, no roof, studs on every face, anchored; colors: see Level02 below. Base.Floor: 400 whole checker
  tiles (4 x 1 x 4, top y = 0), the two shades = the wall green lerped 8% to white / 7% to black (then every pastel in Base, the Level walls, the
  Obby, the arena walkway and the coil course's green start tiles (not its purple hop tiles) went one pieceColor step darker, Brice 2026-10-13: "darken the
  pastels a little", walls / floors now the pieces' old colors), on the 4-stud grid
  from x / z = -40 (whole tiles only: CLAUDE.md building rule). The north wall (z -41..-40, solid since 2026-10-15)
  has two doorways, 20 high, measured from the inner corners: from the east, 4 studs of wall, the exit (x
  20..36, 16 wide), 4 studs of wall, the outfit opening (x -16..16, 32 wide, centered), then 24 studs of wall (5
  parts named WallNorth). Base.OutfitRoom: floor 32 x 44 (x -16..16, z -84..-40, the base grid, so it runs on
  through the doorway), side walls x +-16..17 and a back wall at z -85..-84 alongside it from y = -1, roof 32 x 44
  (top y = 21, its own grid from the tower's outer face z = -41 to -85, resting on the back wall); inside height 20
  = the opening; 44 deep, not Brice's 46 (46 would need a cut tile row). OutfitRoom.ResetPillar (tag OutfitReset): a 4 x 12 x 4 studded
  pillar in the room's middle (0, -62) with a red studded RESET button on each face; click / tap it or E / ButtonX
  (Server/Outfits reset: back to your own look). Base.PlaytimeRoom: through a doorway in
  the east wall (4 studs from the north corner, z -36..-16, 20 wide, 20 high; WallEast is 3 parts), floor 80 deep x
  20 wide (x 40..120, base grid), side walls z -37..-36 and -16..-15 and a back wall at x 120..121 alongside it from
  y = -1, roof 80 x 20 (top y = 21, own grid from the tower's outer face x = 41, resting on the back wall).
  Brice (2026-10-13): 4 rooms of 20 (x 40-60 / 60-80 / 80-100 / 100-120), a pedestal in each middle, see-through walls
  at the entrance and between the rooms: PlaytimeRoom.Walls.Wall1-4 at x 40.5 (in the lobby wall's doorway, like the
  group door), 60, 80, 100; each a Glass (the group door's glass) + a Blocker (invisible, collides, tag PlaytimeWall,
  attribute Step 1-4). They open by playtime this visit (GameConfig.Playtime.Unlocks 300 / 600 / 900 / 1200 s):
  `Server/Playtime.server.luau` sets player attribute JoinedAt (server time) on join and makes the player list's
  leaderstats Playtime (a StringValue HH:MM:SS of all-time playtime: saved PlaytimeBefore + this visit, updated every
  second; Brice, 2026-10-13: "8:58:12"; 2026-10-14: "ALL playtime should count not just session", the walls stay per
  visit (his pick); tested: DevPlaytime 8h58m -> 8:58:09). The FIRST column (a BoolValue IsPrimary inside it since
  2026-10-17: made first alone, live still showed Trolls first and ranked by it; Roblox docs: IsPrimary wins) since 2026-10-16 (Brice: "should list
  them by playtime not by trolls"): Roblox's list ranks by it, a number as a number, text letter by letter
  (CoreScripts PlayerList PlayerKeys), so the hours are always two digits ("08:58:12" above "10:02:33" would be wrong
  unpadded: '9' > '1'); good to 99:59:59. The wall leaderboard shows it without the leading 0. Then leaderstats
  Trolls (IntValue; Brice, 2026-10-14: "ADD A TROLL COUNT(KILLS)"): every death Trolls.luau has ever credited you with
  (saved: Saves.luau field Trolls, "trolls are remembered between all visits"; dying doesn't reset it).
  Its name, the header players see, is GameConfig.Trolls.Column = "Lifetime Trolls" (Brice, 2026-10-20: so nobody
  takes it for the Cash balance); every lookup reads that. The wall board's tab and header say LIFETIME TROLLS;
  its store / view key stays "Trolls", and so does the save field.
  Cash (Brice, 2026-10-19 as "$Trolls"; 2026-10-20: "just have trolls and cash and each troll is 100 cash"): player
  attribute Cash, saved as field Cash (added like Escapes; everyone starts at 0), counted in Troll units; players see
  dollars: Shared/Money (unit x GameConfig.Trolls.CashValue 100, commas: 30 = "$3,000"). Trolls.luau pays it with each
  Troll, server only: 1, or the victim's bounty (their Trolls if 5+, at most GameConfig.Trolls.BountyMax 5 = $500;
  Brice: "a bounty should be 500 no more"), + CashPayback 1 for trolling whoever last trolled you within 60 s; nuke
  kills count; then remote Trolled tells the troller's HUD (the pop). Anti-farm, never shown: no Cash with fewer than 3 players in the
  server or for a non-player victim (Brice, 2026-10-19, after his live test: "less strict"; the same-victim 180 s and
  AFK 60 s checks are still in Trolls.luau, off at GameConfig CashSameVictim / CashAfk = 0). Saves.isLoaded(player) gates spending. Tested
  solo with the noob: DevCashAnyone on = +1, saved; off = 0 while the list still counts. Not tested: 3 players,
  bounty, payback, AFK (need real players).
  Bounty + payback on screen (step 3, 2026-10-21; Brice's picks: the tag in dollars, the payback marker only the victim
  sees), all only while Cash pays (3+ players; Studio: DevCashAnyone), never saying why: Trolls.luau sets player
  attribute Bounty (units, 0 = none; recomputed on Trolls change, join / leave, DevCashAnyone) -> Troll.local's gold
  BountyTag "BOUNTY $500" where the ADMIN tag sat (3.75 studs; ADMIN moves up to 4.65 while it shows). Pop-ups to
  everyone: "X has a $500 bounty!" (yours: "You have a $500 bounty on your head!") when it starts; "X claimed Y's $500
  bounty!" (green) when a player trolls them and gets paid. Getting trolled: "X trolled you! Troll them back for
  +$100" + remote Payback(by, untilServerTime) -> a red PAYBACK / "+$100  42s" BillboardGui (190 x 72 px, seen
  through walls, any distance, follows their respawns) over them on your screen only, gone at the window's end, when
  you claim it ("Payback! +$100"), or when they leave (Payback(nil)). Tested 2026-10-21 Studio: solo = no Bounty;
  DevCashAnyone + Trolls 5 = $500 tag + pop-up; death = 0; the marker on the noob (fired by hand) counts down and
  clears; a noob kill still pays with no errors. Not tested (needs 3 real players): the claim and payback pop-ups. 2026-10-20: DevPlayerGrab the noob + kill it (DevCashAnyone) = +1 Troll,
  $4,300 -> $4,400, the pop and count-up seen. In Studio the test noob / dummies always pay (Trolls cashFor: victim in
  workspace.DevDummies), burn in the lava (Ragdolls.burnDummy, Obby lava) and die when they fall below y -60
  (DevTools keepNoob), so a Troll works solo (Brice, 2026-10-20: "killing the noob should give me money"); tested: lava
  and fall each +1 Troll, +$100.
  Spending (step 2, 2026-10-19): Escapes, GameConfig.Trolls.EscapeCash 30. Remote Escape("Cash")
  (Server/Carry): held with a saved Escape = that one first; else needs Saves.isLoaded and Cash >= 30, then Cash -30,
  Escapes +1, used at once if held (else "Bought an Escape for $3,000!"); short = "Need $X more" (the same message
  again replaces the one showing: Troll.local). The Shop (Shared/StoreUI):
  your Cash centred over the cards (see below); the Escape card's button split into two halves the same size, R$
  (green) | $3,000 (gold, grey when short). Held (Troll.local): with saved Escapes one ESCAPE (n) button; with
  none two 270 x 104 buttons side by side, ESCAPE / R$ 8 (red) | ESCAPE / $3,000 (gold, grey when short), two lines
  each. Product Escape20 "20 Escapes" (Id 3720190551, R$ 80 = half of 20 x 8; ShopItems Escapes = 20, saved with its
  receipt; card x20 ESCAPES). Tested: shop screenshot, held buttons screenshot, 35 -> 5 and out, 5 = still held.
  Items until death for Cash (Brice, 2026-10-21, his prices): GameConfig.Trolls.CashItems SpeedCoil 10 / JumpCoil 10 /
  FlySwatter 20 / FryingPan 30 ($1,000 / $1,000 / $2,000 / $3,000). Remote CashBuy(key) (Server/Shop): refuses if you
  own the pass (Owns<key>), aren't loaded / alive, or already hold that tool ("You already have the X"); short = "Need
  $X more"; else Cash - cost, ItemTake(free, stow) = the tool in your hotbar until you die, "X until death: in your
  hotbar!". Shop card: R$ | "$1,000 / UNTIL DEATH" halves; once you own the pass for good, one OWNED button (rebuilt
  on Owns<key>). The Shop's top line: StudUI.Icons.Cash (36 px) + outlined white "$1,500" (26 px, sized by
  TextService), the pair centred. Tested 2026-10-21 Studio: buy $1,500 -> $500 + coil in backpack, second press
  "already have", pan "Need $2,500 more", death = coil gone, Owns set = one OWNED. Not tested: phones (the two-line
  cash button is small), 2 players. Analytics: custom event "Cash buy" (detail = the item key) + a journey step
  (Analytics.cashBought; 2026-10-21; tested: FlySwatter logged).
  Which way the
  list sorts text (highest first, like numbers) is read from the code's number sort, not seen with 2 players yet. Tested: the column shows first; a real kill adding 1 not tested (execute_luau's require is its
  own copy of Trolls.luau). `Shared/Playtime.luau` says
  which walls are open for a player (by time, or skipped: player attribute PlaytimeSkipped = the last wall opened
  early; both set only by the server, both gone when you leave); `StarterPlayerScripts/Playtime.local.luau` (every
  0.2 s) opens each open wall on your own screen (glass LocalTransparencyModifier 1, blocker CanCollide off) and puts
  a sign on the next closed wall (every closed wall further in shows only its item and its own countdown, small, at
  its top: FarItem / FarTime; Brice, 2026-10-14: "all have their own timers"): "Time Left to Unlock:", the
  room's item name (its pedestal's Item), m:ss, and when the room has an item (Brice, 2026-10-13, his reference's
  buttons) an orange Robux-icon "16" button and a green "WATCH AD" button (chunky and studded: rows of round studs
  on a rounded face over a darker lip it sinks onto when pressed; Brice: "the buttons i want studded"). The sign is a SurfaceGui in PlayerGui on the
  wall's Blocker (Face Left: the side you come from; the blocker fills the glass's space and a click's ray hits it,
  never the glass, so a gui on the glass got no clicks). Prompts at the wall do the same for keys and gamepads: F /
  ButtonY = R$, E / ButtonX = ad. R$ = remote PlaytimeSkip -> ShopUse "PlaytimeSkip" (ShopItems Kind Product, Id 0:
  a free test in Studio, "coming soon" live); WATCH AD = remote WatchAd -> AdService:ShowRewardedVideoAdAsync with a
  reward made from that same product (CreateAdRewardFromDevProductId), granted by Roblox through Shop's
  ProcessReceipt. The ad button shows only when AdService:GetAdAvailabilityNowAsync(RewardedVideo) says IsAvailable
  (asked near the wall, every 30 s at most, again after an ad; never in Studio or while the product Id is 0). The
  server sells a skip only for the next closed wall whose room has an item; a grant opens the next closed wall.
  Ads need (Roblox, read 2026-10-13): Brice 13+, ID-verified, 2-step on; the game public, ~2,000+ unique visitors a
  month, questionnaire done; Creator Hub > Monetization > Ads > Settings: Rewarded Video "Serving enabled" with this
  product as the reward. Rooms (Brice, 2026-10-14): 1 the fly swatter, 2 the jump coil, 3 the frying pan (the speed
  coil until 2026-10-15: "this should replace one of the coils"; Frying Pan above), 4 the Rusty
  Grapple (ShopItems RustyGrapple; Items ITEMS.RustyGrapple: Range 70 (50 at first), Cooldown 5 as Tool attributes that both
  Items.local and Items.server read before GameConfig.Grapple's; the 5 s only after a catch (a wall or a player), a miss
  waits GameConfig.Grapple.Cooldown (Brice, 2026-10-14: "if it misses u can click it as many times as you regularly
  would"; both sides keep lastWait from the last shot's kind; tested: catch, refused at 1.7 / 3.4 s, fired at 5.1 s,
  then misses fired every 1.4 s, server accepted each); model ServerStorage.Art.RustyGrapple = the grapple
  hook recolored rust brown, CorrodedMetal; PlaytimePedestal2-4 Item = PlaytimeJumpCoil / PlaytimeFryingPan /
  PlaytimeRustyGrapple). Tested in Play: room 4 refused before it opened; with DevPlaytime 1300 each room gave its
  item; the rusty grapple fired, refused 1.5 s later, fired again 6 s after. Room items: ShopItems Kind Playtime (Step, Gives): Take checks the wall on the server (a
  body carried or thrown past a closed wall can't take it; Brice) and hands the Gives item (ItemTake with free =
  true): until you die, taken again while the wall's open. Tested in Play: the sign read Fly Swatter 4:44 with R$ 16
  (no ad in Studio); an early Take gave nothing; a click on R$ opened wall 1 (no grab swing) and wall 2 showed only
  its time (empty room); F at the wall did the same; Take put the swatter in hand, again: still one; died: gone,
  wall still open, Take again: in hand; DevPlaytime 600: walls 1-2 open, wall 3 counting. Not tested: the ad (Studio
  can't), a real purchase, the server refusing a skip for an empty room (code only: the client hides the button).
  Base.GroupRoom (the reference's group-reward nook): the next east doorway, 4 studs of wall after the playtime one
  (z -12..8, 20 wide, 20 high; WallEast is now 5 parts), floor 20 x 20 (x 40..60), walls around it from y = -1, roof
  20 x 20 (top y = 21) on the back wall. The cutout (the way out to a future outside obby, like the reference's lava
  one): in the west wall beside the walkway, 4 studs from the north corner (z -36..-16), 20 wide, from the walkway's
  top (y = 8) to y = 28, under a 4-stud green band up to the base's top at 32 (Brice: "top needs 4 stud high green
  top"; WallWest is 4 parts: the wall under it stops at y = 7, under the walkway's tiles). Base.CutoutLanding: 12 x 20
  whole tiles outside it (x -52..-40, top y = 8), so the walkway runs straight on through the opening.
  Base.Platforms: 3 platforms up the west wall to it (x -40..-28), solid 4 x 4 columns standing on the lobby floor in
  level 1's obby piece colors (checker on top and sides, like the obby's blocks; the CutoutLanding tiles too):
  Platform1 12 x 12 top at y = 4 (z 4..16), Platform2 12 x 12 at y = 6 (z -12..0), Platform3 a 12 x 24 walkway at
  y = 8 (z -40..-16, level with the cutout's bottom); 4-stud gaps between them. Platform3.ChevronPath (invisible, tag ChevronPath,
  attributes Speed 5 / Spacing 6, read live): moving arrows along the walkway, made by StarterPlayerScripts/Chevrons.local.luau
  (white chevron image rbxassetid://705372919, from Creator Store decal 705372923; arrows glide toward the path's
  front and fade in / out; any part tagged ChevronPath gets them). All three rooms have a "Ceiling": a 0.05-thick plain wall-color sheet just under the roof (non-colliding, non-queryable), so
  inside the ceiling is plain like the reference while the roof's top keeps the checker. Base.ExitPath: 4 x 11 whole tiles out of
  the exit (x 20..36, z -84..-40); a 3-stud gap of open air between it and the room's side wall (filling it needs
  3-wide tiles). The north wall (-z, its 5 parts WallNorth around the
  doorways) is solid (Brice, 2026-10-15: "make the first level wall not see thru", with the Trolls board; it was
  see-through, T 0.5 with no collide / query / touch, since 2026-10-13; the levels' north walls above still are). The
  WallNorthBlockers from then (invisible, colliding, in the same spots) are still there, harmless. WallSouth is solid.
  Base.TrollsBoard: the leaderboard's part (a dark slab 26 x 18 x 0.4, its face at z -39.5: invisible, the
  see-through wall behind drew over the SurfaceGui from some angles) at x 0, y 33.5..51.5, on Level02's see-through wall: halfway between the level 1 obby pieces under it and the level 2 ones
  over it; tools/studio/build_trolls_board.luau, which also made the wall solid). Base.SpawnLocation: 16 x 16 at the center, Roblox's default
  spawn star decal (rbxasset://textures/SpawnLocation.png) on top; the part is invisible and non-colliding with its
  top 0.01 above the tiles, so players stand on the checker tiles under it (no lip). Neutral, default 10 s
  ForceField.
- Workspace.Level02 ... Level10 (Models): 9 wall rings stacked on the base (level k from y 32(k-1) to 32k, top at
  y = 320), same walls as the base (82 x 82 outside, 80 x 80 inside, 1 thick), but the see-through side is the north
  one (WallNorth T 0.5, no collide / query / touch, + WallNorthBlocker, invisible) and the south one is solid (Brice,
  2026-10-13: "make this wall solid, and make the other wall the see thru one, EXCEPT the bottom one", then "the
  complete other side, 180 degrees"; the lobby keeps its see-through south side), no floors (open
  shaft). Colors: a rainbow fade, HSV saturation 0.3, value 0.96, hue +36 degrees per level from the base sky blue
  (Brice, 2026-10-21: "shift all colors down twice", set in the place; until then base green ... lime, the two at the
  top now): base sky blue (171,215,245), blue (172,171,245), violet (216,171,245), pink (245,171,230), rose
  (245,171,186), peach (245,201,171), yellow (244,245,171), lime (200,245,171), green (171,245,186), aqua (171,245,231)
  at Level10; the lobby-green parts of Arena / CoilCourse went sky blue with the base.
- Spawn drop: OFF since 2026-10-21 (GameConfig.Spawn.Drop = false; Brice: "disable spawn drop", average session time
  fell ~6.6 -> 4.7 min the day it went live; suspected, same publish had the death fade, far blur, $Trolls bar): spawns
  stand on the SpawnLocation with Grab.SpawnProtection 5 s (invisible SpawnBubble); blur + death fade unchanged.
  Tested in Play: respawn at y 3, bubble 5 s, no errors. With Drop = true (Brice, 2026-10-20: "when people spawn,
  they fall from the top, and ragdoll down ... protection from
  dmg/grabs until they stand up from the ragdoll, and then give them like 2 seconds"): Carry onCharacter -> dropIn
  pivots every player's new body to GameConfig.Spawn.DropHeight 338 (just under Obby.Top.TopRoom.Floor, y 345) over
  Base.SpawnLocation, up to Spread 8 studs off the middle (random), and Ragdoll.start's it like a fall (Owner = the
  player: their game simulates it, Falls.MinTime / MaxTime). protectSpawn: ForceField "SpawnBubble" (Visible = false: protects but isn't drawn; Brice, 2026-10-20: "dont wanna see the ugly blue") + ProtectedUntil
  while limp, then SafeAfterUp 2 s after standing; SafeMax 15 s at most; no limp within 3 s (or a dummy) =
  Grab.SpawnProtection 5 s. StarterPlayerScripts/SpawnBlur.local: a BlurEffect "SpawnBlur" in the camera, Size 40,
  held 0.25 s, cleared over 1 s (Spawn.Blur / BlurHold / BlurFade). Death fade (same script, Brice 2026-10-20: "a
  seamless fade in and out"): gui DeathFade (DisplayOrder 100, a black Frame) goes black over Spawn.FadeOut 0.7 s,
  starting RespawnTime (3) - 0.8 s after Died; every new body starts black and fades in over FadeIn 0.8 s. Tested:
  killed my character -> black from 2.2 s, fully black 3.0 s, new body 3.3 s, clear by 4.0 s. Tested in Studio (my own respawns): limp at y 338,
  landed ~2 s later, bubble on while limp, up at MaxTime 7 s (nobody pressed jump) -> bubble gone 2 s later; blur
  ~40 -> 0 in the first ~1.25 s of the fall. Not tested: someone trying to grab a dropping / limp spawner (2 players).
- Lighting + sky (set in the place, matched to Brice's reference screenshots, 2026-10-12): the sun fixed at 3 pm
  (ClockTime 15, latitude 15; nothing changes it, so it never gets dark), Brightness 1.6, GlobalShadows off (no cast
  shadows: roofed rooms are as evenly bright inside as the reference's), Ambient (133,133,140) (indoor light),
  OutdoorAmbient (148,148,156) (shady side) (Brice, 2026-10-21: "a lil darker", picked "B" + "a little" warmth; were
  1.4 / (170,170,176) / (190,190,196)), EnvironmentDiffuse 0.2 / Specular
  0.6. Lighting.DepthOfField (Brice, 2026-10-20, picked "medium" from before / after shots): Enabled, FarIntensity
  0.35, FocusDistance 0, InFocusRadius 100, NearIntensity 0: sharp within ~100 studs, the far courses and horizon go
  soft (0.2 barely shows, 0.5 too strong). Sky (Brice, 2026-10-15: the map "isnt vibrant enough", the sky not the lighting; "realistic and good looking
  clouds nice and deep blue", picked A of 9 Creator Store skies): deep blue with realistic cumulus, low clouds round
  the horizon, clear overhead. Faces Bk 591058823, Dn 591059876, Ft 591058104, Lf 591057861, Rt 591057625, Up
  591059642, set on the place's own Sky (only the textures copied from model 79778158338852: it hid a Script
  "qPerfectionWeld", never put in the game; Brice: "make sure there is no backdoor scripts"; a scan after found only
  the game's own scripts). Before it (2026-10-14, with the lava: "put some warmness in the sky", Creator Store sky
  119081206335349): a peach-orange sunset, faces Bk 458016711, Dn 458016826, Ft 458016532, Lf 458016655, Rt
  458016782, Up 458016792 (that model hid a Script "PoseTexture" + ModuleScript inside, deleted unrun, like sky
  84935935568052's). Tried first: 253030058 "real sky" (his "wow do this"), but only one side is lit, the rest nearly
  black ("half the sky is way too dark"). Check all six faces of a sky before using it (a sheet of Lf/Ft/Rt/Bk/Up).
  Terrain Clouds off (Enabled false; were cover 0.68 / density 0.45: white 3D clouds drawn over the sky picture, Brice:
  "the clouds are straight white"). Atmosphere Density 0.2, Offset 0, Color (195, 215, 240), Decay (110, 145, 200)
  (light blue to match the blue sky, Brice 2026-10-15; with the sunset (255, 185, 140) / (230, 130, 90)), Glare 0,
  Haze 0: the lava fades into the distance; any Haze tinted the sky itself. ColorCorrection
  saturation 0.5 / contrast 0.28 / brightness -0.08 / tint (255,245,230) warm, Bloom 0.1 / 24 / 1.6 (lighting B + warmth,
  2026-10-21; before: "Crisp", Brice's pick of 3, 2026-10-15: saturation 0.45 / contrast 0.25 / brightness -0.02 / tint
  white, Bloom 0.15 (were 0.25 / 0.1 / tint (235,243,255), Bloom 0.5: the
  blue tint balanced the sunset; the strong glow made the floors milky), SunRays 0.06 / 0.5. Before the lava: the
  classic sky (rbxasset://textures/sky/sky512_*.tex, blue below the horizon, like the reference), Atmosphere Density 0.
- Leaderboard (Brice, 2026-10-15: "a leaderboard to show everyones trolls" from every server, top 25, scrollable,
  your own place / playtime / trolls fixed at its bottom, him hidden; then ranked "on playtime not troll count, but
  still display troll count", usernames "not nickname", then "be able to lsit it top down by both trolls and time"):
  `Server/TrollsBoard.server.luau`, two OrderedDataStores, key u<UserId>, one read gives both columns: PlaytimeBoard_v1
  (Studio PlaytimeBoard_Studio_v1), Playtime seconds x 1e7 + Trolls, everyone who played; TrollsBoard_v1 (Studio
  TrollsBoard_Studio_v1), Trolls x 1e8 + Playtime, everyone with a troll (it was the board's only list for its first
  hour live). Posted to both (UpdateAsync, keeps the higher: both only go up) every Board.WriteEvery 60 s, on leaving
  and at close, once both saves have loaded (player attributes TrollsLoaded, set by Saves, and PlaytimeBefore);
  GameConfig.Board.Hidden (Brice) never posted or shown. Everyone who played before it was posted once (2026-10-15,
  run on the live stores from a Studio Play server; from Edit every write hung after ~300): the playtime list from
  the saves (tools/studio/backfill_board.luau, which now posts both; it only reads saves), 824; the Trolls list from
  the playtime list, 359. Each list's top 5 pages of 100 are read every 120 s; every 10 s this server's players are
  merged in live and each top Board.Shown 100 published (ReplicatedStorage attributes BoardPlaytime / BoardTrolls, JSON u / n
  username / t / p), each player's places in attributes BoardRankPlaytime / BoardRankTrolls ("12", "500+" below the
  pages read; nil = none). `StarterPlayerScripts/TrollsBoard.local.luau` draws it from PlayerGui on Base.TrollsBoard
  (a SurfaceGui takes scrolls and clicks only from there): red studded TOP TROLLS, tabs PLAYTIME (blue) / TROLLS
  (orange), the other one dimmed, PLAYTIME first, each player's own pick; header (the sorted column lit), 25 rows
  (rank in gold / silver / bronze for the top 3, headshot rbxthumb AvatarHeadShot, username; Trolls, Playtime
  H:MM:SS; 100 rows, 25 until 2026-10-16: Brice "top 100"), players in this server live from their player list columns; your row fixed under the list on a green
  plate (your place on the shown list, "-" when not on it). Left alone 6 s the list steps down a row every 1.25 s + its 0.6 s glide (2.5 until 2026-10-16); at
  the end it goes to the top of the other tab (gamepads can't point at it). Tested in Studio with seeded entries
  (removed after): 25 rows, sorted, his entry hidden, his row "-", auto-scroll, usernames; a real post (Brice
  un-hidden once: #1 live, leaving posted his total); both lists sorted right, a real click on TROLLS switched tabs. Not tested: a mouse-wheel / touch scroll, two players.
- Saves (the game's first, 2026-10-14): `Server/Playtime.server.luau`, DataStore PlayerData_v1 (Studio:
  PlayerData_Studio_v1), key u<UserId>, value { Playtime = seconds }. Loaded on join into player attribute
  PlaytimeBefore (3 tries); saves only ADD the visit's unsaved seconds (UpdateAsync on the stored table, one save per
  player at a time), every 60 s, on leaving and in BindToClose (up to 25 s): no session lock needed, nothing to
  overwrite. Studio's DevPlaytime shifts JoinedAt but also PlaytimeShift, which saves leave out. Studio with API access
  off: one warning, saves off. Other fields may be added to the same table later (keep UpdateAsync, keep old
  fields). `Server/Saves.luau` (started by Main) adds Escapes (the player attribute, loaded on join on top of any this
  visit already got; its change is added every 10 s, on leaving, at close) and StarterGiven (set in the same store
  call that adds the pack's escapes, so it can't happen twice), and the daily wheel's fields (2026-10-14, added, none
  renamed): Spins (like Escapes: the attribute's change is added), DailyAt + Streak (claimDaily checks and writes the
  claim in one store call), Won = { [item] = true } (markWon, written at once; each sets Owns<item> on join), and
  Trolls (2026-10-14, Brice's OK: the leaderstats Trolls column's change is added like Spins; on join the column
  starts at the saved count plus any this visit already got). Trolls tested: +3 -> autosave stored 3; +2 then a kick
  -> 5; rejoined -> the column shows the saved count. Settings = { Music 0..1, Sounds, Aim, Blur (2026-10-20; an old
  client's missing Blur = on) } (2026-10-14, Brice: "add
  function to remember music options etc"): Shared/SettingsUI sends remote SaveSettings(music, sounds, aim, blur) 0.6 s
  after a change in the window (throttled 0.25 s on the server, music in 5% steps); the next save writes the whole
  table (the last choice wins, not added up); on join the server sets SettingMusicVolume / SettingSounds /
  SettingAim on the player. Tested: real clicks set the aim line OFF and music 25% -> the autosave stored
  Settings {Music 0.25, Sounds true, Aim false}; rejoined -> both attributes back and the window showed 25% / OFF
  (test field removed from his Studio save after). Studio's Stop ends the server ~0.1 s into BindToClose, so a save
  made at Stop lands only sometimes (seen both ways): test saves by kicking, not by Stop. Tested: bought the pack -> Escapes 3, save
  StarterGiven / Escapes 3; bought again -> still 3; spent one -> saved 2; rejoined -> 2. Playtime tested: an empty test key, 19 s played then Stop -> 20; next Play PlaytimeBefore 20, the autosave stored 79,
  Stop -> 100 (20 + the 80 s visit: no double count).
- ServerStorage.Coils (imported 2026-10-12, not used yet): Roblox's own gear, loaded with InsertService:LoadAsset.
  SpeedCoil = Speed Coil (gear 99119158, red, 2 scripts); JumpCoil = Gravity Coil (gear 16688968, low gravity jumps,
  1 script). Scripts checked: no require / loadstring / HttpService.
