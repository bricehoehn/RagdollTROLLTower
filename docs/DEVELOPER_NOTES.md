# TROLL Ragdoll Tower: Developer Notes (current-state technical reference)

> Living-notes rule: any change to architecture, remotes, save data, config or tooling updates this file in the same
> change. Describe the current state only; this is not a changelog (history lives in git).

## Architecture
- Server: `src/ServerScriptService/Server`
  - `Main.server.luau`: removes the place's template Baseplate/SpawnLocation for the run, builds the map, starts
    Mechanisms and Progress.
  - `Map/`: the map is built from code at server start into `Workspace.Map` (the place file holds no map).
    `MapConfig` (every map number), `Make` (studded parts, paint, signs), `Obstacles` (11 leg kinds + the leg
    plan), `Tower` (wall bands, floors, ledges, summit), `Lobby` (lobby rooms + lava run), `MapBuilder` (lava
    sea, lighting, Build()).
  - `Progress.luau`: floors, checkpoints, lava (see "Player attributes").
  - `Mechanisms.luau`: vanishing tiles, sliding platforms, server network ownership of physics obstacles.
- Shared: `src/ReplicatedStorage/Shared` (empty).
- Client: `src/StarterPlayerScripts/MapClient.local.luau`: color cycling, bounce pads, floor counter + side bar.

## Map layout
- Hollow square tower (shaft 176 wide, walls 4) over a lava sea (top y = 0, also the shaft's bottom). Floor n's
  landing (checkpoint pad + "FLOOR n" sign) sits on wall `MapConfig.side(n)` (S, E, N, W, repeating) at
  `floorY(n)` = 8 + 32(n - 1). Leg A runs from the landing to the center hub (+16), leg B from the hub to the next
  landing (+16). Legs sit 7 studs to either side of an arm's middle line so A and B on one arm never overlap.
  Two ledges per floor fill the shaft corners (clear of the legs). Floor 21 = summit: landing, steps, crown.
- Lobby (spawn hall, shop / playtime / outfits rooms, all empty) south of the tower; the lava run (floor 0) leads
  from its door to the tower door on the south wall at floor 1.
- Tags: `Paint` (client re-colors; attributes PaintHue/PaintSat/PaintVal), `Lava`, `Checkpoint` (attribute Floor;
  the lava run's invisible RunStart is floor 0), `Summit`, `Vanish`, `Bounce` (attribute BounceSpeed),
  `Shuttle` (attribute ShuttleRange), `ServerOwned`. Every floor folder has a `Floor` attribute; the lobby has none.
- `Workspace.Map` attributes for the client: Floors, PaintCycle, PaintRate.

## Player attributes (server-set, replicated)
- `Floor`: floor last stood on (raycast every 0.2 s while grounded). `Checkpoint`: raised by pads, lowered to the
  floor you stand on; lava (touch, or falling below y = 1) sends you to its pad. `BestFloor`, `ReachedTop`.
- Respawning (reset) puts you on your checkpoint. Nothing is saved yet.

## Remotes (name, direction, what the server checks)
- None yet.

## Save data (DataStore name, key format, schema version, migrations)
- None yet.

## Config (tunable values and where they live)
- Map, colors, obstacle tuning, lava rule: `src/ServerScriptService/Server/Map/MapConfig.luau`.
- Lighting values: `MapBuilder.lighting()` (runtime; Lighting.Technology is a place setting).
