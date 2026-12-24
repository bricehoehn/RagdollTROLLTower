# Handoff: Ragdoll Troll Tower
What's live + game-wide warnings only. What is open if he returns: Vault/work/parked.md.

## Live
- DONE (Brice, 2026-10-30: "im done making this game"): no more production work; the game stays live as is.
- LIVE = master up to 626a6c8 (Brice published 2026-10-21: "ok published"). What each publish shipped: docs/RELEASES.md.
- master = game v2 (map, tower obby, troll + coil courses, grab / throw, items, HUD + Shop, saves). The scrapped v1 is
  in archive/game-v1/ (README) and git tag `game-v1`; parts come back when he asks.
- His real save, at his asks: 2026-10-16 Playtime + Trolls reset to 0 (were 48707 s / 121), then Escapes +99999.

## Watch out
- The map is built in the place itself (Workspace.Base: rooms, pedestals, outfit podiums; Workspace.Lava; Lighting),
  not from code or git. Spawn: Base.SpawnLocation (spawn drop off: docs/DEVELOPER_NOTES.md "Spawn drop").
- Saves: DataStore PlayerData_v1 (Studio: PlayerData_Studio_v1), key u<UserId> = { Playtime, Escapes, StarterGiven,
  Spins, DailyAt, Streak, Won, Trolls, Settings, Cash } (Cash = $Trolls): add fields, never rename or drop them.
