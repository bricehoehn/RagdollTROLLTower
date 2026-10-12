# TROLL Ragdoll Tower: Developer Notes (current-state technical reference)

> Living-notes rule: any change to architecture, remotes, save data, config or tooling updates this file in the same
> change. Describe the current state only; this is not a changelog (history lives in git).

## Architecture
- Server: `src/ServerScriptService/Server`
  - `Main.server.luau`: removes the place's template Baseplate/SpawnLocation for the run, builds the map, starts
    Data first (saved values become player attributes), then the map, Mechanisms, Ragdolls, Carry, Items, Store,
    Progress, Playtime, Rewards, Admin, Outfits, Leaderboards, Badges, DevTools (Studio only).
  - `Map/`: the map is built from code at server start into `Workspace.Map` (the place file holds no map).
    `MapConfig` (every map number), `Make` (studded parts, paint, signs), `Tower` (outer walls, per-section inner
    facings, rim, name sign, lava run door), `Lobby` (lobby floor, spawn + emblem, store pedestals, playtime wall,
    group reward, outfits room), `ItemModels` (part-built display models: bomb, hammer, hook, coils, gloves,
    balloons, mannequins), `Sections` (corner landings, the 10-piece wall
    kit, the section plan, the lobby warm-up stairs; `Sections.lane` / `Sections.Kinds` are reused outside),
    `SkyRoom` (floating steps + sky room), `LavaRun` (porch, legs, green pads, prize room), `Prizes` (pedestal,
    spinning carpet display, confetti, open-front room, furnish), `MapBuilder` (lava sea, lighting, Build()).
  - `Progress.luau`: floors, checkpoints, lava (see "Player attributes").
  - `Mechanisms.luau`: vanishing tiles, sliding platforms, server network ownership of physics obstacles.
  - `Playtime.luau`: leaderstats Playtime (time in this server, m:ss / h:mm:ss; lost on leave); attributes JoinedAt,
    PlaytimeBonus (skipped seconds), PlaytimeTotal (+10 every 10 s, saved).
  - `Data.luau`: saves (see "Save data"). `Store.luau`: passes / products (see "Store").
  - `Admin.luau`: Admin / Mini Admin commands (Admin attribute: the Admin pass or the creator, user 24843474;
    MiniAdmin: Mini Admin pass, commands marked Mini, one player at a time). 12 commands, each wears off by itself
    (Ragdoll, Fling, Freeze 6 s, Tiny 20 s, Spin 6 s, Disco 10 s, Giant 20 s, Rocket, Jail 12 s, Bring, Explode,
    Invisible 10 s). Cooldown 2 s (6 s on everyone). Remote AdminCommand(name, targetUserId or 0 = everyone).
  - `Outfits.luau`: dresses every Mannequin (tag, from ItemModels.mannequin) in a real outfit from the catalog's
    bestselling paid items each server start (AvatarEditorService:SearchCatalogAsync works on the server; only
    items sellable in experiences): hair, shirt, pants, one accessory. Buy: E prompt on the base or a click on the
    BUY sign -> MarketplaceService:PromptBulkPurchase (fallback: the shirt). No catalog = blank mannequins.
  - `Leaderboards.luau`: TOP THROWERS / MOST WINS boards on the lobby's south wall (OrderedDataStores Throws_v1 /
    Wins_v1, Studio_ prefix in Studio; write + read top 10 every 90 s; no access = this server's players).
  - `Badges.luau`: badge list with Ids (0 = not created) and the attribute condition for each.
  - `Rewards.luau`: playtime rewards (items on a timer, lost on leave; skip product or rewarded ad), timed carry
    poses, the group reward (Balloons, prompt on the GroupReward pedestal), the EquipPose / WatchAd remotes.
  - `Remotes.luau`: makes every remote in `ReplicatedStorage.Remotes` (`Remotes.event/func`, `Remotes.notify`).
  - `Carry.luau`: grab and carry (server-owned; see "Grab, carry, throw"). `Throw.luau`: `Throw.fly` (any funny
    flying ragdoll: throws, slaps, products) and `Throw.launch` (a throw: aim, SUPER chance, counts).
  - `Items.luau`: item ownership (`Items.give(player, name, source)`: Pass / Prize / Playtime / Group / Admin /
    Studio; attributes `Owns<Name>` on the player), tools in the Backpack after every spawn, equip effects, the
    `UseItem` remote, the obby prizes (ReachedTop -> Rainbow Carpet, ReachedRunEnd -> Golden Carpet).
    `ItemTools.luau`: builds each Tool from the lobby's part models (Map/ItemModels) at hand size; `HandFrame`
    attribute -> tool.Grip per character; the flying carpet model.
  - `DevTools.luau`: Studio-only Workspace attribute switches (dummies, dummy grabs you, ...); header lists them.
  - `Ragdolls.luau`: this game's ragdoll uses: big falls (falling faster than `GameConfig.Falls.RagdollSpeed` goes
    limp mid-air, up once at rest), lava (`Ragdolls.burn`: launched up limp with fire, then Progress puts you on
    your checkpoint), flail (flying ragdolls kick their limbs).
