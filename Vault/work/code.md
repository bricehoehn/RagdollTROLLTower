# Code: live 356e191; Lifetime Trolls rename + $Trolls top bar not published; step 3 next (2026-10-20)
Detail: docs/DEVELOPER_NOTES.md (code map, every part's size and place), docs/GAME_DESIGN.md (decisions), CLAUDE.md
building rules. What each publish shipped: docs/RELEASES.md. Reusable kits for other games: Documents/RBLX_Creations
(RBLX_Ragdoll, RBLX_UI; master Memory-Rules).

## Now (committed, not published)
- 8c78b49: player list column + wall board say "Lifetime Trolls" (Brice: not the balance).
- Gold "$Trolls: n" bar top centre (Hud), press = Shop; pop-ups start under it. Phone look untested.
- Far blur (Lighting.DepthOfField medium, in the place: needs his Ctrl+S) + Settings "Distance blur" ON / OFF (saved).
- Spawn drop: limp from the top of the tower, safe until up + 2 s, blurry screen clears as you fall. Live check: grab
  a spawner.

## Live checks owed (what shipped: docs/RELEASES.md)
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
- $Trolls currency (docs/TODO.md, his picks): steps 1-2 live 2026-10-19. Next: step 3 bounty / payback banners + head
  tag (no "3+ players" notice: backend only).
- Grab bug (his clip Downloads/TrimmedclipfromOct152026.mp4): after picking someone up the carrier turns oddly, as if
  pivoting off-center (his hunch: grabbing someone mid-jump). Not reproduced in Studio: grabbed the noob mid-jump
  (no weight, balance point on the carrier, no tilt), and the noob grabbed me mid-jump (my game went PlatformStanding
  at once). Needs a 2-player test; suspect the held player's own game (network) until then.

## Later
- Bug (old): the ADMIN tag / Trolls count use StudsOffsetWorldSpace and slide sideways while you lie limp (fix offered:
  StudsOffset).
- His list: controls hints for new players, badges, arena reward; sounds still open (docs/SOUNDS.md).

## Waiting on Brice
- A 2-player test (covers the grab bug and the 2-player checks above); rewarded ads (turn on Rewarded Video in Creator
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
