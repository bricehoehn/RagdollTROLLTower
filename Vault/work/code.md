# Code: swatter sound fix unpublished; pan model + grab-axis bug next (2026-10-16)
Detail: docs/DEVELOPER_NOTES.md (code map, every part's size and place), docs/GAME_DESIGN.md (decisions), CLAUDE.md
building rules. Reusable kits for other games: Documents/RBLX_Creations (RBLX_Ragdoll, RBLX_UI; master Memory-Rules).

## Now
- Whole v2 game playable: tower obby, troll + coil courses, arena, lobby rooms, grab / throw / ragdoll, items, HUD,
  Shop, Starter Pack, Admin, Daily wheel, Settings (saved), saves (Trolls column saved), analytics.
- Lava sea 50 studs under the map (tools/studio/build_lava.luau, Fabric: no glare), warm sunset sky (Lighting, in the
  place). Floor signs (tools/studio/build_floor_signs.luau + FloorSigns.local): Poor Man's Carpet arrow on the west
  steps, coils arrow at the coil door, Magic Carpet "UP" just north of the spawn (moved 2026-10-15: "so more see it").
- Recent tuning (2026-10-14/15): get up 1 s after going limp (auto at 15 s, was 10), grab swings 0.5 s apart, Grapple 125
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

## Live since 2026-10-15 (14768ea), before
- Leaderboard on the lobby's north wall: tabs PLAYTIME / TROLLS (each list sorted top down, PLAYTIME first),
  usernames, your row fixed at the bottom, Brice hidden, a solid dark back; both lists filled with every saved player
  (playtime 824, Trolls 359) (docs/DEVELOPER_NOTES.md "Leaderboard"). Lobby north wall solid.
- Sky: deep blue realistic clouds + light blue haze (his pick "a"; textures only, game scanned clean).
- Before (aab48fa / 1972d41): set down, hit lag, ragdoll + throw fixes, test noob; UI chat: escape leaves the carrier
  standing + no pair wait, set down pair wait 1 s, ESCAPE (n), every price = what that player pays (Shared/Prices).
- Not tested yet: the board's mouse-wheel / touch scroll, two players.

## Live since 2026-10-16 (290be20): needs his live check
- Throw release covers the thrower's root part and lasts 0.6 s (his live clip: throwing while walking + jumping lifted
  him with the body). Cause suspected, not reproduced in Studio. Funnels: none apply.
- Leaderboard shows the top 100 of each tab (was 25), scrolls itself a row every 1.25 s + glide. Tested with the live lists read in Studio: 100 rows each, all
  named, the list scrolls.
- Freeze sooner (his live clip: the landed body shook ~1 s before freezing): hold 0.5 s, backup 1.5 s (his "sure .5").
  Tested with 0.2 s lag on my own character.

## Live since 2026-10-16 (84892d6)
- Color grading "Crisp" (his pick): ColorCorrection Sat 0.45 / Con 0.25 / tint white, Bloom 0.15 (in the place:
  Lighting; goes live with a publish from Studio). Funnels: none apply.
- Auto stand up 15 s (was 10).
- Resting ragdolls frozen (Ragdoll Settings.RestFreeze): they "jitter in place after settling" on other screens
  (Roblox's network smoothing; measured, not this session's changes); a body at rest 1 s is anchored, anything acting on
  it unfreezes it the same frame (docs/DEVELOPER_NOTES.md "RestFreeze"). Brice: "if its good we publish but prep to
  revert it if its hot ass or gamebreaking": off = RestFreeze = false (one line). Backup rule (torso still 2.5 s) added after his
  live clip (a thrown player lying there shook ~15 times a second on his screen); tested with 0.2 s fake lag. Watch live: a grapple on a lying
  body, walking into one, bodies on moving floors.

## Next (Brice, 2026-10-16: "we will work on this later"; he hasn't Studio open)
- Swatter hit sound starts at 0.32 s now (a4e1388, unpublished: the clip was silent until the crack at 0.34). Check it
  in Studio, then he publishes.
- Painful Pan pedestal: the pan's coloring looks wrong, like it's "coming off" (Brice: not physically apart; his
  screenshot shows patchy blue / dark on the pan and handle). Check its texture / material / colors on the pedestal's
  display model (and the held Tool), and the other pedestal models too.
- Grab bug (his clip Downloads/TrimmedclipfromOct152026.mp4): sometimes after picking someone up "the axis in which
  the middle of your body is changes" and his movement feels off. Not looked into yet: watch the clip frame by frame
  first (suspects: the carry pose's CarrierHip / HipHeight, the held body's mass or collisions, the root part).
  Brice's hunch: it happens when you grab someone mid-jump. Fits the code: Carry.grab welds the body where it is
  (the weld starts at their spot, then C0 snaps to the hold), and their humanoid's jump / freefall state and upward
  velocity come with them into your assembly. Test that first: grab a jumping target.
- Nuke rework idea: docs/TODO.md.

## Later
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
