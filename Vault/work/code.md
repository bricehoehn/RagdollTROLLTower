# Code: v2 map built in Studio: lobby, rooms, 10-level rainbow tower obby (2026-10-12)
Detail: docs/DEVELOPER_NOTES.md "State" (every part's size and place), CLAUDE.md building rules,
archive/game-v1/README.md (v1's parts to bring back)

## Now
- v1 scrapped and saved (archive/game-v1/, tag game-v1). v2 is built by hand-run Studio scripts into the place
  (Brice saves with Ctrl+S): Workspace.Base (80 x 80 lobby, checker floor, spawn, see-through south wall, doorways:
  exit + outfit room north, playtime room + group room east, cutout west with 3 platforms, moving floor arrows),
  Level02..10 wall rings (rainbow pastels), sky + lighting matched to his references (sun fixed at 3 pm).
- Tower obby (Workspace.Obby, tools/studio/build_tower_obby.luau): one lap per level, kill strips + vanishing
  white stairs (Server/Obby.server.luau). Checked: no overlaps, vanish + kill work in Play. Not walked end to end.

## Next
- Brice's reactions to the obby (kinds, difficulty, spacing); the top (a sky room / prize above TopLanding at 320);
  the outside obby beyond the cutout; then which v1 parts come back (ragdoll, grab, throw...).

## Waiting on Brice
- Ctrl+S in Studio (everything above lives only in the open place until saved).

## Watch out
- Project hard rule: own floors / code; colors and sizes from his reference photos are fine.
- Building rules in CLAUDE.md (1-stud walls / floors, walls outside floors, whole 4x4 checker tiles everywhere you
  walk). Re-run the obby builder to change the obby (it rebuilds Workspace.Obby from scratch).
- No obby bot tests, no new test tools: screenshots + spot checks (Vault/memory/no-obby-bot-tests.md).
