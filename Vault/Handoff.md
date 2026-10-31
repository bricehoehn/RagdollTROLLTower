# Handoff: Ragdoll Troll Tower
What's live + game-wide warnings only (under ~40 lines). Each topic's status: Vault/work/<topic>.md.

## Live
- DONE (Brice, 2026-10-30: "im done making this game"): no more production work; the game stays live as is.
- LIVE = master up to 626a6c8 (Brice published 2026-10-21: "ok published"; nothing uncommitted). New live: spawn
  drop OFF (spawns stand on the pad; session-time check owed: Vault/work/code.md). Before (2d3a547, same day): the server
  keeps thrown / knocked bodies until they get up (HandBack off), every screen (the victim's too) shows every limp
  body through a smooth copy played 0.1 s behind, and the name over a flying body rides the copy. Before (b632ff3,
  same day): smooth copies of flying bodies with slides and the exact launch; throws server-flown again (SelfFly
  off). Before (f51e0bc, same day): Trolls + Cash
  HUD pair, coils / swatter / pan for Cash until death, bounty tag + pop-ups, PAYBACK marker, the Natural fall, camera
  locked while you fall, the darker warm lighting and the colours shifted two levels (the place's own state).
  Before (b4a4f58): spawn drop, death fade, far blur. What each shipped: docs/RELEASES.md. Watch: Vault/work/code.md
  "Live checks owed".
- master = game v2 (map, tower obby, troll + coil courses, grab / throw, items, HUD + Shop, saves).
  The scrapped v1 is in archive/game-v1/ (README) and git tag `game-v1`; parts come back when he asks.
- His real save, at his asks: 2026-10-16 Playtime + Trolls reset to 0 (were 48707 s / 121), then Escapes +99999.

## Watch out
- The new map is built in the place itself (Workspace.Base, a green 80 x 80 box, its rooms, pedestals, outfit
  podiums; Workspace.Lava; the Lighting), not from code: it lives only in the place (saved with each publish), not in git. Spawn: Base.SpawnLocation (its own
  bubble is turned off by code; once published, every spawn drops in limp from the top: docs/DEVELOPER_NOTES.md "Spawn drop").
- Saves: DataStore PlayerData_v1 (Studio: PlayerData_Studio_v1), key u<UserId> = { Playtime, Escapes, StarterGiven, Spins, DailyAt, Streak, Won, Trolls, Settings, Cash } (Cash = $Trolls, 2026-10-19)
  (docs/DEVELOPER_NOTES.md "Saves"): add fields, never rename or drop them.
