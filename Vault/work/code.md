# Code: ready to publish (bounty, Cash items, Natural fall); thrown-body jitter pick waiting (2026-10-21)
Detail: docs/DEVELOPER_NOTES.md (code map, every part's size and place), docs/GAME_DESIGN.md (decisions), CLAUDE.md
building rules. What each publish shipped: docs/RELEASES.md. Reusable kits for other games: Documents/RBLX_Creations
(RBLX_Ragdoll, RBLX_UI; master Memory-Rules).

## Now
- Committed, not published: PC right pair in the bottom quarter (c80b908, c9441bb); Trolls + Cash ($100 a Troll,
  bounty max $500, bottom-left pair, the "+$100" pop flying into it; top $Trolls bar gone, nuke banner back to y 120);
  pop sounds; coils / swatter / pan for Cash until death, OWNED when owned for good, Shop Cash line = money noob + "$n",
  wheel says UNTIL DEATH (2026-10-21); bounty tag "BOUNTY $500", bounty pop-ups, PAYBACK marker (2026-10-21).
- Live check owed once published: the "$1,000 / UNTIL DEATH" button readable on a phone; with 3+ players: the bounty
  claim pop-up, the PAYBACK marker on whoever trolled you and "Payback! +$100".

- Lighting trial in Studio, not saved, waiting on his yes (2026-10-21, his pick "B" + "a little" warmth): Ambient
  (133,133,140), OutdoorAmbient (148,148,156), Brightness 1.6, ColorCorrection brightness -0.08 / contrast 0.28 /
  saturation 0.5 / tint (255,245,230), Bloom 0.1; shadows still off. The old look (to undo): docs/DEVELOPER_NOTES.md
  "Lighting + sky". Once he keeps it (Ctrl+S): rewrite that entry.
- Map colors shifted 2 levels in Studio, not saved, waiting on his yes (2026-10-21, his ask: "the bottom 2 colors are
  put on top and the bottoms start with light blue"): each part's hue moved to the level two above's (same saturation /
  brightness: every level shares them), in Base, Obby (TopRoom too), Level02-10, and the lobby-green parts of Arena /
  CoilCourse; lobby now light blue, then blue, purple ... green, aqua at the top. Undo = the same hue step back 2
  (match each part's hue to the nearest Level wall hue, s >= 0.25, v >= 0.7). Kept: update DEVELOPER_NOTES' color lines.

## Live checks owed (what shipped: docs/RELEASES.md)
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
(nothing queued)

## Later
- His list: controls hints for new players, badges, arena reward; sounds still open (docs/SOUNDS.md).

## Waiting on Brice
- Thrown body jittery on your own screen (Brice, 2026-10-21; same with the old and new fall, not from today's work):
  measured in Studio solo, the body holds still ~0.25 s after the throw, jumps 4.8 studs, then moves in ~16 Hz pulses
  (the server simulates it). Options given: your own game flies your thrown body (smooth; needs his hard-rule OK,
  knocks it causes would need a server check), or check live first.
- Falling look: Natural is now the default (2026-10-21), his test owed; Pose / Loose / Wind stay in Studio
  (workspace attribute DevFlail in Play) to compare.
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
