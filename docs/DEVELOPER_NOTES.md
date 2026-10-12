# TROLL Ragdoll Tower: Developer Notes (current-state technical reference)

> Living-notes rule: any change to architecture, remotes, save data, config or tooling updates this file in the same
> change. Describe the current state only; this is not a changelog (history lives in git).

## State (2026-10-12)
- No game code. Brice scrapped game v1 (the whole game + map) to start over and bring parts back one at a time.
  Everything is in `archive/game-v1/` (README: each part, its files, what it needs; v1's full code map:
  `archive/game-v1/docs/DEVELOPER_NOTES.md`) and in git tag `game-v1`.
- `src/ReplicatedStorage/RBLX_UI`: Brice's UI kit (ModuleScripts only; nothing uses it until a HUD comes back).
- The place: Workspace holds only Terrain (with Clouds) and the Camera: no baseplate or spawn (Brice OK'd removing
  the template ones for v1), so Play drops you into the void until a map exists. Lighting keeps the values v1 set
  (sun overhead, ClockTime 12); its Atmosphere and Bloom are the template's.
- Saves: v1 never published, so no player data exists.
