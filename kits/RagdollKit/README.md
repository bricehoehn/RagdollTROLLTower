# Ragdoll Kit

The ragdoll physics from Ragdoll Troll Tower, taken out on 2026-10-14 from the version that went live (master d295385).
It has no grab, carry, throw, lava or troll code: only the ragdoll itself.

## What you get
- **Real ragdolls.** Any character (players and NPCs, R15 or R6) goes limp with ball-socket joints. The server owns
  the physics, so exploiters can't fling themselves or anyone else.
- **Big falls ragdoll you mid-air.** This happens once you've dropped 40 studs below your highest point while
  falling fast. Your own game spots the moment and the server checks it, so there's no mid-air pause.
- **Scared flailing.** A limp body flying through the air windmills its arms, kicks its legs and throws its head
  back. Once it slows down it goes fully limp again.
- **Getting up.**
  - From 2 seconds after going limp, once the body has come to rest, you can press jump (Space / tap jump / A).
  - If you never jump, you stand up by yourself 10 seconds after going limp.
  - NPCs get up by themselves as soon as they've rested.
- **A smooth stand-up on every screen.** The body rises from how it lay over half a second instead of popping
  upright.
- **A smooth camera while limp.** It follows a smoothed point, so the server's network steps don't shake the view.
  It also never dips under the floor when you land.
- **No jiggle at rest.** Once a thrown body has landed and nearly stopped, it goes back to its own player, so it lies
  still on their screen instead of jiggling in network steps.
- **Safe deaths.** A limp body that loses its head, torso or root part (falling out of the world) dies and respawns
  normally.

## Files (Script Sync names: `X.luau` ModuleScript, `X.server.luau` Script, `X.local.luau` LocalScript)
| File | Goes to | What it is |
|---|---|---|
| `src/ReplicatedStorage/Ragdoll/init.luau` | ReplicatedStorage > **Ragdoll** (ModuleScript) | The physics: start / stop / fling / getting up / who simulates the body / the camera |
| `src/ReplicatedStorage/Ragdoll/Config.luau` | inside Ragdoll: **Config** (ModuleScript) | The kit's numbers (falls, knocks, flailing, stand-up) |
| `src/ReplicatedStorage/Ragdoll/Flail.luau` | inside Ragdoll: **Flail** (ModuleScript) | The scared flailing |
| `src/ServerScriptService/RagdollServer.server.luau` | ServerScriptService > **RagdollServer** (Script) | Big-fall ragdolls and flailing for bodies the server simulates |
| `src/StarterPlayerScripts/RagdollClient.local.luau` | StarterPlayer > StarterPlayerScripts > **RagdollClient** (LocalScript) | Get-up on jump, camera, your own fall detection and flailing, the smooth stand-up |

## Install
**A game on Script Sync (the vault's new-game setup):**
1. Copy this kit's `src/` folders into the game's `src/` at the same paths.
2. Script Sync loads them.
3. Play-test (see Test below).

**A game without Script Sync:**
1. Make the five scripts in Studio with the names and places above (Config and Flail go *inside* the Ragdoll
   ModuleScript).
2. Paste in each file's contents.

You don't need anything else: no remotes, folders or packages. The kit makes its two RemoteEvents (Ragdoll.GetUp and
Ragdoll.FallRagdoll) itself.

## Using it in your game (server)
```lua
local Ragdoll = require(game.ReplicatedStorage.Ragdoll)
local Config = require(game.ReplicatedStorage.Ragdoll.Config)

-- a knock, hit or throw: limp until rested, then up on jump (or by itself after 10 s)
Ragdoll.start(character, Config.Knock)
-- send it flying (studs/s) with a tumble (rad/s); right after a weld or joint change, fling again on the next Heartbeat
Ragdoll.fling(character, direction.Unit * 60 + Vector3.new(0, 45, 0), Random.new():NextUnitVector() * 8)

Ragdoll.start(character, { Duration = 3 })   -- limp exactly 3 s, then up
Ragdoll.start(character)                       -- limp until you call Ragdoll.stop(character)
Ragdoll.stop(character)                        -- stand up now (upright on the ground under the body)
Ragdoll.isRagdolled(character)                 -- also works on clients
Ragdoll.Changed:Connect(function(character, on) end)
```
`Ragdoll.start` options:
- `Settle = true`, `MinTime`, `MaxTime`: limp at least MinTime, then up once the body rests; ready by MaxTime even if
  it never rests.
- `Duration = n`: limp exactly n seconds, then up.
- `Floppiness = 0..1`: how loose the joints are.
- `Owner = player`: that player's own game simulates the limp body (use it only for their own fall).

Calling `start` again on a body that's already limp (a second hit) restarts its timers and hands it to the server.

## Attributes
**Set by the kit:**
- `Ragdolled`: on the character while limp. The character also gets the tag `Ragdolled`.
- `CanGetUp`: on the character once a player may jump up. Read it to show your own "Press Space to get up" hint.
- `RagdollSelf`: on the character while its own player simulates the limp body.

**Set by your game, as needed:**
- `NoFallRagdoll = true` on the character: big falls don't ragdoll it (while carried, flying, on a grapple...).
- A Tool with `SafeFall = true` in hand: the same while it's held.
- `NoFlail = true` on the character: a limp body stays still instead of flailing (held in someone's arms, say).
- `NoStandBlend = true` on the character: it skips the smooth stand-up (if your own animation takes over at once).

## Tuning
- **`Ragdoll.Settings`** (top of `init.luau`):
  - Floppiness 0.6
  - SettleSpeed 4 / SettleHold 0.5 (when a body counts as resting)
  - JumpToGetUp true
  - AutoGetUp 10 (nil = only by jumping)
  - HandBack true / HandBackBelow 2 / HandBackGround 3.5
- **`Config.Falls`:** RagdollHeight 40, FallingSpeed 40, MinTime 1.5, MaxTime 7, StandBlend 0.5.
- **`Config.Knock`:** MinTime 1.5, MaxTime 9, Floppiness 0.85.
- **`Config.Flail`:** Speed 9, Torque 2000, Response 50, MinSpeed 18, RelaxSpeed 10, Spin 12.

These are the live Troll Tower's values.

## Test (a fresh place)
1. **A big fall:** Play, climb or teleport 60+ studs up and step off. You go limp mid-air with your limbs flailing.
2. **Getting up by jumping:** press Space once you've rested, from 2 s after landing.
3. **Getting up by itself:** don't press anything, and you stand up 10 s after going limp.
4. **A knock:** in the command bar while in Play (Server), run
   `local R = require(game.ReplicatedStorage.Ragdoll); local c = game.Players:GetPlayers()[1].Character; R.start(c, require(game.ReplicatedStorage.Ragdoll.Config).Knock); R.fling(c, Vector3.new(0, 60, 40))`.

## What was tested
- **In the Troll Tower (live):** everything here runs there unchanged. The core module's code is identical; only its
  comments changed.
- **In this kit:**
  - Flail lost its link to the game's carry poses (the same angle maths, inlined).
  - The fall and stand-up code lost the game's own attributes (Carried, Flying, Balloons, GrapplePull, the carry
    poses). NoFallRagdoll, NoFlail and NoStandBlend replace them.
- **Checked:** the four changed files (Config, Flail, RagdollServer, RagdollClient) compile in Studio; the core is the
  live game's code.
- **Not run yet:** the kit in a fresh place. Run the Test list in the new game once it's installed.
