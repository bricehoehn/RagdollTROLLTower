# Ragdoll Troll Tower: project rules

Troll tower obby with ragdoll physics: climb a tower of trap floors while other players grab you and throw you off;
every hit, throw and fall is a full ragdoll, and you land on whatever floor you fall to. Phone, PC and console. LIVE
(what's live: Vault/Handoff.md).
Core loop: climb the tower -> get grabbed and thrown off (or throw others) -> ragdoll down -> climb again, higher.
How-to-work rules, memory rules and Roblox know-how come from the master vault (Documents/GameVault/rules). This file is
Ragdoll Troll Tower only.

## Hard rules
- Copy the trend, never the games: no names, art, floor designs, code or assets taken from other troll towers.
- Grab, throw and ragdoll are server-owned: clients only request; the server checks range, cooldown and the target's
  state, so exploiters can't grab or fling people. Exceptions, each OK'd by Brice: while you're limp from your own fall
  your own client may simulate your body (2026-10-13: no mid-air pause); a body another player knocks or drops stays
  server-owned until it has landed and all but stopped, then goes back to its own player (2026-10-13: "give your limp
  body back to your own game ... do this"; Ragdoll Settings.HandBack; off since 2026-10-21, "sure do it": the server
  keeps it until you get up, every screen shows a smooth copy); thrown, your own game flies your body from the
  launch the server picked (2026-10-21, "sure"; GameConfig.Throw.SelfFly, OFF since the same day: the bodies he threw
  looked worse; smooth on-screen copies instead, GameConfig.Smooth): the server still decides every throw, and a
  self-flown body knocks people only on a path a throw could take.
- Every action works on touch, keyboard/mouse and gamepad.
- Building (Brice, 2026-10-12, "a rule to follow making this game"): walls and floors are 1 stud thick. Walls stand
  alongside a floor's edge, outside it, never on top: keep the floor its full size, put each wall's inner face on the
  floor's edge and start the wall 1 stud lower (the floor's thickness), tops unchanged. Every room, box and tower
  level: all its walls go around the outside of its floor. Never shrink a floor or cut tiles to fit a wall: every checker
  tile is a whole 4x4 (sizes in multiples of 4). Walkways and raised platforms read as whole tiles edge to edge:
  no wall-top strips or cut tiles beside them (a platform's side walls go under its top's edge); a walkway that
  leads through a wall carries on through it on the same tile grid. Under a checker roof, a thin plain wall-color ceiling sheet (the
  checker shows only on top). Every ground and everything you walk on is a
  checkerboard of 4x4-stud tiles in two shades of its color (slightly lighter / slightly darker, like his reference
  photo: v1 base uses the color lerped 8% to white / 7% to black); walls stay one plain color.
- Code only when Brice asks in the current request. Changes go on `master`, reach Studio through Script Sync, get
  Play-tested on a disposable profile, then get committed. Brice publishes.

## Where things are
- The real game is the published place: placeId 100576538975404, universe 10770502464. Local `.rbxl` files are backups.
- Code: `src/` <-> Studio via Script Sync (roots + setting in docs/STUDIO_TESTING.md).
- Validate: no validator; Play-test changes.
- Art: Roblox parts + Creator Store items, and Blender models built by script (tools/blender, docs/BLENDER.md).

## Read before...
| Task | Read first |
|---|---|
| Any code change | roblox-code + roblox-gotchas skills + docs/DEVELOPER_NOTES.md: the index of the living code map; read only the docs/dev/ page for your area, and update that page in place (replace stale lines) when code changes |
| Testing in Studio | studio-testing skill + docs/STUDIO_TESTING.md |
| Gameplay (tower, grab and throw, falling, ragdoll) | docs/GAME_DESIGN.md |
| Blender models | blender skill + docs/BLENDER.md (this game's card) |
| Marketing (thumbnails, icon, badges, store text) | thumbnails-ads skill + marketing/ |
| Any screen, button, HUD or tutorial | roblox-building skill + memory studded-buttons + docs/UI_PICKS.md (Brice's picks) |
| Roadmap (build order, store plan) | docs/ROADMAP.md |
| What an older publish shipped (history; live checks owed: Vault/work/archive/code.md) | docs/RELEASES.md |
| Ideas for later, new features | game-design skill + docs/TODO.md |
| Sounds and music (options, Brice's picks) | docs/SOUNDS.md |
| Daily Rewards wheel, Admin panel | built (Vault/work/archive/ui.md); the old work order: docs/archive/DAILY_WHEEL_PROMPT_2026-10-14.md |
| Bringing back a part of the scrapped v1 (ragdoll, grab, throw, items, store, HUD...) | archive/game-v1/README.md |

docs/archive/ holds old handoffs and one-off prompts: frozen history. Open one only when pointed there.
archive/game-v1/ holds the scrapped first version (code + its docs): Script Sync never loads it.

## Current state
@Vault/Handoff.md
