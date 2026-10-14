# Handoff: Ragdoll Troll Tower
What's live + game-wide warnings only (under ~20 lines). Each topic's status: Vault/work/<topic>.md.

## Live
- LIVE = no game code. Brice published the blank baseplate place on 2026-10-12, before any code existed.
- master = game v2 (map, tower obby, troll + coil courses, grab / throw, items, HUD + Shop, saves): not published yet.
  The scrapped v1 is in archive/game-v1/ (README) and git tag `game-v1`; parts come back when he asks.

## Watch out
- The new map is built in the place itself (Workspace.Base, a green 80 x 80 box, its rooms, pedestals, outfit
  podiums; Workspace.Lava; the Lighting), not from code: it lives only in Studio until Brice saves (Ctrl+S). Spawn: Base.SpawnLocation (its own
  bubble is turned off by code: one 5 s bubble).
- Saves: DataStore PlayerData_v1 (Studio: PlayerData_Studio_v1), key u<UserId> = { Playtime, Escapes, StarterGiven, Spins, DailyAt, Streak, Won, Trolls } since 2026-10-14
  (docs/DEVELOPER_NOTES.md "Saves"): add fields, never rename or drop them.
