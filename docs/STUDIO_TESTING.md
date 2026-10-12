# Studio testing (TROLL Ragdoll Tower)

How agents test changes in this place: setup, Dev switches, recipes. Generic Studio / Script Sync / MCP know-how
(clicking GUI, require, screenshots, LibMP, backup scripts): the studio-testing skill.

## Setup
- Code on `master` in this folder. Script Sync mirrors `src/` into the open place. Place edits (non-script) need
  Brice's Ctrl+S; Brice publishes.
- `list_roblox_studios`, pick placeId 100576538975404. Never touch other open places.
- Script Sync roots: ServerScriptService, ReplicatedStorage, ReplicatedFirst -> `src/<same name>`;
  StarterPlayer > StarterPlayerScripts -> `src/StarterPlayerScripts`. Studio setting "Resume conflicted sync on place
  open" = "Always keep local version".
- Validate: no validator; Play-test changes.

## Dev switches (Studio-gated, cleared after every test)
- None yet.

## Test profiles and Brice's test data
- Disposable profiles: none yet (no save data).
- Backup keys for the skill's save_backup / save_restore scripts: none yet (no save data).

## Recipes
- Map preview without Play (Edit): clone `ServerScriptService.Server.Map` into ServerStorage, `require(clone.MapBuilder)
  .Build()`, screen_capture with camera_position / look_at_position, then destroy `Workspace.Map` and the clone
  (never leave a built map in the place: the server builds its own). Edit shows the place's default lighting and
  the template Baseplate covers the lava; Play shows the real look.
- Play screenshots: bind a RenderStep at `Enum.RenderPriority.Last.Value + 100` that sets the camera CFrame, capture,
  unbind. Server probes: teleport with `char:PivotTo(workspace.Map.FloorNN.Checkpoint.CFrame + Vector3.new(0, 3, 0))`,
  read the player's Floor / Checkpoint attributes.
- 2-player checks (grab, throw, how ragdolls look to others): Studio MCP is single-client; give Brice exact steps for
  Test tab > Clients and Servers > 2 Players > Start.
- (add each reusable test recipe here; scripts in tools/studio/)
