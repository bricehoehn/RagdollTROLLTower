# TROLL Ragdoll Tower: Developer Notes (current-state technical reference)

> Living-notes rule: any change to architecture, remotes, save data, config or tooling updates this file in the same
> change. Describe the current state only; this is not a changelog (history lives in git).

## State (2026-10-12)
- No game code. Brice scrapped game v1 (the whole game + map) to start over and bring parts back one at a time.
  Everything is in `archive/game-v1/` (README: each part, its files, what it needs; v1's full code map:
  `archive/game-v1/docs/DEVELOPER_NOTES.md`) and in git tag `game-v1`.
- `src/ReplicatedStorage/RBLX_UI`: Brice's UI kit (ModuleScripts only; nothing uses it until a HUD comes back).
- The place (built in Studio, not from code: Brice saves it with Ctrl+S): Workspace.Base (Model), Brice's new base:
  a box 80 x 80 outside, walls 32 high and 1 thick (78 x 78 inside), no roof, pastel green (155, 228, 170), studs on
  every face, anchored. Floor (folder): 400 tiles 4 x 1 x 4, top at y = 0, checkerboard of the green lerped 8% to
  white / 7% to black (CLAUDE.md building rule). The south wall (+z) is see-through like the
  reference's: WallSouth is looks only (Transparency 0.5, CanCollide / CanQuery / CanTouch off, so the camera's
  zoom-in check ignores it) and WallSouthBlocker, a fully invisible part in the same spot, keeps players in (the
  camera never zooms in for fully invisible parts). Base.SpawnLocation: 16 x 16 at the center, Roblox's default
  spawn star decal (rbxasset://textures/SpawnLocation.png) on top; the part is invisible and non-colliding with its
  top 0.01 above the tiles, so players stand on the checker tiles under it (no lip). Neutral, default 10 s
  ForceField.
- Workspace.Level02 ... Level10 (Models): 9 wall rings stacked on the base (level k from y 32(k-1) to 32k, top at
  y = 320), same walls as the base (80 x 80, 1 thick, see-through south side + invisible blocker), no floors (open
  shaft). Colors: a rainbow fade from the base green, same saturation / brightness, hue +36 degrees per level:
  aqua (155,228,214), sky blue (155,198,228), blue (155,155,228), violet (199,155,228), pink (228,155,213),
  rose (228,155,169), peach (228,185,155), yellow (228,228,155), lime (184,228,155). Lighting keeps the values v1 set
  (sun overhead, ClockTime 12); its Atmosphere and Bloom are the template's.
- Saves: v1 never published, so no player data exists.
