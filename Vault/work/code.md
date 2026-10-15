# Code: next the all-time Trolls leaderboard on the lobby's north wall (not started); fixes since live unpublished (2026-10-15)
Detail: docs/DEVELOPER_NOTES.md (code map, every part's size and place), docs/GAME_DESIGN.md (decisions), CLAUDE.md
building rules. Reusable kits for other games: Documents/RBLX_Creations (RBLX_Ragdoll, RBLX_UI; master Memory-Rules).

## Now
- Whole v2 game playable: tower obby, troll + coil courses, arena, lobby rooms, grab / throw / ragdoll, items, HUD,
  Shop, Starter Pack, Admin, Daily wheel, Settings (saved), saves (Trolls column saved), analytics.
- Lava sea 50 studs under the map (tools/studio/build_lava.luau, Fabric: no glare), warm sunset sky (Lighting, in the
  place). Floor signs (tools/studio/build_floor_signs.luau + FloorSigns.local): Poor Man's Carpet arrow on the west
  steps, coils arrow at the coil door, Magic Carpet "UP" just north of the spawn (moved 2026-10-15: "so more see it").
- Recent tuning (2026-10-14/15): get up 1 s after going limp (auto at 10 s), grab swings 0.5 s apart, Grapple 125
  studs, Rusty grapple 70, Jump Coil out = no fall ragdoll, coils stay on while you hold someone, no walking sound on a
  carpet, studded ESCAPE / SET DOWN, letter holes lined (StudUI.text), Jonchu (indeednt) gifted Admin (GameConfig.Gifts).
- Outfit room: 26 looks alternating woman / man (14 women on doll bodies, 8 with cute faces; 12 men on R15), all white
  skins. Rules: Vault/memory/outfit-room-preferences.md.
- Frying Pan (2026-10-15): the playtime hall's room 3 (in place of the speed coil), works like the fly swatter but
  slams down overhead, "BONK!", 5 damage only on a real hit, clank 1 / 2 at random (docs/DEVELOPER_NOTES.md "Frying
  Pan"; his rules: docs/GAME_DESIGN.md). Tested on the noob; not with 2 players. Fifth pass on his notes: the pan
  resting on the shoulder out of the head (handle tipped in the fist, wrist 45), the slam on to the torso, a swing
  whoosh (swatter too): Brice tested it ("it tests well lets ship it"). Fly swatter then reworked the same way: held
  low at the side, raise-slap-lower, half a stud lower, hits only mid-slap; forearm nudge 0.01 on both. The pan is
  also sold for good: "Painful Pan" pass 2037032574 R$ 89 (pedestal beside the swatter's, HUD Shop), knocks 2x the
  swatter; swatter R$ 49. Lobby row: Carpet, Grapple, Pan, Swatter, then KILL EVERYONE centered on the short platform.
- Analytics: funnels Onboarding, Tower climb, Troll course, Coil course, Shop; events Route, Outfit tried on / buy
  prompt, Action, Window opened, Admin power, Bought.

## Next: the Trolls leaderboard (Brice, 2026-10-15, his screenshot of the lobby looking north; "first we context
## reset, then begin")
- "a troll leaderboard ... for all existing games ever, a leaderboard to show everyones trolls": all-time, every
  server. Rows: the name on the left "with a lil square of their player icon if possible" (avatar headshot), on the
  right their Trolls and their Playtime. Sorted by Trolls (assumed; ask if unsure). Built on the wall, not the HUD.
- The wall: the lobby's north wall (Base.WallNorth, 5 parts around the outfit room's opening x -16..16 and the exit
  x 20..36; see-through T 0.5 + invisible WallNorthBlockers: docs/DEVELOPER_NOTES.md "The north wall"). "i want this
  wall to not be see thru, only this wall though, everything above, keep see thru": make the lobby-level north wall
  solid; the tower levels' walls above stay see-through. The board goes on its inner (lobby) face centered above the
  outfit room's doorway (his scribble: in the wall area between the doorway's top and the next level's platforms).
  Check the wall's real height and parts in Studio first; screenshot it for him before and after.
- Data: Trolls is saved (PlayerData_v1 field Trolls; Playtime too: docs/DEVELOPER_NOTES.md "Saves"). An all-time board
  needs an OrderedDataStore (new store: Brice's OK is implied by the ask, say so; Studio a separate test name like the
  saves), written when saves write, read every minute or two (top 10-25), plus each listed player's playtime and name
  (Players:GetNameFromUserIdAsync, thumbnails via rbxthumb://type=AvatarHeadShot). Never touch real saves; existing
  players' totals reach the board when they next play and save (say so). Look at RBLX_Creations first (nothing there yet).
- Style: StudUI look (studded, two-tone, Vault/memory/studded-buttons.md), readable from the lobby floor; a SurfaceGui
  on the wall draws fine (only ViewportFrames need the PlayerGui clone: FloorSigns.local).

## Done since live (1972d41), not published yet
- SET DOWN starts on the key press and lets go at 0.26 s; pan / swatter hits allowed for the swinger's lag (MAX_LAG
  0.25 s, swings spaced by click time); limp humanoids kept in Physics every frame (the "limp but walking" glitch;
  cause suspected, Brice to watch live; the RBLX_Ragdoll kit has the same weakness, offered); thrown bodies bouncy
  only in the air + the old stays-bouncy-forever bug fixed + joints 20% firm (Throw.Floppiness 0.8); throw release:
  no touching the thrower for 0.35 s, flight one frame after the let-go; Studio noob limp 3.5 s (StayLimp).
- Done 2026-10-15 (UI chat, live): escape leaves the carrier standing + no pair wait (payback), set down pair wait 1 s
  (Grab.SetDownPairCooldown), ESCAPE (n) when you own escapes, every price = what that player pays (Shared/Prices).
- Bug (old): the ADMIN tag / Trolls count use StudsOffsetWorldSpace and slide sideways while you lie limp (fix offered:
  StudsOffset).
- His list: controls hints for new players, badges, arena reward; sounds still open
  (docs/SOUNDS.md).

## Waiting on Brice
- A 2-player test; rewarded ads (turn on Rewarded Video in Creator Hub once eligible).

## Watch out
- Hard rule: copy the trend, never the games. Study his photos element by element first. No obby bot tests.
- Studio's ids change per session (list_roblox_studios); Script Sync can lag: check a script's Source before Play.
  A running Play of his may be stopped for tests (Vault/memory/stop-his-play-to-test.md); say so.
- execute_luau's require is its own copy: use BindableEvents (ItemTake / ItemGranted / ShopUse) or real clicks.
  Studio Play blocks loadstring: paste module code into the call as functions to test unsynced code.
- Back up his Studio save before tests that write it; test save-on-leave with a Kick, not Stop.
- SurfaceGui ViewportFrames draw nothing on a part: show them from PlayerGui (FloorSigns.local); text caps at 100 px.
- UI (HUD, windows, StudUI look) belongs to Vault/work/ui.md.
