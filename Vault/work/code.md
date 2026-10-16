# Code: leaderboard live; by playtime + usernames + solid back unpublished (2026-10-15)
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

## Done since live (aab48fa), not published yet
- Leaderboard: tabs PLAYTIME / TROLLS (each list sorted top down, PLAYTIME first), usernames not display names, a
  solid dark back (the see-through wall drew over it); both lists filled with every saved player (playtime 824,
  Trolls 359) (docs/DEVELOPER_NOTES.md "Leaderboard"). Place change: Base.TrollsBoard is a dark slab 26 x 18 (goes
  live with a publish from Studio). Funnels: none apply.
- Next (Brice): the sky "not vibrant enough" (his call: the sky, not the lighting; he wants "realistic and good
  looking clouds nice and deep blue"). Shown 2026-10-15: A (recommended) Bk 591058823 Dn 591059876 Ft 591058104
  Lf 591057861 Rt 591057625 Up 591059642 (textures from Creator Store model 79778158338852, its script not used),
  deep blue + realistic cumulus, all sides checked; D warm pastel clouds (653719502..); B cartoon blue (2346323654..);
  others had no clouds or box seams. With A, the Atmosphere's orange haze should go light blue. Nothing changed yet.

## Live since 2026-10-15 (aab48fa)
- The leaderboard v1 (by Trolls) + the solid north wall; set down, hit lag, ragdoll + throw fixes, test noob.
- Done 2026-10-15 (UI chat, live): escape leaves the carrier standing + no pair wait (payback), set down pair wait 1 s
  (Grab.SetDownPairCooldown), ESCAPE (n) when you own escapes, every price = what that player pays (Shared/Prices).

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