- Ragdoll (reusable in any game): `src/ReplicatedStorage/Ragdoll/init.luau` (API in its header). Server-owned
  while limp (every body part's network owner = server, Humanoid state Physics), so all players see the same
  fall and clients can't wriggle out. Joint-upgrade R15 rigs (this game: AnimationConstraint + BallSocket joints):
  disables every AnimationConstraint but Root and loosens the sockets' friction (Floppiness). Motor6D rigs (R15 /
  R6): makes a ball socket + no-collide per Motor6D on first use. Limbs collide while limp; HRP doesn't. Getting
  up: upright on the ground under the torso; players get their body back, NPCs get up while still server-owned
  (else Roblox hands them to a nearby client before the state change lands). Character attribute `Ragdolled`.
  Tested: player falls and lava, R6 and R15 dummies (2026-10-12).
- Shared: `Store.luau` (every pass / product: Id, fallback price, what it gives; `GroupId`). `Sounds.luau` (every
  effect sound and music track: Pro Sound Effects / APM / Roblox built-in only, all checked to load).
- Shared: `src/ReplicatedStorage/Shared/GameConfig.luau` (gameplay numbers: falls, lava, flail; grab and throw).
  `CarryPoses.luau`: the 7 carry poses in code (+ `Unlock`: Free / Pass / Playtime minutes) (weld offset + per-joint angles over time for carrier and carried).
  `Items.luau`: every item's numbers and hotbar order. `src/ReplicatedStorage/RBLX_UI`: Brice's own UI kit (Midnight
  1.0.0, copied from Documents/RBLX_UI/src; docs there: docs/API.md, DESIGN.md). A folder with `init.luau`
  syncs as one ModuleScript with children. Fix kit bugs in Documents/RBLX_UI too. Its icons and sounds load in
  this game (checked 2026-10-12).
