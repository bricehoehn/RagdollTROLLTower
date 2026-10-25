# Ragdoll Troll Tower code map: State, UI kit, prices, HUD, Shop, Starter Pack, StudUI

One page of DEVELOPER_NOTES.md (the index: DEVELOPER_NOTES.md next to dev/). Keep it current: replace stale text instead of appending history.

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
