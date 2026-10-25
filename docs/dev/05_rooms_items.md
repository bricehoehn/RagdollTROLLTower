# Ragdoll Troll Tower code map: Group room, item pedestals, outfit room, carpets, pan, swatter, grapple, coils, KILL EVERYONE

One page of DEVELOPER_NOTES.md (the index: DEVELOPER_NOTES.md next to dev/). Keep it current: replace stale text instead of appending history.

## Rooms and items

- Group room (Brice's group, GameConfig.Group = bbrriicceeWorks 564265): Workspace.Base.GroupRoom.Door (built in
  Edit, 2026-10-13): GroupWall (the see-through studded glass, x 40-41, y 0-20, z -12..8, like WallSouth: T 0.5, no
  collide / query), GroupWallBlocker (invisible, collides, tag GroupWall), GroupSign (SurfaceGui on the glass, y 12-19).
  `Server/Group.server.luau`: player attribute InGroup (IsInGroup on join; GetGroupsAsync again on GroupJoined),
  Balloons (ItemGranted "Balloons": a Tool "Balloons" in the Backpack, not StarterGear, so it's gone on death; the
  Art.Balloons clone with the strings as Handle, the rest Welded to it, Grip = upside down in the hand with the strings'
  knot (the model's origin; short tails hang below it) 0.1 into the fist (Brice, 2026-10-14: the tails' ends at the
  fingertips left the knot a stud above the hand: "too far"). Equipped: a
  LinearVelocity on the root (Line: up at GameConfig.Balloons.Rise, eased to TopY and held; Vector: sliding out at
  Balloons.Drift toward the nearest spot with 30 studs of open sky when something is within 4 studs over your head)
  and an AlignOrientation keeping you upright; character attribute Balloons. Unequipped / Carried / Carrying /
  Ragdolled: lift off (UnequipTools). No grabbing while floating (Troll.local and Carry). Members' rays ignore the
  GroupWall). `StarterPlayerScripts/Group.local.luau`: on members' own clients GroupWall parts CanCollide off and the wall's
  whole model (the Door) hidden (parts LocalTransparencyModifier 1, SurfaceGuis off; streamed-in parts too); a
  non-member's touch or the server's GroupPrompt opens GroupService:PromptJoinAsync, Joined -> GroupJoined. From
  inside (Brice 2026-10-14: someone thrown in "can get out by joining"): each client copies the door's GroupSign to
  the wall's inner face (GroupSignInside, faces flipped, "to get out"; hidden for members like the door; made when the
  sign streams in), and a non-member inside the room's box bumping any of its parts gets the join prompt. Tested:
  DevGroup "out", inside: the sign read "Join bbrriicceeWorks to get out"; walking into WallNorth opened the prompt (a
  second PromptJoinAsync said "already in progress"). The server's grapple sight check looks past GroupWall parts for
  InGroup players and past PlaytimeWall blockers a player has opened (Items.server `seeThrough`; Brice: through the
  group wall "my grapple stops working": the yank was refused there while his screen showed the hook out). Tested:
  from outside, hooked the noob inside the room -> accepted (Fx Player); a non-member body still stops at the wall
  (the server's blocker stays solid: a member's thrown body would too).
  Troll.local poses a floating body: right arm straight up, body straight, legs dangling. Shop: Kind "Group" items are free for InGroup players
  (label GROUP; others get a toast + the join prompt). Studio: DevGroup = "in" / "out" fakes it.
