# Ragdoll Troll Tower code map: The place: obby, courses, arena, lava, levels, spawn, lighting, leaderboard, saves

One page of DEVELOPER_NOTES.md (the index: DEVELOPER_NOTES.md next to dev/). Keep it current: replace stale text instead of appending history.

## The place, lighting, leaderboard, saves

- `src/ServerScriptService/Server/Obby.server.luau`: tag Kill (glowing white strips) takes GameConfig.Obby.StripDamage
  (35%) of a player's full health per touch, once per StripEvery (1 s) per body (character attribute StripHitAt;
  TakeDamage, so a spawn bubble blocks it; Brice, 2026-10-13: 33%, not 100; 35 so three quick touches kill: tested
  65 -> 31 -> 0, at 34 the third left 1); tag
  Vanish (white stairs) fades out fully 0.35 s after a player touches it, can't be stood on for 3 s, comes back.
- Workspace.TrollCourse (Brice, 2026-10-13, the trend from his reference's outside course, our own layout; then "turn
  and go straight", the boulder down a ramp, small green studded pads, studded balls, "roughly triple the length";
  built by tools/studio/build_troll_course.luau in Edit, rebuilds from scratch; 390 parts): from the west cutout's
  landing 3 hop tiles west to a Corner landing (x -92..-80, z -32..-20), then north (f = studs north of z
  -32, w = east of x -92, the course w 0..12), turning east at PlankBridge (below), sky blue whole 4 x 4 checker tiles (all 2 thick; the
  platforms were 4 until Brice had their bottoms shaved, 2026-10-13): Blocks (3), BoulderRamp (a 12 x 12 foot, a ramp 12 wide climbing 20 over 48: 13 tiles along the slope on a
  WedgePart body, a 12 x 12 top with the Boulder pad; BoulderDrop = the spot 12 below the top, its up = the ramp's,
  Roll south), Pads (5), Bubbles (4 studded balls, tag TrollPop group Bubbles; a 12 x 12 with the Pop pad), StripLane
  (4 steps, a Kill strip each), Zigzag, TrussClimb (a 4-deep, 12-high truss block), Swings (Brice: "swinging parts ... bars suspending
  them": a peg, then 3 boards of six 4 x 4 tiles (8 deep, the path's 12 wide; Brice, 2026-10-17, the funnel lost half here
  with 4-deep boards) on two 16-stud ropes, 2.25 apart at rest, under a frame of 4 posts on the
  platforms either side, 2 edge beams and a bar over each; each board's Model tagged Swing, attributes Pivot / Axis /
  Phase, StreamingMode Atomic: `StarterPlayerScripts/Swings.local.luau` swings them on each client by server time in
  PreSimulation, boards level, velocity set so riders are carried; GameConfig.Swings Period 4, Angle 7 (~2 studs each way); the server's
  copy hangs still), PlankBridge (6 white
  planks 4 deep with 3-stud gaps, Brice: "spread these out"; tag TrollPop group Planks; the Pop pad after), Tiny (6), Balls (5 studded), BigBlocks (4, up 2 each),
  WhiteStairs (4, tag Vanish), EndBox (the top room's size, floor top y 71, x 156..184, z -412..-384, walls outside
  the floor, open west, ceiling sheet). The turn (Brice, 2026-10-13: "L shaped like shown"): PlankBridge's first
  platform (center -86, -398) is the corner; PlankBridge through EndBox are built north, then turned a quarter about
  it to run east. 372 studs north, then 264 east. No floor under it yet (Brice: later).
  Workspace.Shop.PoorCarpetPedestal in the box's middle (170, 71, -398), facing west.
  `Server/TrollButtons.server.luau`: Models tagged TrollButton (a thin dark studded Frame, a 2.8 x 2.8 studded Cap you
  step on; attributes Effect, Target): green, a step by a living player (not limp or held) presses it: the cap turns
  red and sinks 0.15 for TrollButtons.Cooldown 10 s, its sign (BillboardGui Sign) says "<name> trolled! n", then
  green / STEP ON ME. Boulder: an 11-across studded ball from 60 above Target (a pulsing red circle on the ramp
  marks the spot), each body it touches: Trolls.blame on the presser, TakeDamage(MaxHealth x BoulderDamage 0.5),
  then Throw.fly away (Fx Hit "CRUSHED!"); on landing it's pushed along Roll at 22 and rolls down; gone after 9 s.
  Pop: every TrollPop part of group Target vanishes (no collide, invisible, a sparkle burst) for PopTime 3 s; whoever
  stands on one is blamed on the presser. Tested in Play: the boulder landed on the ramp, rolled down it and hit the
  noob climbing it 1.5 s after the press (100 -> 50), then rolled off the start; the pad turned red, green again
  after 10 s; the plank pop: gone at once, back after 3 s; the earlier course's bubble pop dropped the noob (my
  Trolls went up). Not tested: a full run by a player (no obby bot tests), two players.
