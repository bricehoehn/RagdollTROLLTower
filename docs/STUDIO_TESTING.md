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
- 2-player checks (grab, throw, how ragdolls look to others): Studio MCP is single-client; give Brice exact steps for
  Test tab > Clients and Servers > 2 Players > Start.
- (add each reusable test recipe here; scripts in tools/studio/)