- Item pedestals (reusable: sell or give any item): `Shared/ShopItems.luau` lists the items (Kind Free / Pass /
  Product, Id from Creator Hub, 0 until created; Art = model in ServerStorage.Art; Price; optional Tilt). Any Model
  tagged ItemPedestal with an Item attribute (a ShopItems key) is set up by `Server/Shop.server.luau`: a floating
  copy of the art (child Display, 1.2 above the pedestal's top, tag FloatSpin, attributes FloatCenter / FloatPivot),
  an E / ButtonX prompt (Buy / Take, range 10) and a name + price BillboardGui; changing the attribute swaps the item.
  Items with no Art (Escape) are sold by other server code through ServerStorage.ShopUse (player, key).
  Getting an item: player attribute Owns<Key> (Free + Pass; passes re-checked on join and after purchase) and
  ServerStorage.ItemGranted (BindableEvent: player, key, item, credited) fires for gameplay hooks (products too). Id 0: Studio
  gives it free as a test, live says "coming soon". This script owns MarketplaceService.ProcessReceipt: a product
  with Escapes / Spins (ShopItems) is written to the save with its PurchaseId first (Saves.creditPurchase: UpdateAsync,
  save field Receipts keeps the last 50) and only then acknowledged; a re-sent receipt isn't paid twice; credited =
  true tells Carry / Daily not to add it again. Not saved yet (store down, save not loaded): NotProcessedYet, Roblox
  re-sends it. The nuke and Unlock Now act at once (nothing saved). Tested with DevReceipt: saved at once, a repeat
  ignored, the 10 s save didn't add it again. Daily Claim: one per player every 2 s and no store call while DailyAt
  says it isn't ready (tested: 20 fast claims = 1). Carrying: the carrier's game moves the welded pair, so a carrier
  moving sideways faster than 150 studs/s (checked every 0.25 s) drops the body where they were (Carry
  watchCarriers; tested: walking kept it, a 200-stud teleport dropped it 3 studs from the old spot). `StarterPlayerScripts/Pedestals.local.luau` turns (60 deg/s) and bobs the displays on each
  client and shows ReplicatedStorage.ShopNotice messages as Roblox notifications (the HUD look is another chat's).
  Held items (ShopItems Equip: MagicCarpet, FlySwatter, GrappleHook, SpeedCoil, JumpCoil). Owned from before (join
  check, a gift, a wheel win): nothing on spawn; the pedestal's prompt says Take for its owner and a press puts the
  Tool in the hotbar, never in the hand (Brice, 2026-10-14: "i dont want them to always be in hot bar when theyre perm
  owned.. walk up to it and put it in ur inventory rather than immediately equipping"; for a few minutes they were
  stocked every spawn, which he didn't want). Bought during the visit: Shop `grant` puts it (and the Starter Pack's
  coils) in the hotbar at once. Both go through ServerStorage.ItemTake (player, key, free, stow = true): Items /
  Carpet `give` parent the Tool to the Backpack without EquipTool; Analytics skips stow (no "Took"). A pass's label
  (Shop.server `label`) has a red PERMANENT line between its name and price (Brice, 2026-10-14; not the nuke, a
  product); owned: PERMANENT hides and the price says OWNED (moved up under the name), for the owner only
  (Pedestals.local: the prompt's part PromptPoint is tagged ShopPrompt with the Item attribute). Free held items (the
  top room's carpet, PoorCarpet, the playtime rooms, the daily wheel's "till you die" prizes) still go straight into
  the hand. Tools live in the Backpack (not StarterGear): gone on death. Gifted passes (Roblox can't hand out a pass): GameConfig.Gifts
  (UserId -> keys) are set Owns<Key> in Shop's join check before PassesChecked, same as owning them; first:
  bela075466 (11436451905) the Grapple Hook (Brice, 2026-10-14); indeednt, display name Jonchu (1816205948), Admin
  (Brice, same day: "give jonchu aka indeednt admin powers"; the panel, powers and rainbow tag all read OwnsAdmin).
  Remove a line to take a gift back.
  Tested in Play 2026-10-14: join -> empty hotbar (his save's wheel-won grapple too); the grapple pedestal's real
  prompt said Take / OWNED, a press -> Grapple Hook in the hotbar, hand empty; a second press: still one; died ->
  empty. Not tested: a real purchase (Studio can't buy his passes).
  Workspace.Shop (Brice's layout, 2026-10-13, rearranged 2026-10-15; built in Edit): a row along the platforms' east
  side, x -24: in front of Platform3 (z -36..-16) MagicCarpetPedestal z -37, GrappleHookPedestal -30,
  FryingPanPedestal -23 (Painful Pan pass, a clone of the swatter's pedestal), FlySwatterPedestal -16 (7 apart); in
  front of Platform2 (z -12..0) NukePedestal "KILL EVERYONE" centered at z -6 (Brice: "center kill everyone with
  this"). Prices: ShopItems; MagicCarpetTopPedestal (ShopItems MagicCarpetTop, Kind Free: one press grants it and puts the same carpet
  in your hand) centered in the top room, pivot (0, 346, 0) (Brice: buy it in the lobby for good, or "claim it for
  free but u have to get to the top"); SpeedCoilPedestal (36, 0, 12) and JumpCoilPedestal (36, 0, 19) (passes 8)
  against the lobby's east wall, just south of the group room's doorway (Brice drew the spot, 2026-10-13); Balloons (Kind Group) in the group room's middle (50, 0, -2); PlaytimePedestal1-4 in the hall's
  rooms, x 50 / 70 / 90 / 110, z -26 (Item = PlaytimeSwatter / PlaytimeJumpCoil / PlaytimeFryingPan / PlaytimeRustyGrapple). A pedestal with no Item attribute stays empty (no warning) until it gets one.
  Tested in Play: the items float + turn, E takes the balloons, buys the nuke; E on the grapple's pedestal bought it
  (Studio test) and relabelled it Equip / OWNED, E again put it in the hand; again with it held: no copy; put away,
  E took it from the hotbar; after dying the hotbar was empty and the items still owned.
- Outfit room (Brice, 2026-10-13: podiums like the reference's, "clicking them adds the buyable items all in one"):
  Workspace.Base.OutfitRoom.Podiums (built in Edit): 26 Podium01-26 Models, each a 4 x 1 x 4 studded brown Base
  (two shades on the tile grid) with a green "BUY 🛍️" SurfaceGui on its front face, tag OutfitPodium, attribute
  Slot (1-10 west wall from the entrance, 11-16 back wall, 17-26 east wall from the back; the entrance row is free).
  2026-10-14 (Brice sent photos of the ones he likes; "the women bodies type is a hit"; "make all characters white
  skin"): the 3 women he didn't show (Cutecore, Y2K Baddie, Witchy) and 5 weak others (Silly Duck, Anime Hero, Cozy,
  Preppy, Pumpkin) became 8 new women on doll bodies (Pink Princess, Y2K Hot Pink, Lavender Doll, Red Bow, Choco Doll,
  Leopard Baddie, Pink Sporty, Strawberry), each with a different top-selling cute face (Face = { Bundle, Head }: the
  face bundle's dynamic head on the look; Buy adds the face bundle); 14 women, each her own shade of white (Skin), and
  Outfits.Skins (the rest) all light. Then the guys (Brice: "masculine, trendy, cool looking fits ... mostly r15"):
  Blocky Emo, R6 Scene, Troll, Rockstar and Blonde Prince became Flannel Grunge, Blue Y2K, Denim Fit, Varsity and Plaid
  Emo (items on R15, bestselling boy shirts / jeans / hair / chains / headphones), and Korblox King became Shark Hoodie
  (the Korblox pack's own armor and wings didn't match: Brice); 14 women and 12 men, alternating
  woman / man around the room from slot 1 (the last two, by the entrance, both women). Analytics logs "Outfit tried on" / "Outfit buy prompt" with the name, to replace
  the least used later.
  Changing looks: Brice's rules are in Vault/memory/outfit-room-preferences.md. Method that worked: in Studio,
  AvatarEditorService:SearchCatalog (CatalogSearchParams: AssetTypes, SearchKeyword, SortType Bestselling, MinPrice 1)
  returns the right item types (the web catalog search mixes types: "bangs combo" hair items are FaceAccessory / Hat
  pieces, not hair; full hair is AssetTypeId 41, check with GetProductInfo); picture sheets from thumbnails.roblox.com
  (one numbered sheet per kind) to pick by eye; render the looks on a temporary platform in Play
  (CreateHumanoidModelFromDescription, idle pose) to show him; a face bundle's dynamic head is its AssetTypeId 79 item.
  `Shared/Outfits.luau`: List[slot] = { Name, Skin?, Bundle?, Price?, Face?, Items = { { catalog asset id, kind } } }: 26 whole
  looks built from that week's Marketplace bestsellers (Brice, 2026-10-14: "the most popular presets", "entire kits",
  girls on girl body styles; emo / vkei / goth / Y2K / cutecore, streetwear, maid, igari, cozy, preppy, troll,
  Halloween; 14 on a body bundle: girl dolls, blocky, R6, Headless, Korblox; no knock-offs; all 116 items for sale).
  A Bundle look = AssetService:GetBundleDetailsAsync -> its UserOutfit -> Players:GetHumanoidDescriptionFromOutfitId
  (cached), each kind the outfit's Items have replacing the bundle's, colored with the mannequin's skin (the bundles
  come gray) or, tried on, the player's own colors; Buy adds the bundle (AvatarBundle) to the bulk prompt; prompts
  show "Name  R$ price" for bundle looks. Tested: all 26 stand dressed, idle pose (arm 14 degrees off the torso).
  `Server/Outfits.server.luau`: a mannequin per podium
  (Players:CreateHumanoidModelFromDescription, anchored, no name / health, facing out); it stands in the R15 idle's
  pose: anchored bodies didn't show animations on clients (the server played it; screens kept the T-pose), so the
  server plays the idle for 4 frames, builds each joint's Transform into Attachment1 / C1 and re-parents the model.
  Buy: ClickDetector on the base and on the mannequin, or the "Buy outfit" prompt (F / ButtonY) ->
  MarketplaceService:PromptBulkPurchase (server only, max 20 items, 1 s cooldown). Try On (E / ButtonX): your own
  description (GetAppliedDescription, taken before your first try-on and kept per player) with every accessory /
  shirt / pants replaced by the outfit's (body, head, face, skin stay); again or RESET = back to yours (player
  attribute TryingOn = slot); not while limp / carried / carrying. It stays on through death (Brice, 2026-10-14: "when
  u die u keep ur clothes ur wearing? but u can still use the reset button"): on CharacterAdded `respawned` applies the
  outfit again once the body is in Workspace (TryingOn stays set, so Analytics logs no new try-on). Tested in Play
  2026-10-14: Goth Angel on, died, came back in it (same head / shirt / torso / hair), grabbed + thrown by the noob:
  limp and got up fine; RESET -> own look; died -> own look. Every look change goes through `applyLook`: an
  Admin-sized body goes to x1 first, gets the look, then its size back (walk speed / jump kept): ApplyDescription on a
  sized body rebuilt it at normal size while GetScale kept the old number, so the next Size press scaled from the
  wrong base (Brice: "x2 ... reset ... x2 again they are x4"; measured scale 2 with x1 parts). Tested: x0.5 + try on
  -> still x0.5 (head 0.56); then x2 -> head 2.25; x2 pressed at a respawn in an outfit -> head 2.25; x1 -> 1.12. Prompts reach 5 studs (podiums are 4 apart: at 8 the neighbour's
  answered). `StarterPlayerScripts/Outfits.local.luau`: the worn outfit's prompt says Take Off. Troll.local: a click /
  tap on a ClickDetector in reach isn't a grab swing. Tested in Play: all 26 load dressed and stand in the idle pose;
  click -> the bulk prompt listed the outfit's items (seen in CoreGui), no swing; E dressed me in the one I faced, E
  again put my own look back.
- Poor Man's Carpet (ShopItems.PoorCarpet, Kind Free, in the troll course's end box; Brice, 2026-10-13): Carpet.server
  KINDS: its own Tool "Poor Man's Carpet" and model ServerStorage.Art.PoorCarpet (a copy of MagicCarpet in worn
  browns, Fabric, the gems torn off, 4 thin Patch parts on its top at the pivot's height), dusty brown smoke;
  character attribute FlyScale = Carpet.PoorScale 0.325 = 26 studs/s (Brice: half, "a little slower", then "like 26";
  set without a test at his word, he was testing), which Carpet.local multiplies into Speed and Rise. Tested at 0.4:
  taken from its pedestal (FREE): in hand, flying, top speed 32.0 (the magic one 80).
- Magic Carpet (ShopItems.MagicCarpet pass 399 in the lobby, MagicCarpetTop free in the top room; player attributes
  OwnsMagicCarpet / OwnsMagicCarpetTop): `Server/Carpet.server.luau` makes
  a Tool "Magic Carpet" (no handle) when an owner takes it from its pedestal (ItemTake), straight into the hand (so
  they sit on it and fly at once); equipped, a clone of Art.MagicCarpet is welded
  (Welds with C0, massless, no collide) under the HumanoidRootPart at GameConfig.Carpet.Seat facing your front, and
  the character gets Flying = true (Troll.local's overlay sits everyone on it: legs straight out, arms at the sides,
  Brice's 2026-10-12 reference; the old bent-knee carpet pose replaced). Unequip / carried / carrying / limp: off.
  `StarterPlayerScripts/Carpet.local.luau` flies your own body (your game simulates it): PlatformStand, a local
  LinearVelocity = (camera look x forward + right x sideways) x Speed 80 (Brice: x3 to 120, then a third slower; + Rise 44 while jump is held;
  MoveDirection from Roblox's controls, so keys, thumbstick and touch stick all work); at rest (no move, no jump) it
  bobs: the height follows restY + Bob x (1 - cos) / 2 over BobTime (0.45 studs, 3.2 s; Brice: "slowly lifts and
  lowers like its hovering", then "a little less aggressive" than 0.8 / 2.5), only above where you stopped so never
  into the floor (tested: 0.45 high, peaks 3.2 s apart, at most 0.004 studs a frame; smooth from a stop); a dive slowing to a stop ~0.4
  above the floor under the carpet (the ray looks |down speed| / 12 further ahead; down speed capped at room x 12;
  tested: a 45-degree dive at 120 bottomed out at root y 1.88), and an AlignOrientation turning you (and the welded carpet) the way the camera looks, tipped up
  / down with it (Brice: "if u look up u and the carpet looks up"; at most Carpet.Pitch 50), Responsiveness
  Carpet.Turn 50 (12 couldn't keep up with sharp turns). No grabbing while flying (Brice, 2026-10-13: "make it
  where you cant grab someone"; its Tool has no CanGrab, so Troll.local grabSwing and the server's Grab refuse), but
  someone you already hold stays held when you get on, and you throw them from the carpet (holding and throwing don't
  look at the tool; the carpet isn't an Items tool, so holding doesn't put it away). Grabbed or limp gets you off.
  Tested: grabbed the noob, took the carpet: flying and still holding; flew, hold + let go threw it ~45 studs, still
  flying; flying 2.6 studs from the noob, two R2 presses: no swing sent, nobody grabbed. Smoke trail
  (Brice: "a lil smoke trail"): a ParticleEmitter CarpetSmoke on an attachment under the carpet's back edge (built-in
  smoke texture, pale grey puffs growing 1 -> 2.8 and fading, drifting up), tag RiddenCarpet; Carpet.local sets every
  carpet's Rate on each screen to its speed (Carpet.Smoke 80 a second at full speed, none under 4 studs/s): tested,
  hovering 0, flying 80, puffs seen behind it. No walking sound on a carpet (Brice, 2026-10-14: "remove walking sound
  when flying a carpet"): Roblox's RbxCharacterSounds (every screen, every character) doesn't stop its running loop for
  PlatformStanding and plays it while the body moves (measured: Playing at 77 studs/s), so Carpet.local mutes the
  root's Running sound of every character with Flying (Volume 0, its own kept in attribute CarpetVolume) and puts it
  back after; tested: silent while flying, 0.65 again after getting off. Tested in
  Play: W flew 40 studs/s toward the camera, Space rose 22, no input hovered; along the floor the root stayed at 1.9
  (it dove to 0.6 before the floor stop); getting off at y 58 went limp at 36; camera 30 up / 35 down tipped the
  carpet 30 / -35; a sharp 90-degree camera turn: within 10 degrees after 0.17 s.
- Grapple while limp (Brice, 2026-10-14): Items.server limpOnly (ragdolled, not held / holding) keeps a grapple in
  hand (the Heartbeat unequip skips it) and lets UseItem through for kinds Wall / Miss; a Wall catch calls
  Ragdoll.stop first (up mid-air, the body yours again). Troll.local grabSwing: limp + holding a grapple = Activate.
  Items.local: limp = no player targets, no facing turn, the pull waits up to 0.8 s past the catch for the server's
  stop. A grapple put away because you were grabbed (reEquip) is equipped again once you're limp and not held.
  Tested in Play: the noob grabbed and threw me holding it: back in hand 0.15 s after the throw; limp, a click on
  the lobby wall 8 studs away caught it, got me up and pulled me 5.6 studs toward it.
- Frying Pan (2026-10-15; Brice: "work just like the fly swatter", the playtime hall's room 3): ShopItems FryingPan
  ("Painful Pan", pass 2037032574, R$ 89, Equip: sold on FryingPanPedestal beside the swatter's and in the HUD Shop
  after it) / PlaytimeFryingPan (Step 3, Gives FryingPan, free until you die; PlaytimePedestal3's Item attribute, set
  in the place). A hit knocks twice the swatter's Push / Up (GameConfig.FryingPan.Force 2: "x2 the strength of
  ragdolling like the force of the swatter"; tested: the noob flew 12.8 studs, the swatter's 4-7). Items ITEMS.FryingPan: Handle FryingPan_Body (Art.FryingPan: docs/BLENDER.md), Use "Swat" (the
  swatter's whole path below and GameConfig.Swatter's numbers: Range, Push, Cooldown 0.8, safe time), plus Tool
  attributes Swing "Slam", HitFrom 0.28 and HitUntil 0.5 (the hit window: Items.local and swatHit read it before
  Swatter.HitWindow) and HitText "BONK!". The pan sits 10 degrees below the hand's line (Hold: -100 about X; its
  bottom faces down when the arm is out). Held: Troll.local's overlay poses the right arm while a Swing "Slam" Tool is
  out (PAN_HOLD shoulder 25 / yaw 20 / roll 15, elbow 120, wrist 45: the handle over the right shoulder, the pan
  behind it beside the head, eased in over 0.2 s; heldSince per body), instead of Roblox's arm-out tool hold (Brice,
  2026-10-15: walking around like that "doesnt look natural"; the hip carry was the other option shown). While it
  rests the handle also tips back in the fist (PAN_GRIP_TILT 85: every screen turns the RightGrip weld's C1 from the
  Tool's Grip), straight again by 0.18 s into the swing and tipping back from 0.46 s, so the wrist bends 45 (the first
  shoulder pose bent it 80, "almost 90", and put the pan in the back of the head). Picked by searching shoulder /
  elbow / wrist / grip angles in Play with the arm's own joints (forward kinematics from the rig attachments): the
  handle on the shoulder top, no point of the pan in the head or torso box, the hand below the chin and right of the
  face, the least wrist; then Brice's "rotate clockwise" a few degrees (seen from behind on the right: the shoulder 10
  back, the grip 10 more; the head clears the pan by 0.2 studs). Every pan and swatter pose moves the forearm
  ELBOW_NUDGE -0.01 studs toward the body: bent, the upper and lower arm's side faces lay on one plane and flickered
  between the shirt and the skin (z-fighting; Brice: "theyre on the same plane"); 0.04 left a step he saw ("make this
  .1 stud not .4": read as 0.01); at 0.01 no flicker close up or from ~12 studs, the step a hairline. Swing (SLAM_KEYS / slamPose, from PAN_HOLD and back): key poses
  for RightShoulder / RightElbow / RightWrist / Waist, each joint eased on its own (the waist leads, the elbow and
  wrist trail): the elbow out widest at 0.15 s (shoulder roll 38), lifted by 0.30 s (shoulder 170 with roll 30, elbow
  50, wrist tipping the pan in toward the head -30; leaning back, turned right), the slam ("in", 0.10 s) bringing the
  elbow back in across the body (yaw 12, roll -8) through the head of someone in front (the hit) down to the top of
  their torso, the pan flat, by 0.40 s (shoulder 85: "it hitting the top of the head looks odd when u arent hitting
  anything"; 97 stopped at the face, 125 just touches the head), a bounce to 0.46, back on the shoulder by SLAM_TIME
  0.66; the waist weighted in
  and out at the ends (the hold leaves it to the walk). Brice's notes it answers: "too linear ... the arm goes up and
  down only ... ur elbow is slightly bent, the item is facing towards the inside of ur body a little, and when u swing
  up ur arm elbow kinda swings outwards from ur body in", "swing up a lil slower than when it swings down", "a little
  lower", the slow drift back "looks odd". Poses tuned on screenshots with a posing probe (a PreSimulation handler
  writing joint Transforms; PostSimulation writes get overwritten by the animator; to win over Troll.local's own pose,
  clear the Tool's Swing attribute on that screen first). Items.local
  counts hits only from HitFrom (not on the way up). The clank: your own game plays it the moment it reports the hit
  (Sounds.hit by the Tool's HitText; marks the victim HitHeardAt on its own screen so Sfx.local skips the server's Fx
  for it): Brice heard it "like half a second late"; measured in Studio the server's sound came 0.02 s after the
  server got the hit, so live the delay is the round trip; now it starts at 0.388 s with the pan reaching the head top
  at 0.396 s. A hit: Throw.fly straight away (no push to the left), Fx "Hit"
  "BONK!", then TakeDamage(GameConfig.FryingPan.Damage 5) after the knock (Throw.fly blamed you: a knock-out is your
  Troll). Tested in Play on the noob 3.6 in front: 5 hits, each 5 damage, each knocked limp 4.4-8 studs; clanks
  heard 4 times (Pan1 once, Pan2 three times); the pan held into the noob for 3 s without a click: no damage; a swing
  at the noob 7 away: nothing; the HitBox went up over the head to 2.1 behind by 0.15 s, down through head height at
  0.19-0.20 s (the first, stiffer swing); room 3 with DevPlaytime 1300: Take put it in hand (Free). The keyed swing:
  screenshots of the shoulder hold (front, behind, his camera's side) and the low finish on the noob; a hit: 5
  damage, 5 studs, one clank (the server's echo skipped); the swatter after the clank change:
  one Swat, a knock. Not tested: a real 2-player hit (whether the other player hears it once).
- Fly Swatter + Grapple Hook (ShopItems FlySwatter / GrappleHook, passes 199): `Server/Items.server.luau` makes their
  Tools from Art.FlySwatter / Art.GrappleHook on ItemTake (Handle = Swatter_Body / Grapple_Body, the other parts welded,
  Grip = the model's origin in the hand, front -Z where the arm points, turned by ITEMS Hold: the swatter points along
  the arm, 20 degrees up: held still its net is level with your face (Brice, 2026-10-14: "aimed down more" from 45 up,
  over people's heads, to 10 down, then "point upwards a lil more even with the face"). Holding it, Troll.local softens
  the run's Root / Waist bob to Swatter.HoldBob 0.4 (the net moved 1.54 studs up and down running, now 0.59). Flat
  side facing sideways, and gets an invisible HitBox welded over its net (ITEMS HitBox, model space 0, 2.3, 0, size
  1.3 x 1.5 x 1.2, thick along the sweep); the grapple's Handle gets a Muzzle attachment
  where its hook sits), attributes Item and Use ("Swat" / "Grapple"), ManualActivationOnly: Troll.local's click / tap
  / R2 calls Activate instead of a grab swing when a Use tool is held (any other tool = hands full; Carry refuses grabs
  from a character holding a Tool). `StarterPlayerScripts/Items.local.luau` answers Activated and fires UseItem(name,
  at, ...); the server checks the Tool is held and owned, the holder isn't limp / held / holding, and the cooldown.
  Swat (GameConfig.Swatter; Brice: "more of a slap, from right to left so it has a bit more range"): SwingAt /
  SwingKind "Swat". Held (2026-10-15, Troll.local SWAT_HOLD, the same held-item code as the pan: HELD by swing kind):
  low at the right side, the hand by the hip, the swatter pointing forward ("rather than rest on the shoulder ... the
  arm bent down, with the swatter facing forward", then "hold it lower down at my side"), instead of Roblox's arm-out
  hold. The slap (SWAT_KEYS): raised out to the right by 0.15 s, swept across to the left by 0.30 s (shoulder 85,
  yaw -70 to 65, the waist twisting; 92 aimed "like half a stud too high"), lowered to the side again by 0.55 s. Hits
  count from HitFrom 0.1 to HitUntil 0.34 (held low and forward, someone close was already in the box: it hit at
  0.005 s, before any slap; now 0.22 s). The whole swatter hits, handle
  and net (Brice, 2026-10-14: first "only the tip part", then "make the entire thing slap"; HitBox along all 3 studs):
  for Swatter.HitWindow 0.3 s after the click, Items.local checks
  the HitBox where the swing puts it (PostSimulation, after Troll.local's PreSimulation pose) with
  GetPartBoundsInBox and reports the first catchable player: UseItem(name, at, "Hit", nil, victim). The server
  (swatHit) takes it only for that player's last swing, unhit, within HitWindow + 0.4 s + their lag (lagOf: ping +
  0.1, at most MAX_LAG 0.25: Brice, "laggy players shouldnt be rewarded"; 0.5 at first), the victim hittable, within Range 9 (root to root, the closest point along the victim's last
  `lag` seconds of movement: someone running or flying is further on by the time the report arrives; measured with
  0.2 s of Studio lag: a noob running at 32 studs/s was 4 studs in front on screen, 7.9 on the server) and not behind
  (facing >= -0.3). Swings are spaced by the clicks' own `at` (Cooldown x 0.85), not by when requests arrive (a lag
  spike made the server drop a normal second swing that the swinger's screen still played and clanked: suspected
  cause of Brice's "it will make the sound but they wont knock out", 2026-10-15); then Throw.fly((away - your right) x Push + up x Up, Fx "Hit"
  "SWAT!"): knocked away and to your left. Measured: idle, the net sits 4.4 in front, 1.2 right, 0.3 up; the swing
  takes it out to 5.3 right by 0.13 s, across to 3.0 left by 0.27 s, back by 0.45 s. Tested on the noob: in front
  at 4 and front-left at 4.1: hit (0.24 s); 1.6 in front (only the handle passes): two swings, no hit. A Tool given
  free (a playtime room's: Tool attribute Free) works like a bought one: UseItem took only owners before (Brice and a
  friend's swats never landed: the suspected cause, a free swatter). A hit sets the Tool's LastHit (their name) and
  LastHitSafeUntil (server time) = when the one hit could get up at the earliest (Throw.MinTime + Ragdoll SettleHold +
  GetUpDelay = 2 s) + Swatter.AfterGetUp 1 s: until then your swatter goes through them (the client's sweep skips them,
  the server refuses them) but you keep swinging every Cooldown 0.8 and can slap anyone else (Brice, 2026-10-14: "u
  can still hit, it just doesnt affect the person u last hit ... so they have about a second to get up and respond";
  before, every slap was locked out). Not the grapple's yank: Brice took that back (2026-10-13), it keeps its 1 s
  between shots. Tested: hit the noob, put it back in front: a swing 1.1 s later did nothing to it, one at 2.8 s
  (landing 3.05 s after the first hit) hit it again; swings went out each time. Overlay weights: Troll.local mixes a weighted joint from the animation's pose this frame.
  A joint it stops posing goes back to rest only on a body with no animation playing (a noob): animations rewrite
  every joint each frame (resetting a player's showed one frame of the rest pose: the arm snapped back after the
  swing). It can't compare the joint with what it wrote: a Transform reads back rounded (0.001 rad came back
  0.000977), and an exact compare left a thrown noob standing in its carried pose (Brice's screenshot); the
  Ragdoll's get-up redraw nudge compares by angle now for the same reason. Tested: after a grab + throw the noob's
  joints on the client were back to rest (0.00 degrees; before: 130 / 174). Grapple (GameConfig.Grapple): the client aims (mouse / last unprocessed tap / screen middle on gamepad),
  takes a player within 3.5 studs of the aim line, in Range and in sight, else the first solid thing (RespectCanCollide,
  players excluded) on the line from the root toward the aim, else a miss at Range. "Player": the server re-checks
  (in range, nothing solid between, no bubble, not carried) and at hook arrival Throw.fly's the victim in an arc that
  lands YankLand in front of the hooker (SpareBy: their flight never knocks the hooker over), "YOINK!". Hooked from
  more than YankBelow below you (Brice, 2026-10-14: they hit the ledge under you): Items yankArc sends them up to
  YankOver above your middle, YankPast behind you, where a re-fling stops them going forward (YankDrop) and they drop
  behind you; rising all the way to you, the arc stays above the hook's line of sight, so it clears your ledge.
  Tested: a 10-stud ledge, the noob 17 out and 10 below: 5.3 over my middle above me, landed 4.5 behind me on top
  (aimed at me, it bounced off me and slid back off the edge). "Wall": the
  owner's client pulls its own body (LinearVelocity toward the spot + 2 studs off the wall, or standing on a floor
  top; Pull, at most MaxPull, eased in; then Hop up), character attribute GrapplePull (local, Falls.local) and
  Grappling (server, set for the pull's length: Server/Ragdolls' fall backstop and FallRagdoll ignore it). Every
  client draws the hook flying out on a Beam rope and back (a clone of Grapple_Hook; the gun's own hides meanwhile)
  from Fx "Grapple" (character, kind, point, victim, at, hold); GrappleAt / GrappleTo / GrappleFor point the arm at it
  (Troll.local). Limp / held / holding: UnequipTools. Throw.fly opts gained SpareBy. Holding the grapple, a click
  with someone grabbable close in front (Troll.local grabTarget) grabs them instead of firing (Tool CanGrab; Brice,
  2026-10-13; the swatter has no CanGrab: always slaps): tested, the noob 4 in front got grabbed, the grapple went
  back to the hotbar. Tested in Play: the grapple
  held level pointing forward; hooking a wall 17 studs away pulled me up 15 studs at 110 studs/s (hook out in 0.06 s,
  back after), hop, dropped 16.5 without going limp; hooking the noob 40 studs away: limp at once, flew in an arc and
  landed ~1 stud short of the aim point, then slid 8.5 past me (aim was 4 in front then; now YankLand 6); the slap:
  the swatter's tip went out right (4.7 studs), across to the left (2.2), back to the hold by 0.44 s with no jump
  between frames after it (largest 0.01 studs); the noob 6 in front went limp, 6.3 studs away and to my left (push
  12 / 18; the old smash moved it 19 at 30 / 22, 7.6 at 15 / 20); R2 (gamepad) swats like a click; grabbed while
  holding the grapple: back to the hotbar. Holding the grapple you never go limp from a fall (Tool SafeFall: Falls.local
  and Server/Ragdolls treat it like standing; Brice: "if u fall with it in hand u can still use it to click and save
  yourself"); hits still ragdoll you. Tested: a 165-stud fall with it in hand, no ragdoll; fired mid-fall at y 220
  falling 177 studs/s, the hook caught a wall and pulled me up to y 226. Not tested: touch taps, a 2-player view of
  the rope, grappling onto a floor top.
- Speed Coil / Jump Coil (ShopItems SpeedCoil / JumpCoil, passes 8 R$, Tilt 90 stands the spring up on the
  pedestal; Brice 2026-10-13: "find a roblox coil ... red one for speed blue one for larger jump both 8 robux"):
  Items.server ITEMS (Handle Coil_Handle, CanGrab: clicks still grab, Boost, Wear: stays on while you hold someone,
  Brice 2026-10-14; tested: grab and throw with the Jump Coil on, grab with the Speed Coil on, both stayed equipped
  with their boost); out, WalkSpeed =
  GameConfig.SpeedCoil.WalkSpeed 32 / JumpHeight = GameConfig.JumpCoil.JumpHeight 18, put away back to StarterPlayer's
  (16 / 7.2). The Jump Coil also has SafeFall (Brice, 2026-10-14: "when jumpcoil is equipped ragdolling from falling
  shouldn't happen"): out, a big fall doesn't make you limp (throws and hits still do); tested: a 75-stud drop with it
  out, no ragdoll; put away, ragdoll. Worn, not held (Brice, 2026-10-13: "cover the entire arm like the arm is wearing it not hold it"): the
  Tool has no Handle (RequiresHandle false, so Animate plays no arm-out hold pose); on the first equip Items.wear clones
  Coil_Handle into two Sleeves welded around the right arm (R15: the upper arm, and the lower arm + hand bending at the
  elbow; R6: the whole arm), 1.55x the arm's width, the mesh scaled to each length; they stay in the Tool. Tested:
  sleeves on RightUpperArm / RightLowerArm, arm hanging, WalkSpeed 32. Free ones: ShopItems SpeedCoilFree /
  JumpCoilFree (Kind Free, Gives = the coil: Shop equips the Gives item with free = true, never owned) on
  Workspace.Shop.SpeedCoilFreePedestal (200, 23, -224) / JumpCoilFreePedestal (212, 23, -224) in the coil course's
  end box, facing south. ServerStorage.Art.SpeedCoil / JumpCoil: a Part Coil_Handle (1.3 x 1.3 x 2.4, centered 0.7 in front of
  the grip) with a SpecialMesh of Roblox's classic coil (mesh 16606212, texture 99170547 red / 16606141 the gravity
  coil's blue; ids read from two Creator Store coils, whose scripts weren't kept). Limp / held / holding: back to
  the hotbar (every Items tool). Tested: jump coil in hand: JumpHeight 18; speed coil: WalkSpeed 32; put away: 7.2 /
  16; both stand upright on their pedestals (R$ 8).
- KILL EVERYONE (ShopItems.Nuke, product, 99): reworked 2026-10-16 (Brice: "more rewarding", "<username> has nuked
  the server", "super cinematic"; his picks: kill everyone, +1 Troll each; username banner + chat; 3-2-1; cameras
  watch it; a huge smoke shockwave). `Server/Nuke.server.luau` on ItemGranted "Nuke" sends Fx "Nuke" (buyer, USERNAME,
  landAt = server time + GameConfig.Nuke.Warn 3 + Fall 2.6) and copies ServerStorage.Art.Nuke to
  ReplicatedStorage.NukeFx for the clients; at landAt: Fx "Boom" (Troll.local's flash + camera shake) and every
  TrollCharacter but the buyer and anyone in a bubble (held ones let go first: Carry.free / the buyer's own Carry.letGo)
  goes limp, flung away from the lobby's middle (Out 45) and up (Up 100), and dies KillAfter 1.2 s later in the air:
  Trolls.blame makes each one a Troll for the buyer; then Fx "NukeReward" (nil, count) to the buyer.
  `StarterPlayerScripts/Nuke.local.luau` (every text <= 42% of the screen wide, clear of PC chat / player list):
  banner "💣 USERNAME NUKED THE SERVER!" + the same line in chat (RBXSystem DisplaySystemMessage), "☢️ NUKE INCOMING ☢️"
  and a 3-2-1 with the screen edges flashing red each beat; the nuke x5 waits at y 420 through the warning, then falls
  nose first on server time trailing fire + smoke (ParticleEmitters), while every camera watches it (Watch: Roblox's
  camera paused, the camera 14 back from your head away from the blast and 6 up, looking past you at the nuke; walls
  pull it in; turning in place under it showed your own character from below, Brice). It stays on the blast until
  everyone hit has died (Brice: "keep it on the POV of the bomb until everyone dies"): from the landing it holds still,
  looks from 15 up the fireball to 100 up the mushroom cloud over 1.6 s, shakes 2.2 studs dying away over 1.4 s, and
  lets go KillAfter + 0.7 s after the landing, your old view put back (tested: held to +1.90 s, deaths at +1.2). The blast: Explosion (look only), a light pillar shooting up, fireball 110-130 studs, three shockwave
  rings (260 / 200 / 320), a smoke shockwave (2 rings of 36 balls rolling out 170-230 studs, glowing then grey,
  fading), 18 tumbling debris chunks, the mushroom cloud, NukeTint + NukeBlur. The buyer: "💥 YOU NUKED n PLAYERS! 💥"
  + "+n TROLLS" popping in gold / green 0.8 s after the boom, the Bought ding. Sounds (Sfx.local): the siren looped
  through warning + fall, NukeFall when it drops, Boom + a softer second Boom 0.7 s later. Tested 2026-10-16 in Play:
  3-2-1 a second apart, the trail at 3.0 s, the camera on the nuke at 3.1 s, the boom at 5.6, the noob dead at 6.81 s
  (3 + 2.6 + 1.2), Trolls 1 -> 2, the reward "YOU NUKED 1 PLAYER! +1 TROLLS", the buyer untouched; standing under it:
  the camera 15 from the head, 6 above, the head out of the shot, back to the normal view (12.5 behind, 3 above)
  after. Not tested: several players.
