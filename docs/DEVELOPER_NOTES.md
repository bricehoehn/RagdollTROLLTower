# TROLL Ragdoll Tower: Developer Notes (current-state technical reference)

> Living-notes rule: any change to architecture, remotes, save data, config or tooling updates this file in the same
> change. Describe the current state only; this is not a changelog (history lives in git).

## Architecture
- Server: `src/ServerScriptService/Server`
  - `Main.server.luau`: removes the place's template Baseplate/SpawnLocation for the run, builds the map, starts
    Mechanisms and Progress.
  - `Map/`: the map is built from code at server start into `Workspace.Map` (the place file holds no map).
    `MapConfig` (every map number), `Make` (studded parts, paint, signs), `Tower` (outer walls, per-section inner
    facings, rim, name sign, empty SectionNN folders), `Lobby` (lobby floor, spawn + emblem), `Obstacles` (piece kit
    from the first draft, unused until roadmap step 2 reworks it), `MapBuilder` (lava sea, lighting, Build()).
  - `Progress.luau`: floors, checkpoints, lava (see "Player attributes").
  - `Mechanisms.luau`: vanishing tiles, sliding platforms, server network ownership of physics obstacles.
- Shared: `src/ReplicatedStorage/Shared` (empty).
- Client: `src/StarterPlayerScripts/MapClient.local.luau`: color cycling, bounce pads, floor counter + side bar.

## Map layout
- Hollow square tower (shaft 120 wide, walls 4, top at y = 680) standing in a lava sea (top y = 0). Outer walls are
  one light-blue color; inner facings (0.6 thick) are colored per band: the lobby band (y 4-36), then one pastel
  band per section (`MapConfig.sectionBottom(n)`, 32 tall, hue = floorHue(n)). White rim on top; open top.
- The lobby is the bottom floor (top y = 4) with the spawn and a dark sunburst emblem in the middle. Sections
  (roadmap step 2) will climb the inside walls around an open middle; their folders SectionNN exist, empty.
- No checkpoints inside the tower (Brice, 2026-10-12): falls land wherever they land. The lobby spawn is the floor-0
  checkpoint, so lava (outside) sends you to the lobby.
- Tags: `Paint` (client re-colors; attributes PaintHue/PaintSat/PaintVal), `Lava`, `Checkpoint` (attribute Floor;
  the lobby spawn is floor 0), `Summit`, `Vanish`, `Bounce` (attribute BounceSpeed), `Shuttle` (attribute
  ShuttleRange), `ServerOwned`. Section folders and the lobby carry a `Floor` attribute.
- `Workspace.Map` attributes for the client: Floors, PaintCycle, PaintRate.

## Player attributes (server-set, replicated)
- `Floor`: floor last stood on (raycast every 0.2 s while grounded; 0 = lobby). `Checkpoint`: raised by pads,
  lowered to the floor you stand on; lava (touch, or falling below y = 1) sends you to its pad (the lobby spawn for
  floor 0). `BestFloor`, `ReachedTop`. Respawning (reset) puts you on your checkpoint. Nothing is saved yet.

## Remotes (name, direction, what the server checks)
- None yet.

## Save data (DataStore name, key format, schema version, migrations)
- None yet.

## Config (tunable values and where they live)
- Map, colors, obstacle tuning, lava rule: `src/ServerScriptService/Server/Map/MapConfig.luau`.
- Lighting values: `MapBuilder.lighting()` (runtime; Lighting.Technology is a place setting).
