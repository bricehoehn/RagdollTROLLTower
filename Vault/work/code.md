# Code: v1 scrapped, starting over; parts come back on Brice's call (2026-10-12)
Detail: archive/game-v1/README.md (v1's parts, files, dependencies), docs/ROADMAP.md, docs/GAME_DESIGN.md

## Now
- Brice scrapped the whole game v1 ("entire game for now, we will bring back aspects later like ragdoll, grab etc").
  Saved: archive/game-v1/ (all code + v1 docs, tools, store text) and git tag `game-v1`.
- src/ keeps only Brice's RBLX_UI kit. Studio matches (Script Sync deleted the scripts); the Edit preview map is gone;
  Lighting's Atmosphere / Bloom are back to the template's (other Lighting values stay as v1 set them).

- Restart, step 1 (Brice): the base, built in Studio (Workspace.Base): an 80 x 80 box, 32 high, open top, pastel
  green (docs/DEVELOPER_NOTES.md "State").

## Next
- Brice's next step on the new map / which v1 part comes back first.

## Waiting on Brice
- The restart plan. (v1's launch steps: archive/game-v1/docs/LAUNCH_CHECKLIST.md, for when a version is ready.)

## Watch out
- Project hard rule: own floors / code; colors and sizes from his reference photos are fine. His reference tower
  measures ~80 studs across, inside and out (two photos); v1's last tower was 84 inside / 92 outside.
- No obby bot tests, no new test tools: screenshots + spot checks (Vault/memory/no-obby-bot-tests.md).
- Bringing a part back: copy its files from archive/game-v1/src to the same place in src/, check what it requires
  (README table), add a Main.server.luau start call. Script Sync can lag: check Studio Source before Play.
