# Handoff: Ragdoll Troll Tower
What's live + game-wide warnings only (under ~20 lines). Each topic's status: Vault/work/<topic>.md.

## Live
- LIVE = master up to 290be20 (Brice published 2026-10-16: "published"; nothing was uncommitted then), with the
  place as it was open in Studio (map, signs, outfit podiums, Art, the solid north wall, the leaderboard's slab, the
  blue sky + haze, Crisp color grading). Nothing unpublished. Watch: the ragdoll rest freeze and the throw-lift fix
  (Vault/work/code.md).
- master = game v2 (map, tower obby, troll + coil courses, grab / throw, items, HUD + Shop, saves).
  The scrapped v1 is in archive/game-v1/ (README) and git tag `game-v1`; parts come back when he asks.
- 2026-10-14: his real save's Playtime wiped to 0 at his ask (was 15428 s; Trolls kept); backup in that chat only.

## Watch out
- The new map is built in the place itself (Workspace.Base, a green 80 x 80 box, its rooms, pedestals, outfit
  podiums; Workspace.Lava; the Lighting), not from code: it lives only in Studio until Brice saves (Ctrl+S). Spawn: Base.SpawnLocation (its own
  bubble is turned off by code: one 5 s bubble).
- Saves: DataStore PlayerData_v1 (Studio: PlayerData_Studio_v1), key u<UserId> = { Playtime, Escapes, StarterGiven, Spins, DailyAt, Streak, Won, Trolls, Settings } since 2026-10-14
  (docs/DEVELOPER_NOTES.md "Saves"): add fields, never rename or drop them.
