# Handoff: Ragdoll Troll Tower
What's live + game-wide warnings only (under ~40 lines). Each topic's status: Vault/work/<topic>.md.

## Live
- LIVE = master up to b4a4f58 (Brice published 2026-10-20: "publsihed"; nothing uncommitted). New live: spawn drop
  (limp from the top, invisible bubble until up + 2 s), death fade, far blur + its setting, $Trolls bar top centre,
  "Lifetime Trolls" column. Before (356e191): PC UI 25% bigger, $Trolls (Escapes for 30, Shop balance, split Escape
  buttons), 20 Escapes product, head-first throws. Watch: Vault/work/code.md "Live checks owed".
- master = game v2 (map, tower obby, troll + coil courses, grab / throw, items, HUD + Shop, saves).
  The scrapped v1 is in archive/game-v1/ (README) and git tag `game-v1`; parts come back when he asks.
- His real save, at his asks: 2026-10-16 Playtime + Trolls reset to 0 (were 48707 s / 121), then Escapes +99999.

## Watch out
- The new map is built in the place itself (Workspace.Base, a green 80 x 80 box, its rooms, pedestals, outfit
  podiums; Workspace.Lava; the Lighting), not from code: it lives only in Studio until Brice saves (Ctrl+S). Spawn: Base.SpawnLocation (its own
  bubble is turned off by code; once published, every spawn drops in limp from the top: docs/DEVELOPER_NOTES.md "Spawn drop").
- Saves: DataStore PlayerData_v1 (Studio: PlayerData_Studio_v1), key u<UserId> = { Playtime, Escapes, StarterGiven, Spins, DailyAt, Streak, Won, Trolls, Settings, Cash } (Cash = $Trolls, 2026-10-19)
  (docs/DEVELOPER_NOTES.md "Saves"): add fields, never rename or drop them.
