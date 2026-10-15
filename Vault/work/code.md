# Code: v2 live; lava, floor signs, new outfits, route funnels done; frying pan next (model first) (2026-10-15)
Detail: docs/DEVELOPER_NOTES.md (code map, every part's size and place), docs/GAME_DESIGN.md (decisions), CLAUDE.md
building rules. Reusable kits for other games: Documents/RBLX_Creations (RBLX_Ragdoll, RBLX_UI; master Memory-Rules).

## Now
- Whole v2 game playable: tower obby, troll + coil courses, arena, lobby rooms, grab / throw / ragdoll, items, HUD,
  Shop, Starter Pack, Admin, Daily wheel, Settings (saved), saves (Trolls column saved), analytics.
- Lava sea 50 studs under the map (tools/studio/build_lava.luau, Fabric: no glare), warm sunset sky (Lighting, in the
  place). Floor signs (tools/studio/build_floor_signs.luau + FloorSigns.local): Poor Man's Carpet arrow on the west
  steps, coils arrow at the coil door, Magic Carpet "UP" south of the spawn.
- Recent tuning (2026-10-14/15): get up 1 s after going limp (auto at 10 s), grab swings 0.5 s apart, Grapple 125
  studs, Rusty grapple 70, Jump Coil out = no fall ragdoll, coils stay on while you hold someone, no walking sound on a
  carpet, studded ESCAPE / SET DOWN, letter holes lined (StudUI.text), Jonchu (indeednt) gifted Admin (GameConfig.Gifts).
- Outfit room: 26 looks alternating woman / man (14 women on doll bodies, 8 with cute faces; 12 men on R15), all white
  skins. Rules: Vault/memory/outfit-room-preferences.md.
- Analytics: funnels Onboarding, Tower climb, Troll course, Coil course, Shop; events Route, Outfit tried on / buy
  prompt, Action, Window opened, Admin power, Bought.

## Next
- Frying Pan (Brice picked it, 2026-10-15): the Blender chat makes the model from his reference photos first
  (Vault/work/blender.md has the handoff); then its code (a swatter-like swing with a big BONK, squashed head, dizzy,
  ragdoll): plan to Brice first; price / how it's sold is his. His rules so far (9 damage, only a real swing that
  connects, sounds 1 / 2 at random): docs/GAME_DESIGN.md "Frying Pan".
- Bug (old): the ADMIN tag / Trolls count use StudsOffsetWorldSpace and slide sideways while you lie limp (fix offered:
  StudsOffset).
- His list: controls hints for new players, lobby leaderboards, badges, arena reward; sounds still open
  (docs/SOUNDS.md).

## Waiting on Brice
- Publish confirmation for everything after d295385 (he said "ok im publishing" at 74bcfc6, not confirmed); Ctrl+S.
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