- Workspace.Arena (Brice, 2026-10-13, drawn: "a gladiator arena ... a circle ... small enough where 2-3-4 people can
  fight on it and throw someone off"; tools/studio/build_arena.luau, rebuilds from scratch): a green Walkway (the
  exit path's shades, 1 thick, x 20..36) from the coil course's start (z -96) north to a round floor centered (28, 0,
  -196), 72 across (36 first, then Brice: "x2 as large"; a full throw flies ~49): a red Ring cylinder, a thin green
  disc 64 across (the walkway's darker green; sand first, Brice: "kinda ugly"), studded on top by a Texture (round parts
  show no stud surfaces: image 7447638591 from Creator Store decal 7447638611, 1 stud a tile, tinted the part's color) and a red center Mark sitting in its top (none shares the ring's bottom face: it flickered); no rail; a stone arch with ARENA where the walkway meets it (the walkway's last row 0.01 lower, under the
  ring). Fighting = the normal grab / throw. Not tested with players.
- Workspace.Base.FloorSigns (Brice, 2026-10-14, circled on a screenshot: "a gui/ui thingy that shows the poor mans
  magic carpet on the ground with a red arrow pointing outside to the left. same with the coils to the right";
  tools/studio/build_floor_signs.luau, rebuilds from scratch): two see-through parts lying on the floor, each with a
  top SurfaceGui: the free item's own 3D model (ServerStorage.Art copy in a ViewportFrame, rolled 90 so it stands upright
  for someone looking the arrow's way) and a red arrow with a dark outline (Creator Store decal 16704091830, image
  16704091749, see-through; 8 dark copies make the outline) pointing at the way there. Both 10 x 7 on the lobby floor
  just north of the spawn (Brice, same day, boxes drawn on a screenshot: "make them smaller and be in this placement";
  first 9 x 11 on the west steps' landing and 9 x 14 at (14, 0, -18); then moved again by his circles):
  CarpetSign at (-34, 8, -30) on the west steps' top landing, pointing west out the wall's opening onto the troll
  course (its end has the Poor Man's Carpet), CoilsSign at (28, 0, -31) just in front of the north-east doorway,
  pointing through it onto the coil course (free coils at its end). The picture's camera backs off just far enough that
  every corner of the items' box stays inside its frame (FILL 0.9; a fixed distance cut the coils off at both sides).
  MagicCarpetSign (14 x 9, (0, 0, -14), just north of the spawn: Brice, 2026-10-15, "move this here so more see it";
  it was at (0, 0, 17), south of it; Brice, 2026-10-14: "make the magic carpet say UP with bold
  lines just as thick as the ones on the arrows"): the Magic Carpet and "UP" (it's free at the top of the tower) in red
  Fredoka One Bold with 8 dark copies as far out as the arrows' outline; reads from the south looking north (Toward
  east, Roll 0). Its SurfaceGui is 20 px a stud (spec.PX): scaled text stops at 100 px, 2.5 studs at 40 (a UIScale
  doesn't get past it). FloorSigns is ModelStreamingMode Persistent: with streaming, one coil hadn't arrived when the
  client copied the sign and only the other showed. A ViewportFrame draws nothing in a SurfaceGui left on its part (measured: the arrow showed, the item didn't)
  and cameras don't replicate: `StarterPlayerScripts/FloorSigns.local.luau` copies each sign's SurfaceGui into your
  PlayerGui adorned to the part (the item draws there), turns the part's own off, and makes each picture's camera from
  its attributes CameraCFrame / CameraFOV. Built in the place: lives in Studio until Brice saves.
- Workspace.Lava (Brice, 2026-10-14: "do lava", over toxic slime / clouds / soft ground; tools/studio/build_lava.luau,
  rebuilds from scratch): 9 parts LavaSea (2048 x 4 x 2048, the largest allowed; a 3 x 3 grid centred (44, -156),
  ~3000 studs out), top at y = -51: 50 studs under the base, the course starts and the arena (flush under them first,
  then Brice: "drop the lava like 50 studs down"), so a fall into it ragdolls you on the way down before it burns;
  Fabric (40, 20, 15; rough: SmoothPlastic showed a white sun glare, Brice: "remove the shine off lava") under a Top Texture, image 81966121622783 (70 studs a picture), tag Lava. The picture
  (tools/lava_texture.py): Brice's pick, Creator Store decal 17893658813 (dark rock, glowing cracks), whose edges didn't
  match (straight lines) and looked uniform ("twist and turn them randomly"): 3 x 3 pieces of it turned 0-315 in 45s or
  flipped, blended along wavy edges, wrapping seamlessly; uploaded with his OK. Plain Neon glared the whole screen white
  (Bloom): never Neon. `StarterPlayerScripts/Lava.local.luau` drifts the textures (GameConfig.Lava.Drift 0.6 studs/s, a
  third of that sideways). Touch (Server/Obby.server.luau, tag Lava) -> Ragdolls.burn: limp, flung up (Lava.Launch 75)
  with Fire + Smoke on the torso and the "HOT HOT HOT!" pop-up, then Health = 0 after Lava.Time 1.3 s while still limp
  (a spawn bubble doesn't save you; a death a throw caused counts as a Troll), back in the lobby after RespawnTime 3 s.
  A carried body doesn't burn (its carrier burns first and drops it). Anything that used to fall to -500 lands in it.
  Tested in Play: dropped at the base's edge -> limp at 0.6 s, on fire at 0.8 s, dead at 2.1 s lying on the lava's
  surface (only the invisible root falls on through), respawned in the lobby; the texture drifts. Not tested: a thrown
  player's death counting as a Troll (needs 2 players), carpet / grapple over it.
- Workspace.CoilCourse (Brice, 2026-10-13, drawn: "another line of obbys" the other way, not ending too close, "2
  troll buttons ... be creative, something different", the free coils at the end; built by
  tools/studio/build_coil_course.luau in Edit, rebuilds from scratch; 256 parts; light purple, agent's pick): off the
  end of Base.ExitPath (z -84) east along z -96..-84 (e = east of x 36, s = south of z -96): Start (16 x 12, x 20..36,
  top 0), 3 hop tiles (the last off to the side so a body the reversed belt throws off misses it), Treadmill (Model
  Conveyor, tag Belt: 10 x 3 dark tiles named Belt, x 64..104, top 4, and Arrows, a ChevronPath part facing east;
  BeltEnd with the Belt pad), Tiny (6), Balls (4), Corner (center 206, -90, top 8), then north (built east, turned a
  quarter about the corner like the troll course): Sweep (Model Sweeper, tag Sweeper: a 28 x 28 floor at top 10
  centered (206, -114), a Hub post 2 x 6 x 2, a red Bar 28 x 1.6 x 1.6 1.2 above the floor, non-colliding; SweepEnd
  with the Sweeper pad), Pads (3), WhiteStairs (4, Vanish), EndBox (28 x 28, floor top 23, x 192..220, z -208..-236,
  open south) with the two free coils. Server/TrollButtons: Belt (Speed attribute on the model and Arrows, tiles'
  velocity set on the server too; trolled: -BeltTroll 50 for 3 s, everyone over it blamed) and Sweeper (server-side
  hit check every Heartbeat over the angle swept since the last frame, both halves, body within 1.3 studs, root less
  than 5 above the floor = not jumped over; Throw.fly along the bar's way + a bit outward, "SWEPT!", blamed on the
  presser only while trolled; one hit a second per body). Chevrons.local reads Speed every frame (below 0: arrows run
  and point backward). Tested in Play: the belt carried me 12 studs in 2 s; its pad flipped it to -50 and swept me off
  its start in 0.6 s, back to 6 after 3 s, sign "trolled!"; the bar knocked me limp 2.9 s after I stood in its way,
  1.1 studs from the bar my screen drew; the sweeper pad: rate 5 for 6 s, then 1.05. Not tested: two players (who
  gets blamed), a full run.
- Workspace.Obby (built by tools/studio/build_tower_obby.luau, run in Edit; it rebuilds from scratch): Level01..10,
  one lap per level counter-clockwise from the NW corner (level 1, the lobby band: from a start block in the SW
  corner over the doorways: S, E, N), 12 x 12 corner landings (tiles 2 thick), 56-stud wall runs of pieces up to 12
  out from the wall, each run climbing 8 (level 1: 2 -> 10 -> 24 -> 32); TopLanding at y = 320 (the walls' top).
  Obby.Top: a spiral of 4 x 4 steps (2 thick, facing the axis) from the top landing: one step off its south edge,
  then 9 steps 1.25 turns around (-26, -10), radius 8, +2.5 each (324 -> 344), ending 2 west of the TopRoom's open
  side, plus one step beside it in front of the doorway's middle (-18, top 344, 0); TopRoom: 28 x 28 floor (x / z
  -14..14, top y = 346) and roof (top 367) of whole tiles, walls N / S / E outside the floor from 345 to 367 (N / S
  end flush with the open edge at x = -14: no lip), open to the west, plain ceiling sheet, two ConfettiThrowers (1 x 1 x 2 aqua nozzles in the doorway's top corners; 7 ParticleEmitters on the Tip attachment,
  one color apiece, 1 a second each, falling to about the floor's level then fading; white square image
  rbxassetid://241685484 from Creator Store decal 241685485); color = level 2's aqua (the one after green).
  Piece colors: the level's wall color (saturation x1.5, value x0.93), checker shades lerped 10% white / 6% black.
  Kinds: Blocks, Pads, Tiny, Pegs, Balls, WhiteStairs (Vanish), KillLane (Kill strips), Truss (plank, truss climb,
  plank), Ledges (8 x 8 slabs against the wall; Brice: no bars or ropes), Zigzag; gaps grow with the level. Each level's
  runs and kinds: the PLAN table in the builder. Tested: built (1068 parts, every level ends at the next band),
  stair vanish and kill strip in Play; not walked through end to end.
- The place (built in Studio, not from code: Brice saves it with Ctrl+S): Workspace.Base (Model), Brice's new base:
  floor 80 x 80 (x / z -40..40), walls 1 thick alongside it (x / z +-40..41: 82 x 82 outside) from y = -1 (beside
  the floor) to 32, no roof, studs on every face, anchored; colors: see Level02 below. Base.Floor: 400 whole checker
  tiles (4 x 1 x 4, top y = 0), the two shades = the wall green lerped 8% to white / 7% to black (then every pastel in Base, the Level walls, the
  Obby, the arena walkway and the coil course's green start tiles (not its purple hop tiles) went one pieceColor step darker, Brice 2026-10-13: "darken the
  pastels a little", walls / floors now the pieces' old colors), on the 4-stud grid
  from x / z = -40 (whole tiles only: CLAUDE.md building rule). The north wall (z -41..-40, solid since 2026-10-15)
  has two doorways, 20 high, measured from the inner corners: from the east, 4 studs of wall, the exit (x
  20..36, 16 wide), 4 studs of wall, the outfit opening (x -16..16, 32 wide, centered), then 24 studs of wall (5
  parts named WallNorth). Base.OutfitRoom: floor 32 x 44 (x -16..16, z -84..-40, the base grid, so it runs on
  through the doorway), side walls x +-16..17 and a back wall at z -85..-84 alongside it from y = -1, roof 32 x 44
  (top y = 21, its own grid from the tower's outer face z = -41 to -85, resting on the back wall); inside height 20
  = the opening; 44 deep, not Brice's 46 (46 would need a cut tile row). OutfitRoom.ResetPillar (tag OutfitReset): a 4 x 12 x 4 studded
  pillar in the room's middle (0, -62) with a red studded RESET button on each face; click / tap it or E / ButtonX
  (Server/Outfits reset: back to your own look). Base.PlaytimeRoom: through a doorway in
  the east wall (4 studs from the north corner, z -36..-16, 20 wide, 20 high; WallEast is 3 parts), floor 80 deep x
  20 wide (x 40..120, base grid), side walls z -37..-36 and -16..-15 and a back wall at x 120..121 alongside it from
  y = -1, roof 80 x 20 (top y = 21, own grid from the tower's outer face x = 41, resting on the back wall).
  Brice (2026-10-13): 4 rooms of 20 (x 40-60 / 60-80 / 80-100 / 100-120), a pedestal in each middle, see-through walls
  at the entrance and between the rooms: PlaytimeRoom.Walls.Wall1-4 at x 40.5 (in the lobby wall's doorway, like the
  group door), 60, 80, 100; each a Glass (the group door's glass) + a Blocker (invisible, collides, tag PlaytimeWall,
  attribute Step 1-4). They open by playtime this visit (GameConfig.Playtime.Unlocks 300 / 600 / 900 / 1200 s):
  `Server/Playtime.server.luau` sets player attribute JoinedAt (server time) on join and makes the player list's
  leaderstats Playtime (a StringValue HH:MM:SS of all-time playtime: saved PlaytimeBefore + this visit, updated every
  second; Brice, 2026-10-13: "8:58:12"; 2026-10-14: "ALL playtime should count not just session", the walls stay per
  visit (his pick); tested: DevPlaytime 8h58m -> 8:58:09). The FIRST column (a BoolValue IsPrimary inside it since
  2026-10-17: made first alone, live still showed Trolls first and ranked by it; Roblox docs: IsPrimary wins) since 2026-10-16 (Brice: "should list
  them by playtime not by trolls"): Roblox's list ranks by it, a number as a number, text letter by letter
  (CoreScripts PlayerList PlayerKeys), so the hours are always two digits ("08:58:12" above "10:02:33" would be wrong
  unpadded: '9' > '1'); good to 99:59:59. The wall leaderboard shows it without the leading 0. Then leaderstats
  Trolls (IntValue; Brice, 2026-10-14: "ADD A TROLL COUNT(KILLS)"): every death Trolls.luau has ever credited you with
  (saved: Saves.luau field Trolls, "trolls are remembered between all visits"; dying doesn't reset it).
  Its name, the header players see, is GameConfig.Trolls.Column = "Lifetime Trolls" (Brice, 2026-10-20: so nobody
  takes it for the Cash balance); every lookup reads that. The wall board's tab and header say LIFETIME TROLLS;
  its store / view key stays "Trolls", and so does the save field.
  Cash (Brice, 2026-10-19 as "$Trolls"; 2026-10-20: "just have trolls and cash and each troll is 100 cash"): player
  attribute Cash, saved as field Cash (added like Escapes; everyone starts at 0), counted in Troll units; players see
  dollars: Shared/Money (unit x GameConfig.Trolls.CashValue 100, commas: 30 = "$3,000"). Trolls.luau pays it with each
  Troll, server only: 1, or the victim's bounty (their Trolls if 5+, at most GameConfig.Trolls.BountyMax 5 = $500;
  Brice: "a bounty should be 500 no more"), + CashPayback 1 for trolling whoever last trolled you within 60 s; nuke
  kills count; then remote Trolled tells the troller's HUD (the pop). Anti-farm, never shown: no Cash with fewer than 3 players in the
  server or for a non-player victim (Brice, 2026-10-19, after his live test: "less strict"; the same-victim 180 s and
  AFK 60 s checks are still in Trolls.luau, off at GameConfig CashSameVictim / CashAfk = 0). Saves.isLoaded(player) gates spending. Tested
  solo with the noob: DevCashAnyone on = +1, saved; off = 0 while the list still counts. Not tested: 3 players,
  bounty, payback, AFK (need real players).
  Bounty + payback on screen (step 3, 2026-10-21; Brice's picks: the tag in dollars, the payback marker only the victim
  sees), all only while Cash pays (3+ players; Studio: DevCashAnyone), never saying why: Trolls.luau sets player
  attribute Bounty (units, 0 = none; recomputed on Trolls change, join / leave, DevCashAnyone) -> Troll.local's gold
  BountyTag "BOUNTY $500" where the ADMIN tag sat (3.75 studs; ADMIN moves up to 4.65 while it shows). Pop-ups to
  everyone: "X has a $500 bounty!" (yours: "You have a $500 bounty on your head!") when it starts; "X claimed Y's $500
  bounty!" (green) when a player trolls them and gets paid. Getting trolled: "X trolled you! Troll them back for
  +$100" + remote Payback(by, untilServerTime) -> a red PAYBACK / "+$100  42s" BillboardGui (190 x 72 px, seen
  through walls, any distance, follows their respawns) over them on your screen only, gone at the window's end, when
  you claim it ("Payback! +$100"), or when they leave (Payback(nil)). Tested 2026-10-21 Studio: solo = no Bounty;
  DevCashAnyone + Trolls 5 = $500 tag + pop-up; death = 0; the marker on the noob (fired by hand) counts down and
  clears; a noob kill still pays with no errors. Not tested (needs 3 real players): the claim and payback pop-ups. 2026-10-20: DevPlayerGrab the noob + kill it (DevCashAnyone) = +1 Troll,
  $4,300 -> $4,400, the pop and count-up seen. In Studio the test noob / dummies always pay (Trolls cashFor: victim in
  workspace.DevDummies), burn in the lava (Ragdolls.burnDummy, Obby lava) and die when they fall below y -60
  (DevTools keepNoob), so a Troll works solo (Brice, 2026-10-20: "killing the noob should give me money"); tested: lava
  and fall each +1 Troll, +$100.
  Spending (step 2, 2026-10-19): Escapes, GameConfig.Trolls.EscapeCash 30. Remote Escape("Cash")
  (Server/Carry): held with a saved Escape = that one first; else needs Saves.isLoaded and Cash >= 30, then Cash -30,
  Escapes +1, used at once if held (else "Bought an Escape for $3,000!"); short = "Need $X more" (the same message
  again replaces the one showing: Troll.local). The Shop (Shared/StoreUI):
  your Cash centred over the cards (see below); the Escape card's button split into two halves the same size, R$
  (green) | $3,000 (gold, grey when short). Held (Troll.local): with saved Escapes one ESCAPE (n) button; with
  none two 270 x 104 buttons side by side, ESCAPE / R$ 8 (red) | ESCAPE / $3,000 (gold, grey when short), two lines
  each. Product Escape20 "20 Escapes" (Id 3720190551, R$ 80 = half of 20 x 8; ShopItems Escapes = 20, saved with its
  receipt; card x20 ESCAPES). Tested: shop screenshot, held buttons screenshot, 35 -> 5 and out, 5 = still held.
  Items until death for Cash (Brice, 2026-10-21, his prices): GameConfig.Trolls.CashItems SpeedCoil 10 / JumpCoil 10 /
  FlySwatter 20 / FryingPan 30 ($1,000 / $1,000 / $2,000 / $3,000). Remote CashBuy(key) (Server/Shop): refuses if you
  own the pass (Owns<key>), aren't loaded / alive, or already hold that tool ("You already have the X"); short = "Need
  $X more"; else Cash - cost, ItemTake(free, stow) = the tool in your hotbar until you die, "X until death: in your
  hotbar!". Shop card: R$ | "$1,000 / UNTIL DEATH" halves; once you own the pass for good, one OWNED button (rebuilt
  on Owns<key>). The Shop's top line: StudUI.Icons.Cash (36 px) + outlined white "$1,500" (26 px, sized by
  TextService), the pair centred. Tested 2026-10-21 Studio: buy $1,500 -> $500 + coil in backpack, second press
  "already have", pan "Need $2,500 more", death = coil gone, Owns set = one OWNED. Not tested: phones (the two-line
  cash button is small), 2 players. Analytics: custom event "Cash buy" (detail = the item key) + a journey step
  (Analytics.cashBought; 2026-10-21; tested: FlySwatter logged).
  Which way the
  list sorts text (highest first, like numbers) is read from the code's number sort, not seen with 2 players yet. Tested: the column shows first; a real kill adding 1 not tested (execute_luau's require is its
  own copy of Trolls.luau). `Shared/Playtime.luau` says
  which walls are open for a player (by time, or skipped: player attribute PlaytimeSkipped = the last wall opened
  early; both set only by the server, both gone when you leave); `StarterPlayerScripts/Playtime.local.luau` (every
  0.2 s) opens each open wall on your own screen (glass LocalTransparencyModifier 1, blocker CanCollide off) and puts
  a sign on the next closed wall (every closed wall further in shows only its item and its own countdown, small, at
  its top: FarItem / FarTime; Brice, 2026-10-14: "all have their own timers"): "Time Left to Unlock:", the
  room's item name (its pedestal's Item), m:ss, and when the room has an item (Brice, 2026-10-13, his reference's
  buttons) an orange Robux-icon "16" button and a green "WATCH AD" button (chunky and studded: rows of round studs
  on a rounded face over a darker lip it sinks onto when pressed; Brice: "the buttons i want studded"). The sign is a SurfaceGui in PlayerGui on the
  wall's Blocker (Face Left: the side you come from; the blocker fills the glass's space and a click's ray hits it,
  never the glass, so a gui on the glass got no clicks). Prompts at the wall do the same for keys and gamepads: F /
  ButtonY = R$, E / ButtonX = ad. R$ = remote PlaytimeSkip -> ShopUse "PlaytimeSkip" (ShopItems Kind Product, Id 0:
  a free test in Studio, "coming soon" live); WATCH AD = remote WatchAd -> AdService:ShowRewardedVideoAdAsync with a
  reward made from that same product (CreateAdRewardFromDevProductId), granted by Roblox through Shop's
  ProcessReceipt. The ad button shows only when AdService:GetAdAvailabilityNowAsync(RewardedVideo) says IsAvailable
  (asked near the wall, every 30 s at most, again after an ad; never in Studio or while the product Id is 0). The
  server sells a skip only for the next closed wall whose room has an item; a grant opens the next closed wall.
  Ads need (Roblox, read 2026-10-13): Brice 13+, ID-verified, 2-step on; the game public, ~2,000+ unique visitors a
  month, questionnaire done; Creator Hub > Monetization > Ads > Settings: Rewarded Video "Serving enabled" with this
  product as the reward. Rooms (Brice, 2026-10-14): 1 the fly swatter, 2 the jump coil, 3 the frying pan (the speed
  coil until 2026-10-15: "this should replace one of the coils"; Frying Pan above), 4 the Rusty
  Grapple (ShopItems RustyGrapple; Items ITEMS.RustyGrapple: Range 70 (50 at first), Cooldown 5 as Tool attributes that both
  Items.local and Items.server read before GameConfig.Grapple's; the 5 s only after a catch (a wall or a player), a miss
  waits GameConfig.Grapple.Cooldown (Brice, 2026-10-14: "if it misses u can click it as many times as you regularly
  would"; both sides keep lastWait from the last shot's kind; tested: catch, refused at 1.7 / 3.4 s, fired at 5.1 s,
  then misses fired every 1.4 s, server accepted each); model ServerStorage.Art.RustyGrapple = the grapple
  hook recolored rust brown, CorrodedMetal; PlaytimePedestal2-4 Item = PlaytimeJumpCoil / PlaytimeFryingPan /
  PlaytimeRustyGrapple). Tested in Play: room 4 refused before it opened; with DevPlaytime 1300 each room gave its
  item; the rusty grapple fired, refused 1.5 s later, fired again 6 s after. Room items: ShopItems Kind Playtime (Step, Gives): Take checks the wall on the server (a
  body carried or thrown past a closed wall can't take it; Brice) and hands the Gives item (ItemTake with free =
  true): until you die, taken again while the wall's open. Tested in Play: the sign read Fly Swatter 4:44 with R$ 16
  (no ad in Studio); an early Take gave nothing; a click on R$ opened wall 1 (no grab swing) and wall 2 showed only
  its time (empty room); F at the wall did the same; Take put the swatter in hand, again: still one; died: gone,
  wall still open, Take again: in hand; DevPlaytime 600: walls 1-2 open, wall 3 counting. Not tested: the ad (Studio
  can't), a real purchase, the server refusing a skip for an empty room (code only: the client hides the button).
  Base.GroupRoom (the reference's group-reward nook): the next east doorway, 4 studs of wall after the playtime one
  (z -12..8, 20 wide, 20 high; WallEast is now 5 parts), floor 20 x 20 (x 40..60), walls around it from y = -1, roof
  20 x 20 (top y = 21) on the back wall. The cutout (the way out to a future outside obby, like the reference's lava
  one): in the west wall beside the walkway, 4 studs from the north corner (z -36..-16), 20 wide, from the walkway's
  top (y = 8) to y = 28, under a 4-stud green band up to the base's top at 32 (Brice: "top needs 4 stud high green
  top"; WallWest is 4 parts: the wall under it stops at y = 7, under the walkway's tiles). Base.CutoutLanding: 12 x 20
  whole tiles outside it (x -52..-40, top y = 8), so the walkway runs straight on through the opening.
  Base.Platforms: 3 platforms up the west wall to it (x -40..-28), solid 4 x 4 columns standing on the lobby floor in
  level 1's obby piece colors (checker on top and sides, like the obby's blocks; the CutoutLanding tiles too):
  Platform1 12 x 12 top at y = 4 (z 4..16), Platform2 12 x 12 at y = 6 (z -12..0), Platform3 a 12 x 24 walkway at
  y = 8 (z -40..-16, level with the cutout's bottom); 4-stud gaps between them. Platform3.ChevronPath (invisible, tag ChevronPath,
  attributes Speed 5 / Spacing 6, read live): moving arrows along the walkway, made by StarterPlayerScripts/Chevrons.local.luau
  (white chevron image rbxassetid://705372919, from Creator Store decal 705372923; arrows glide toward the path's
  front and fade in / out; any part tagged ChevronPath gets them). All three rooms have a "Ceiling": a 0.05-thick plain wall-color sheet just under the roof (non-colliding, non-queryable), so
  inside the ceiling is plain like the reference while the roof's top keeps the checker. Base.ExitPath: 4 x 11 whole tiles out of
  the exit (x 20..36, z -84..-40); a 3-stud gap of open air between it and the room's side wall (filling it needs
  3-wide tiles). The north wall (-z, its 5 parts WallNorth around the
  doorways) is solid (Brice, 2026-10-15: "make the first level wall not see thru", with the Trolls board; it was
  see-through, T 0.5 with no collide / query / touch, since 2026-10-13; the levels' north walls above still are). The
  WallNorthBlockers from then (invisible, colliding, in the same spots) are still there, harmless. WallSouth is solid.
  Base.TrollsBoard: the leaderboard's part (a dark slab 26 x 18 x 0.4, its face at z -39.5: invisible, the
  see-through wall behind drew over the SurfaceGui from some angles) at x 0, y 33.5..51.5, on Level02's see-through wall: halfway between the level 1 obby pieces under it and the level 2 ones
  over it; tools/studio/build_trolls_board.luau, which also made the wall solid). Base.SpawnLocation: 16 x 16 at the center, Roblox's default
  spawn star decal (rbxasset://textures/SpawnLocation.png) on top; the part is invisible and non-colliding with its
  top 0.01 above the tiles, so players stand on the checker tiles under it (no lip). Neutral, default 10 s
  ForceField.
- Workspace.Level02 ... Level10 (Models): 9 wall rings stacked on the base (level k from y 32(k-1) to 32k, top at
  y = 320), same walls as the base (82 x 82 outside, 80 x 80 inside, 1 thick), but the see-through side is the north
  one (WallNorth T 0.5, no collide / query / touch, + WallNorthBlocker, invisible) and the south one is solid (Brice,
  2026-10-13: "make this wall solid, and make the other wall the see thru one, EXCEPT the bottom one", then "the
  complete other side, 180 degrees"; the lobby keeps its see-through south side), no floors (open
  shaft). Colors: a rainbow fade, HSV saturation 0.3, value 0.96, hue +36 degrees per level from the base sky blue
  (Brice, 2026-10-21: "shift all colors down twice", set in the place; until then base green ... lime, the two at the
  top now): base sky blue (171,215,245), blue (172,171,245), violet (216,171,245), pink (245,171,230), rose
  (245,171,186), peach (245,201,171), yellow (244,245,171), lime (200,245,171), green (171,245,186), aqua (171,245,231)
  at Level10; the lobby-green parts of Arena / CoilCourse went sky blue with the base.
- Spawn drop: OFF since 2026-10-21 (GameConfig.Spawn.Drop = false; Brice: "disable spawn drop", average session time
  fell ~6.6 -> 4.7 min the day it went live; suspected, same publish had the death fade, far blur, $Trolls bar): spawns
  stand on the SpawnLocation with Grab.SpawnProtection 5 s (invisible SpawnBubble); blur + death fade unchanged.
  Tested in Play: respawn at y 3, bubble 5 s, no errors. With Drop = true (Brice, 2026-10-20: "when people spawn,
  they fall from the top, and ragdoll down ... protection from
  dmg/grabs until they stand up from the ragdoll, and then give them like 2 seconds"): Carry onCharacter -> dropIn
  pivots every player's new body to GameConfig.Spawn.DropHeight 338 (just under Obby.Top.TopRoom.Floor, y 345) over
  Base.SpawnLocation, up to Spread 8 studs off the middle (random), and Ragdoll.start's it like a fall (Owner = the
  player: their game simulates it, Falls.MinTime / MaxTime). protectSpawn: ForceField "SpawnBubble" (Visible = false: protects but isn't drawn; Brice, 2026-10-20: "dont wanna see the ugly blue") + ProtectedUntil
  while limp, then SafeAfterUp 2 s after standing; SafeMax 15 s at most; no limp within 3 s (or a dummy) =
  Grab.SpawnProtection 5 s. StarterPlayerScripts/SpawnBlur.local: a BlurEffect "SpawnBlur" in the camera, Size 40,
  held 0.25 s, cleared over 1 s (Spawn.Blur / BlurHold / BlurFade). Death fade (same script, Brice 2026-10-20: "a
  seamless fade in and out"): gui DeathFade (DisplayOrder 100, a black Frame) goes black over Spawn.FadeOut 0.7 s,
  starting RespawnTime (3) - 0.8 s after Died; every new body starts black and fades in over FadeIn 0.8 s. Tested:
  killed my character -> black from 2.2 s, fully black 3.0 s, new body 3.3 s, clear by 4.0 s. Tested in Studio (my own respawns): limp at y 338,
  landed ~2 s later, bubble on while limp, up at MaxTime 7 s (nobody pressed jump) -> bubble gone 2 s later; blur
  ~40 -> 0 in the first ~1.25 s of the fall. Not tested: someone trying to grab a dropping / limp spawner (2 players).
- Lighting + sky (set in the place, matched to Brice's reference screenshots, 2026-10-12): the sun fixed at 3 pm
  (ClockTime 15, latitude 15; nothing changes it, so it never gets dark), Brightness 1.6, GlobalShadows off (no cast
  shadows: roofed rooms are as evenly bright inside as the reference's), Ambient (133,133,140) (indoor light),
  OutdoorAmbient (148,148,156) (shady side) (Brice, 2026-10-21: "a lil darker", picked "B" + "a little" warmth; were
  1.4 / (170,170,176) / (190,190,196)), EnvironmentDiffuse 0.2 / Specular
  0.6. Lighting.DepthOfField (Brice, 2026-10-20, picked "medium" from before / after shots): Enabled, FarIntensity
  0.35, FocusDistance 0, InFocusRadius 100, NearIntensity 0: sharp within ~100 studs, the far courses and horizon go
  soft (0.2 barely shows, 0.5 too strong). Sky (Brice, 2026-10-15: the map "isnt vibrant enough", the sky not the lighting; "realistic and good looking
  clouds nice and deep blue", picked A of 9 Creator Store skies): deep blue with realistic cumulus, low clouds round
  the horizon, clear overhead. Faces Bk 591058823, Dn 591059876, Ft 591058104, Lf 591057861, Rt 591057625, Up
  591059642, set on the place's own Sky (only the textures copied from model 79778158338852: it hid a Script
  "qPerfectionWeld", never put in the game; Brice: "make sure there is no backdoor scripts"; a scan after found only
  the game's own scripts). Before it (2026-10-14, with the lava: "put some warmness in the sky", Creator Store sky
  119081206335349): a peach-orange sunset, faces Bk 458016711, Dn 458016826, Ft 458016532, Lf 458016655, Rt
  458016782, Up 458016792 (that model hid a Script "PoseTexture" + ModuleScript inside, deleted unrun, like sky
  84935935568052's). Tried first: 253030058 "real sky" (his "wow do this"), but only one side is lit, the rest nearly
  black ("half the sky is way too dark"). Check all six faces of a sky before using it (a sheet of Lf/Ft/Rt/Bk/Up).
  Terrain Clouds off (Enabled false; were cover 0.68 / density 0.45: white 3D clouds drawn over the sky picture, Brice:
  "the clouds are straight white"). Atmosphere Density 0.2, Offset 0, Color (195, 215, 240), Decay (110, 145, 200)
  (light blue to match the blue sky, Brice 2026-10-15; with the sunset (255, 185, 140) / (230, 130, 90)), Glare 0,
  Haze 0: the lava fades into the distance; any Haze tinted the sky itself. ColorCorrection
  saturation 0.5 / contrast 0.28 / brightness -0.08 / tint (255,245,230) warm, Bloom 0.1 / 24 / 1.6 (lighting B + warmth,
  2026-10-21; before: "Crisp", Brice's pick of 3, 2026-10-15: saturation 0.45 / contrast 0.25 / brightness -0.02 / tint
  white, Bloom 0.15 (were 0.25 / 0.1 / tint (235,243,255), Bloom 0.5: the
  blue tint balanced the sunset; the strong glow made the floors milky), SunRays 0.06 / 0.5. Before the lava: the
  classic sky (rbxasset://textures/sky/sky512_*.tex, blue below the horizon, like the reference), Atmosphere Density 0.
- Leaderboard (Brice, 2026-10-15: "a leaderboard to show everyones trolls" from every server, top 25, scrollable,
  your own place / playtime / trolls fixed at its bottom, him hidden; then ranked "on playtime not troll count, but
  still display troll count", usernames "not nickname", then "be able to lsit it top down by both trolls and time"):
  `Server/TrollsBoard.server.luau`, two OrderedDataStores, key u<UserId>, one read gives both columns: PlaytimeBoard_v1
  (Studio PlaytimeBoard_Studio_v1), Playtime seconds x 1e7 + Trolls, everyone who played; TrollsBoard_v1 (Studio
  TrollsBoard_Studio_v1), Trolls x 1e8 + Playtime, everyone with a troll (it was the board's only list for its first
  hour live). Posted to both (UpdateAsync, keeps the higher: both only go up) every Board.WriteEvery 60 s, on leaving
  and at close, once both saves have loaded (player attributes TrollsLoaded, set by Saves, and PlaytimeBefore);
  GameConfig.Board.Hidden (Brice) never posted or shown. Everyone who played before it was posted once (2026-10-15,
  run on the live stores from a Studio Play server; from Edit every write hung after ~300): the playtime list from
  the saves (tools/studio/backfill_board.luau, which now posts both; it only reads saves), 824; the Trolls list from
  the playtime list, 359. Each list's top 5 pages of 100 are read every 120 s; every 10 s this server's players are
  merged in live and each top Board.Shown 100 published (ReplicatedStorage attributes BoardPlaytime / BoardTrolls, JSON u / n
  username / t / p), each player's places in attributes BoardRankPlaytime / BoardRankTrolls ("12", "500+" below the
  pages read; nil = none). `StarterPlayerScripts/TrollsBoard.local.luau` draws it from PlayerGui on Base.TrollsBoard
  (a SurfaceGui takes scrolls and clicks only from there): red studded TOP TROLLS, tabs PLAYTIME (blue) / TROLLS
  (orange), the other one dimmed, PLAYTIME first, each player's own pick; header (the sorted column lit), 25 rows
  (rank in gold / silver / bronze for the top 3, headshot rbxthumb AvatarHeadShot, username; Trolls, Playtime
  H:MM:SS; 100 rows, 25 until 2026-10-16: Brice "top 100"), players in this server live from their player list columns; your row fixed under the list on a green
  plate (your place on the shown list, "-" when not on it). Left alone 6 s the list steps down a row every 1.25 s + its 0.6 s glide (2.5 until 2026-10-16); at
  the end it goes to the top of the other tab (gamepads can't point at it). Tested in Studio with seeded entries
  (removed after): 25 rows, sorted, his entry hidden, his row "-", auto-scroll, usernames; a real post (Brice
  un-hidden once: #1 live, leaving posted his total); both lists sorted right, a real click on TROLLS switched tabs. Not tested: a mouse-wheel / touch scroll, two players.
- Saves (the game's first, 2026-10-14): `Server/Playtime.server.luau`, DataStore PlayerData_v1 (Studio:
  PlayerData_Studio_v1), key u<UserId>, value { Playtime = seconds }. Loaded on join into player attribute
  PlaytimeBefore (3 tries); saves only ADD the visit's unsaved seconds (UpdateAsync on the stored table, one save per
  player at a time), every 60 s, on leaving and in BindToClose (up to 25 s): no session lock needed, nothing to
  overwrite. Studio's DevPlaytime shifts JoinedAt but also PlaytimeShift, which saves leave out. Studio with API access
  off: one warning, saves off. Other fields may be added to the same table later (keep UpdateAsync, keep old
  fields). `Server/Saves.luau` (started by Main) adds Escapes (the player attribute, loaded on join on top of any this
  visit already got; its change is added every 10 s, on leaving, at close) and StarterGiven (set in the same store
  call that adds the pack's escapes, so it can't happen twice), and the daily wheel's fields (2026-10-14, added, none
  renamed): Spins (like Escapes: the attribute's change is added), DailyAt + Streak (claimDaily checks and writes the
  claim in one store call), Won = { [item] = true } (markWon, written at once; each sets Owns<item> on join), and
  Trolls (2026-10-14, Brice's OK: the leaderstats Trolls column's change is added like Spins; on join the column
  starts at the saved count plus any this visit already got). Trolls tested: +3 -> autosave stored 3; +2 then a kick
  -> 5; rejoined -> the column shows the saved count. Settings = { Music 0..1, Sounds, Aim, Blur (2026-10-20; an old
  client's missing Blur = on) } (2026-10-14, Brice: "add
  function to remember music options etc"): Shared/SettingsUI sends remote SaveSettings(music, sounds, aim, blur) 0.6 s
  after a change in the window (throttled 0.25 s on the server, music in 5% steps); the next save writes the whole
  table (the last choice wins, not added up); on join the server sets SettingMusicVolume / SettingSounds /
  SettingAim on the player. Tested: real clicks set the aim line OFF and music 25% -> the autosave stored
  Settings {Music 0.25, Sounds true, Aim false}; rejoined -> both attributes back and the window showed 25% / OFF
  (test field removed from his Studio save after). Studio's Stop ends the server ~0.1 s into BindToClose, so a save
  made at Stop lands only sometimes (seen both ways): test saves by kicking, not by Stop. Tested: bought the pack -> Escapes 3, save
  StarterGiven / Escapes 3; bought again -> still 3; spent one -> saved 2; rejoined -> 2. Playtime tested: an empty test key, 19 s played then Stop -> 20; next Play PlaytimeBefore 20, the autosave stored 79,
  Stop -> 100 (20 + the 80 s visit: no double count).
- ServerStorage.Coils (imported 2026-10-12, not used yet): Roblox's own gear, loaded with InsertService:LoadAsset.
  SpeedCoil = Speed Coil (gear 99119158, red, 2 scripts); JumpCoil = Gravity Coil (gear 16688968, low gravity jumps,
  1 script). Scripts checked: no require / loadstring / HttpService.
