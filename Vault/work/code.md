# Code: roadmap step 1 (tower shell + lobby floor) done, step 2 next (2026-10-12)
Detail: docs/ROADMAP.md, docs/GAME_DESIGN.md, docs/DEVELOPER_NOTES.md

## Now
- Step 1 committed and Play-tested solo: pastel tower shell (lobby band + 20 section bands), light-blue outside,
  lobby floor with the spawn + sunburst emblem in the middle, brighter lava, open top. Lava sends you to the lobby.

## Next
- Step 2: the 20 sections up the inside walls (piece kit reworked to wall-attached pieces, white vanishing stairs).

## Waiting on Brice
- His look check of step 1; Ctrl+S in Studio (template Baseplate + SpawnLocation deleted there with his OK).

## Watch out
- Test by walking (Humanoid:MoveTo), not teleporting: teleports hid a blocked door in the first draft.
- Script Sync can lag a few seconds after file writes: check the Studio Source before starting Play.
- Stray empty folders from the first sync attempt: OneDrive\Documents\ServerScriptService and \ServerStorage.
