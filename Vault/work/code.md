# Code: b632ff3 live; thrown players "fling again" after landing, open (2026-10-21)
Detail: docs/DEVELOPER_NOTES.md (code map, every part's size and place), docs/GAME_DESIGN.md (decisions), CLAUDE.md
building rules. What each publish shipped: docs/RELEASES.md. Reusable kits for other games: Documents/RBLX_Creations
(RBLX_Ragdoll, RBLX_UI; master Memory-Rules).

## Now
- Committed, not published: SelfFly off + smooth copies of flying bodies (BodyCopy.local; his pick "3" after thrown
  bodies looked "suuuper jitery" live): live since b632ff3 (2026-10-21), with slides and the exact launch.

## Live checks owed (what shipped: docs/RELEASES.md)
- b632ff3: smooth throws confirmed by Brice ("looks good", 2026-10-21). Still to watch: head tags on a flying body, a
  slap / admin power with fire (the fire stays on the hidden real body).
- f51e0bc: the Natural fall (spawn drop, falls, throws) and its landing; the "$1,000 / UNTIL DEATH" button on a phone;
  with 3+ players: bounty claim pop-up, PAYBACK marker, "Payback! +$100"; Cash buy events in Analytics (~24 h).
- f51e0bc: the new lighting and colours on a phone (darker: readable signs, lava still bright).
- b4a4f58: grabbing / hitting a player while they drop in or lie there after spawning (should fail; bubble invisible).
- b4a4f58: "Lifetime Trolls" header shows in full.
- b4a4f58: the death fade feels smooth for lava, nuke and thrown deaths; the far blur doesn't hide far players.
- 6c3c4f1: Troll course funnel step 6 completion (Swings -> Plank bridge lost 53% before the bigger, calmer swings).
- 6c3c4f1: the player list ranks by Playtime (IsPrimary), Brice at the top.
- 6c3c4f1: the HUD's left button column on a real phone: the camera notch, the joystick (Vault/work/ui.md).
- 290be20: throwing while walking + jumping no longer lifts the thrower (cause suspected, not reproduced in Studio).
- 290be20: a landed body freezes without shaking ~1 s first (hold 0.5 s, backup 1.5 s).
- 84892d6: resting-body freeze (RestFreeze): watch a grapple on a lying body, walking into one, bodies on moving
  floors. Hot or game-breaking: RestFreeze = false (one line) (Brice: "prep to revert").
- 83602d3, with real players: the nuke rework (tested solo), thrown bodies only through walls their player can pass.
- 14768ea: the leaderboard's mouse-wheel / touch scroll.
- Frying Pan: tested on the noob only, not with 2 players.

## Next
- Open bug (Brice, 2026-10-21, live, his ping 150): a body he throws lands, then "a second" later flings again,
  "usually larger", "they skip kinda", only real players. Not reproduced in Studio (0.2 s fake lag): the noob thrown
  (copy lands in step), you thrown (hand-back at ~0.5 s, frozen ~1.4 s later, no move). Suspects, unconfirmed: the
  hand-back's owner switch (stall then jump on other screens) or getting up (jump). HandBack = false tried and
  dropped: your own resting body then shook ~10 deg a frame on your screen for 4 s+ (on: under 1, frozen ~1 s).
  Waiting on his screen recording.

## Later
- His list: controls hints for new players, badges, arena reward; sounds still open (docs/SOUNDS.md).

## Waiting on Brice
- A 2-player test (the 2-player checks above); rewarded ads (turn on Rewarded Video in Creator
  Hub once eligible).

## Watch out
- Hard rule: copy the trend, never the games. Study his photos element by element first. No obby bot tests.
- Studio's ids change per session (list_roblox_studios); Script Sync can lag: check a script's Source before Play.
  A running Play of his may be stopped for tests (Vault/memory/stop-his-play-to-test.md); say so.
- execute_luau's require is its own copy: use BindableEvents (ItemTake / ItemGranted / ShopUse) or real clicks.
  Studio Play blocks loadstring: paste module code into the call as functions to test unsynced code.
- Back up his Studio save before tests that write it; test save-on-leave with a Kick, not Stop.
- SurfaceGui ViewportFrames draw nothing on a part: show them from PlayerGui (FloorSigns.local); text caps at 100 px.
- UI (HUD, windows, StudUI look) belongs to Vault/work/ui.md.
