# Game v1 (archived 2026-10-12)

The whole first version of TROLL Ragdoll Tower, as it was when Brice scrapped it to start over ("we will bring back
aspects later like ragdoll, grab etc."). Built overnight 2026-10-12 + the tower redo from his reference photos;
tested in Studio, never published. Nothing in this folder runs: Script Sync only loads `src/`.

Also in git: tag `game-v1` (`git checkout game-v1 -- <path>` restores any file exactly as it was).

## What's here
- `src/`: every game script, in the same folders as in the game (`ReplicatedStorage/`, `ServerScriptService/Server/`,
  `StarterPlayerScripts/`). The RBLX_UI kit (Brice's) was not scrapped: it is still in the real `src/`.
- `docs/DEVELOPER_NOTES.md`: the full code map (how every part works, remotes, save data, tags, config numbers).
  `docs/GAME_DESIGN.md`, `ROADMAP.md`, `LAUNCH_CHECKLIST.md`, `STUDIO_TESTING.md`: v1's design, build order, launch
  steps (passes / products / badges tables) and Studio test recipes (Dev switches).
- `marketing/STORE_TEXT.md`, `tools/studio/` (photo spots, climb bot): made for v1's map.

## The parts, and what each needs (bring back = copy these into the same place under `src/`, then start it from a
## Main.server.luau like v1's `Server/Main.server.luau`)
| Part | Files | Needs |
|---|---|---|
| Ragdoll (reusable, any game) | `ReplicatedStorage/Ragdoll/init.luau` | nothing; the client calls `Ragdoll.startClient()` once (v1: Troll.local) |
| Falls / lava ragdoll, flailing | `Server/Ragdolls.luau` | Ragdoll, Shared/GameConfig, Remotes |
| Grab + carry (7 poses) + escape | `Server/Carry.luau`, `Shared/CarryPoses.luau`, client `Troll.local.luau` | Ragdoll, Throw, Remotes, GameConfig, Data (escapes) |
| Throw + funny extras (spin, trail, bonk, knock-over, SUPER) | `Server/Throw.luau` (+ Troll.local pop-ups, aim arc) | Ragdoll, Remotes, GameConfig |
| Remotes (all RemoteEvents made up front) | `Server/Remotes.luau` | nothing |
| Items: slaps, Ban Hammer, coils, grapple, carpets, balloons | `Shared/Items.luau`, `Server/Items.luau`, `Server/ItemTools.luau`, client `Items.local.luau` | Throw, Map/ItemModels (tool models), Remotes |
| Saves (session lock, Studio-only store, receipts) | `Server/Data.luau` | nothing |
| Store: passes, products, receipts, pedestals | `Shared/Store.luau`, `Server/Store.luau` | Data, Items, Remotes |
| Playtime rewards, timed poses, skips, rewarded ads | `Server/Playtime.luau`, `Server/Rewards.luau`, client `Rewards.local.luau` | Store, Items, CarryPoses |
| HUD (Starter Pack, Admin, Animations, Music, THROW button) | client `Hud.local.luau` (+ Troll.local) | RBLX_UI kit, Store, CarryPoses |
| Admin / Mini Admin commands | `Server/Admin.luau` | Ragdoll, Throw, Store |
| Outfits shop (live catalog on mannequins) | `Server/Outfits.luau` | mannequin models (Map/ItemModels) |
| Leaderboards, badges | `Server/Leaderboards.luau`, `Server/Badges.luau` | Data |
| Sounds + music | `Shared/Sounds.luau`, client `Audio.local.luau` | Remotes (Fx) |
| Tips, celebrations | client `Moments.local.luau` | Progress attributes |
| Map: tower, lobby, obby kit, sky room, lava run | `Server/Map/*`, `Shared/Palette.luau`, client `MapClient.local.luau`, `Server/Mechanisms.luau`, `Server/Progress.luau` | each other |
| Studio test switches (dummies, grab/throw tests) | `Server/DevTools.luau` | Carry, Items |

Start order in v1 (`Server/Main.server.luau`): Data first, then map, mechanisms, ragdolls, carry, items, store,
progress, playtime, rewards, admin, outfits, leaderboards, badges, DevTools (Studio only).
