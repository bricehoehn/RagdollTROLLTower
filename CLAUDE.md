# TROLL Ragdoll Tower: project rules

Troll tower obby with ragdoll physics: climb a tower of trap floors while other players grab you and throw you off;
every hit, throw and fall is a full ragdoll, and you land on whatever floor you fall to. Phone, PC and console. Not live
yet: the published place is still a blank baseplate.
How-to-work rules, memory rules and Roblox know-how come from the master vault (Documents/GameVault/rules). This file is
TROLL Ragdoll Tower only.

## Hard rules
- Copy the trend, never the games: no names, art, floor designs, code or assets taken from other troll towers.
- Grab, throw and ragdoll are server-owned: clients only request; the server checks range, cooldown and the target's
  state, so exploiters can't grab or fling people.
- Every action works on touch, keyboard/mouse and gamepad.
- Code only when Brice asks in the current request. Changes go on `master`, reach Studio through Script Sync, get
  Play-tested on a disposable profile, then get committed. Brice publishes.

## Where things are
- The real game is the published place: placeId 100576538975404, universe 10770502464. Local `.rbxl` files are backups.
- Code: `src/` <-> Studio via Script Sync (roots + setting in docs/STUDIO_TESTING.md).
- Validate: no validator; Play-test changes.
- Art: Roblox parts + Creator Store items; no Blender for now.

## Read before...
| Task | Read first |
|---|---|
| Any code change | docs/DEVELOPER_NOTES.md: the living code map. Update it in place (replace stale lines) when code changes |
| Testing in Studio | studio-testing skill + docs/STUDIO_TESTING.md |
| Gameplay (tower, grab and throw, falling, ragdoll) | docs/GAME_DESIGN.md |
| Marketing (thumbnails, icon, badges, store text) | marketing/ |
| Roadmap (build order, store plan) | docs/ROADMAP.md |
| Ideas for later | docs/TODO.md |
| Launching (Brice's steps: passes, products, badges, publish) | docs/LAUNCH_CHECKLIST.md |

docs/archive/ holds old handoffs and one-off prompts: frozen history. Open one only when pointed there.

## Current state
@Vault/Handoff.md