- Client: `src/StarterPlayerScripts/Troll.local.luau`: Grab prompts (client-made ProximityPrompts on other
  characters, styled by the kit's `EnablePrompts`), the THROW / ESCAPE button with key hint and carry timer, carry
  poses (writes joint `Transform` on PreSimulation, after Roblox's animations, for every tagged character), throw
  counts above heads (BillboardGuis in PlayerGui), the aim arc while carrying (18 local neon dots on the throw's
  ballistic path, stopping where it would land), pop-ups (YEET, SUPER THROW, BONK + stars, OOF, GOTCHA, ESCAPED),
  ragdoll get-up, and code animations on top (item swings via `SwingAt`/`SwingKind`, sitting on a carpet, the
  grapple arm). `Items.local.luau`: tool use (Activated -> UseItem; grapple aims at the mouse / last touch / screen
  middle on gamepad), carpet flight (PlatformStand + LinearVelocity + AlignOrientation: move where the camera
  looks, Space / A up, Shift / L2 down), the grapple pull (LinearVelocity to `GrappleTo`), balloon float
  (VectorForce), everyone's grapple ropes (Beams). `Audio.local.luau`: effect sounds for Fx events and swings, the
  unlock chime, the shuffled music (player attribute MusicOn, set locally by the HUD's Music button).
  `Moments.local.luau`: how-to-play tips in the first minute (keys for the player's input type), a rainbow banner +
  confetti + camera kick when you reach the top or finish the lava run, a toast when someone else does.
  `Hud.local.luau` also locks phones / tablets to landscape (PlayerGui.ScreenOrientation).
  `MapClient.local.luau`: color cycling, prize spin (tag Spin), bounce pads,
  floor counter + side bar. `Hud.local.luau`: the kit app (light theme): Starter Pack (left), Admin, Animations,
  Music (right), each opening a kit window; looks only (buying shows a 'later update' toast). PC: left column
  centered at 60% height, right column at 66% just left of the side bar (clear of chat and player list at
  1080p, measured); phones: right column at the top right.

## Map layout
- Size and look from Brice's reference screenshots (2026-10-12, docs/archive/TOWER_REDO_PROMPT.md): hollow square
  tower (84 wide inside, walls 4, top at y = 520) standing in a lava sea (top y = 0). Walls are banded inside and
  out: the lobby band (y up to 36), then one band per section (`MapConfig.sectionBottom(n)`, 24 tall). White rim on
  top; open top.
- Colors: `Shared/Palette.luau` (11 pastel colors sampled from the reference; the lobby baby blue, then
  `Palette.section(n)`). Painted parts (tag `Paint`) store PaintIndex + PaintTone (walls -0.12, landings +0.3); the
  client (MapClient) moves the whole map one palette color every 90 s with a 4 s blend.
- Lighting (`MapBuilder.lighting`, runtime only): sun straight overhead (ClockTime 12, latitude 23.5) so the shaft is
  sunlit to the bottom, Brightness 1 (sunlit tops render close to their palette color); reuses the place's own
  Atmosphere and Bloom (one of each; two Atmospheres stacked a grey haze before).
- The lobby is the bottom floor (top y = 4), 84 x 84: the spawn and a dark sunburst emblem in the middle; the 6 store
  pedestals in a ring (radius 22) around it (`MapConfig.LobbyShop`: Angle on the ring, spinning item, name + R$
  price), leaving the door (south) and the way to the stairs (north-west) open, with 4 white chevrons on the floor
  pointing to the stairs; the playtime rewards (`MapConfig.PlaytimeRewards` chain, z = -35) under their board and
  title on the north wall; the like & join group balloons in the north-east corner; the outfits row on the east
  wall (8 mannequins on a low ledge, OUTFITS sign); the lava run door + both leaderboards (x +-20) on the south wall.
  Item labels: `Prizes.label` (sized in studs). A solid staircase up the west wall leads to landing 1 (south-west,
  top y 36).
- The climb (`Sections`): a 10x10 landing at every corner (landing k at `CORNERS[k]`, top = `runBottom(k)`), wall run
  k along one wall from landing k to landing k + 1: 64 long, +12, one kind of pieces. Section n = runs 2n - 1 and 2n
  (half a lap, counter-clockwise from above); the same wall is climbed again 48 higher. Pieces are spread with equal
  gaps from landing edge to landing edge (`L.spread` / `L.row`), the gap growing from `MapConfig.Gap.Easy` (4) at
  floor 1 to `Hard` (6.2, the most the jump test passes) at the top (round / tiny / zig-zag pieces x0.75-0.85), and
  stick out of the wall at most ~12. Kit
  (`Sections.Kinds`): Blocks, Tiny (small cubes), Pegs, Balls (zig-zag), Pads (floating squares, zig-zag),
  WhiteStairs (slats with gaps, tag Vanish), Truss (plank, truss climb, plank with lava strip, blocks), Hanging
  (rope platforms under wall brackets, 14 above), LavaLedge, Ice (separate slippery slabs), Beams (zig-zag),
  Conveyor (two push-back ramps, a jump between). Order: `Sections.plan(40, SEED)`, never the same kind twice in a
  row. Landing 41 (folder Top, Floor 21) is the top.
- The top: 5 floating steps (5x5, gaps) from landing 41 over the open shaft to a sky room above the middle (floor
  top y = 536, center z = -12, open toward +z); the prize (`MapConfig.SkyRoom.Prize`, a rainbow carpet Model tagged
  Spin, turned by the client) on a pedestal; the room floor is tagged Summit (sets ReachedTop).
- Lava run (`MapConfig.LavaRun`, folder LavaRun, Floor = OUTSIDE_FLOOR = -1): a 14x16 door in the south wall
  (lobby side sign "LAVA RUN", white frame outside), a porch with the invisible stage-0 spot, then legs of
  piece-kit segments (40 long, +6 each) going +z, +x, +z, each leg ending on a platform with a green pad
  (tag RunCheckpoint, attribute Stage 1-3), then the Golden Carpet room (floor tagged RunEnd).
- No checkpoints inside the tower (Brice, 2026-10-12): falls land wherever they land. The lobby spawn is the floor-0
  checkpoint, so lava (outside) sends you to the lobby.
- Tags: `Paint` (client re-colors; attributes PaintIndex/PaintTone), `Lava`, `Checkpoint` (attribute Floor;
  the lobby spawn is floor 0), `RunCheckpoint` (attribute Stage), `Summit`, `RunEnd`, `Spin` (Model), `Vanish`, `Bounce` (attribute BounceSpeed), `Shuttle` (attribute
  ShuttleRange), `ServerOwned`. Section folders and the lobby carry a `Floor` attribute.
- `Workspace.Map` attributes for the client: Floors.

## Player attributes (server-set, replicated)
- `Floor`: floor last stood on (raycast every 0.2 s while grounded; 0 = lobby, -1 = lava run). `Checkpoint`: raised
  by pads, lowered to the floor you stand on; lava (touch, or falling below y = 1) sends you to its pad (the lobby
  spawn for floor 0). On the lava run, lava sends you to `RunCheckpoint` (highest green pad touched) instead.
  `BestFloor`, `ReachedTop`, `ReachedRunEnd`. Respawning (reset) puts you on your checkpoint. Nothing is saved yet.

## Grab, carry, throw
- Characters: every player character (and Studio dummy) is tagged `TrollCharacter`; spawn gives `ProtectedUntil`
  (server time) + a ForceField for `Grab.SpawnProtection` s.
- Grab: the client fires `Grab(target)`; the server refuses unless both are alive, neither carries or is carried,
  the target isn't Thrown / protected / immune, the carrier's 1 s cooldown passed and they're within
  `Grab.ServerRange`. Then: the target's parts go Massless + collision group `Carried` (collides with nothing) +
  CanTouch off, Humanoid.PlatformStand, a `CarryWeld` (carrier HRP -> target HRP, C0 = pose offset; Hoverboard also
  raises the carrier's HipHeight); the carrier's client simulates both. 60 s later: let go ("Timeout").
- Let go (`Carry.letGo(carrier, how)`): Throw (Throw.launch), Drop (carrier went limp: target drops limp), Escape
  (target on its feet in front, carrier knocked over), Timeout, Gone. Afterwards `ImmuneUntil` = now + 3 s.
- Ownership trap (verified 2026-10-12): when the weld goes away, Roblox gives a player's body back to that player at
  the end of the frame, overriding a SetNetworkOwner(nil) made in the same frame (the thrown player froze in the
  air). Ragdoll.start re-claims on the next Heartbeat and every 0.2 s while limp; throws / drops fling again on the
  next Heartbeat.
- Throw: Ragdoll (Settle, Floppiness 0.85) + fling toward the aim (camera look from the client, else facing):
  `Throw.Speed` forward + `Throw.Up`, tumble spin; bouncy CustomPhysicalProperties and a rainbow Trail until up;
  Heartbeat checks: BONK when speed drops by `BonkDrop` in a step (max 3), knocks over characters within
  `KnockRadius` while faster than `KnockSpeed`. Player attribute `Throws` += 1.

## Items
- Hit items (Slap, Fire Slap, Ban Hammer): the nearest character in front (dot > 0.15) within Range, not carried
  or spawn-protected, gets `Throw.fly` (Power forward + Up); Fire burns 2.5 s; the hammer has a shockwave + stars.
  Coils set WalkSpeed / JumpHeight while held. Carpets: character attribute `Flying` + a carpet welded under the
  HRP; the fall ragdoll ignores flyers. Balloons: `Floating`. Being ragdolled or grabbed unequips tools.
- Tested 2026-10-12: all 10 tools given and held; slap and hammer hits (pop-ups, bonk, knock-over); coil stats;
  carpet rise and forward flight; grapple pull 38 studs to a wall; balloons jump ~24 studs at Lift 0.7 (now 0.55).

## Store
- `Shared/Store.luau` lists passes (Admin, MiniAdmin, RainbowCarpet, GoldenCarpet, GrappleHook, BanHammer,
  SpeedCoil, JumpCoil, StarterPack, Drag/Barrel/OverheadAnimation) and products (RagdollEveryone, Escape,
  SkipPlaytime, SkipAnimation). Id 0 = not created: Studio grants it free (test), live says "coming soon".
- Pedestals: `Lobby.exhibit` items with a `Store` entry get a BuyPrompt (E / X) and tag StorePedestal (attributes
  StoreKind / StoreKey); Store updates their price label from `GetProductInfo`. Live prices for clients:
  `ReplicatedStorage.Prices` attributes `Pass_<key>` / `Product_<key>`.
- Pass perks (`grantPass`, once per session, on join via UserOwnsGamePassAsync or on purchase): item (Items.give
  "Pass"), pose (OwnsPose<Name>), admin (Admin / MiniAdmin attribute), Starter Pack escapes once ever
  (StarterGiven). Attribute OwnsPass<Key>.
- Products: ProcessReceipt -> `Store.onProduct(key, fn)` handlers; the receipt id is stored in the profile (last
  60) before PurchaseGranted. Rewarded ads reward the skip products (AdService.CreateAdRewardFromDevProductId).
- Escape: out of escapes -> NeedEscape -> the client opens the Escape product; bought while carried = used at once.

## Remotes (name, direction, what the server checks)
- `Grab` (client -> server, target Model): Carry refusal() checks above; 0.15 s throttle per player.
- `Throw` (client -> server, aim Vector3?): must be carrying; aim used only if 0.5 < magnitude < 1.5 (normalized).
- `Escape` (client -> server): must be carried; spends an `Escapes`, else fires `NeedEscape` back.
- `UseItem` (client -> server, name, data?): the tool must be held and owned, not ragdolled / carried / carrying,
  per-item cooldown; Grapple data = a Vector3 within Range + 8 with line of sight.
- `Fx` (server -> all): kind ("Grab", "Throw", "SuperThrow", "Bonk", "Knock", "Escape"), character.
- `Notify` (server -> client): toast text. `NeedEscape` (server -> client): out of escapes.

## Save data (DataStore name, key format, schema version, migrations)
- DataStore `Players_v1` (Studio: `Studio_Players_v1`), key `u<UserId>`, schema Version 1: Throws, Escapes, Wins,
  RunWins, BestFloorEver, PlaytimeTotal, StarterGiven, Receipts (product purchase ids), Lock {Job, Time}.
- Live values are player attributes (Data.KEYS); Data saves them every 90 s, on leave (releases the lock) and on
  shutdown. Load = UpdateAsync that takes the lock (another server's lock younger than 600 s: wait and retry, the
  5th try steals it). A save never overwrites a profile another server locked. Load failure = play on defaults
  with NoSave (never overwrites the real save). Migrations: `migrate` fills missing keys.
- Studio without API access ("Enable Studio Access to API Services" off): plays without saves, one warning.

## Config (tunable values and where they live)
- Map, colors, obstacle tuning, lava rule: `src/ServerScriptService/Server/Map/MapConfig.luau`.
- Gameplay (falls, lava launch, flail, grab, throw): `src/ReplicatedStorage/Shared/GameConfig.luau`. Ragdoll
  joint looseness: `Ragdoll.Settings`.
- Lighting values: `MapBuilder.lighting()` (runtime; Lighting.Technology is a place setting).
