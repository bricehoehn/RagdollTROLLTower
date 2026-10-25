# Ragdoll Troll Tower code map: Ragdoll, Trolls, grabbing, carrying, set down, throwing, RestFreeze

One page of DEVELOPER_NOTES.md (the index: DEVELOPER_NOTES.md next to dev/). Keep it current: replace stale text instead of appending history.

## Ragdoll, grab, carry, throw

- Ragdoll + grab / carry / throw, back from v1 unchanged except where noted (how each works: v1's code map,
  archive/game-v1/docs/DEVELOPER_NOTES.md "Grab, carry, throw"): `ReplicatedStorage/Ragdoll` (the reusable ragdoll),
  `Shared/GameConfig` (all the numbers), `Shared/CarryPoses` (7 poses; everyone uses Classic until the Animations
  menu comes back), `Server/Remotes` (Notify, Fx, Grab, Throw, SetDown, SaveSettings, Escape), `Server/Ragdolls` (big falls
  ragdoll you mid-air, flailing via `Shared/Flail`; `burn`: the lava sea, Workspace.Lava below), `Server/Carry`, `Server/Throw`,
  `Server/DevTools` (Studio: the test noob + switches, docs/STUDIO_TESTING.md), `Server/Trolls` (the Trolls count),
  `Server/Main.server.luau` (starts Ragdolls, Trolls, Carry, DevTools), `StarterPlayerScripts/Troll.local.luau`
  (click / tap / R2 input, the holder's timer, the ESCAPE button, carry poses, aim line, Trolls over heads, pop-ups).
  Changed from v1: the controls and feel below (Brice, 2026-10-13; numbers in GameConfig Grab + Throw); throws are
  still counted (player attribute Throws) but not shown or saved.
  A thrown body flies its held end first (Brice, 2026-10-19): each carry pose's Lead (Shared/CarryPoses; Classic =
  Head, held by the shoulders) is the part the throw pushes; Throw.fly(opts.Lead) spins it toward the flight (Throw
  LeadTurn) and an AlignOrientation "ThrowLead" on the torso keeps it pointing along the velocity (up the arc, then
  diving; LeadTorque) until the first hit (losing 6 studs/s in a frame), a near stop or 4 s. Poses without Lead, swats,
  pan hits and admin powers keep the random tumble. Tested on the noob: head 9-20 degrees off the flight all the way.
  A flying body (Throw.fly: throws, swats, pan hits, admin powers) goes through the walls its player can walk through
  and only those (Brice, 2026-10-16): the group wall (tag GroupWall) when InGroup, each playtime wall (tag
  PlaytimeWall) Shared/Playtime.isOpen says is open: NoCollisionConstraints (folder PassWalls in the character) until
  the flight ends. Those walls stay solid on the server (each client opens them for its own character). Tested: swatted
  at the group wall, not in the group: bounced back (7 studs in front); in it: flew through (1.9 past); constraints
  picked the group wall + playtime walls 1-2 when those were open, none when not, gone after getting up.
- Trolls (Brice, 2026-10-13): above every player's head "1 Troll" / "N Trolls" = players who died because of you this
  life; nothing at 0; dying sets yours back to 0 (player attribute Trolls; Troll.local's BillboardGui TrollCount,
  hidden at 0, tier colors 10 / 50 / 100 / 500; it, the BountyTag and the AdminTag sit at StudsOffset (straight up on screen: the head-relative StudsOffsetWorldSpace slid them sideways while limp; fixed + tested lying down 2026-10-21) and follow a new Head when an outfit try-on swaps it: pinned to the destroyed head they floated at the map's origin, fixed + tested 2026-10-14; a label is also destroyed when its body leaves Workspace, so none outlives a death). `Server/Trolls.luau`: Trolls.blame(victim, by) from Throw.fly
  (throws, the swatter, the grapple's yank), knockNear (a thrown body knocking someone over: the thrower), Carry.grab
  (dying in your arms or dropped somewhere deadly) and the nuke (the buyer); Trolls.freed when they get up
  (Ragdoll.Changed off) or are put back on their feet (Carry.letGo). A death (Humanoid.Died of any TrollCharacter)
  counts for the blamed player if the victim hadn't been back up for more than 3 s (GRACE). Tested in Play: slapped
  the noob, killed it while limp: Trolls 1, "1 Troll" over my head; killed after it had been up ~5 s: no count; I
  died: 0, label hidden. At GameConfig.Trolls.Outline (5) the server puts a Highlight TrollOutline on your character
  (Brice: "a red line around the curves of ur body when u get 5 trolls"; outline only, OutlineColor red, DepthMode
  Occluded: not seen through walls; Roblox's outline width is fixed, thin); removed below 5, so dying (count 0)
  takes it off. Tested: 4 none, 5 on, 6 still one, 0 off, died at 5: off, the new body has none.
- Grabbing: a click (tap, R2) fires Grab(target?) with the nearest player the client sees within Grab.GrabRange (8,
  root to root; Brice: "about a stud further than the length of the arms"; measured: the lunge's fingertips reach 2.66
  in front of the root, and 6 already grabbed at 5.8; tested: grabbed at 6.8) and
  not behind (a protected one only if nobody else is there) and plays the swing at once (predicted). Moving faster
  than 2 studs/s when the swing starts (Moves.grabMoving, decided once: checked every frame, a body slowing down
  mid-swing flickered between lunge and walk), the swing leaves the hips, knees and Root to the walk animation (only
  the arms and waist swing; Brice: "the legs stop walking when ur going to grab someone"); standing, the full lunge
  (tested: walking + R2, the right hip cycled 6-72 degrees every frame through the swing, never at rest; standing,
  it reached the lunge's 52). A swing that catches nobody, and the throw's follow-through, ease in from and out to
  the animation (moveArms returns blend weights, overlay merges them; not on the carpet or a body with no animation
  playing, which keep the old mix to standing): eased out to a standing pose, the walk took the arms back in one
  frame (Brice: "abruptly resets ur arm positions"; measured 13 and 31 degrees at the end and start of one swing, up
  to ~70 mid-stride). Tested: walking + a missed R2, the joints moved at most 6 degrees a frame at both ends (the
  walk's own pace); a catch eased into the hold; a throw eased out at most 5 a frame. Server: swing
  cooldown, then `Carry.grab` if `refusal` allows (range ServerRange, cooldown, states, the spawn bubble: ProtectedUntil
  or any ForceField on the target; Carry.Start turns SpawnLocation bubbles off, ours: see "Spawn drop" below; the pair block), else just GrabAt (a swing at nobody; "apart" gets a toast, a protected target no words: Brice). `Carry.grab` welds the body where
  it stands (CarryWeld attributes From / Hold = its C0 there / in the arms) and sets GrabAt; every client plays the
  swing (arms shoot out, settle into the hold by Grab.Lunge, or back down on a miss) and glides a caught body in with
  a little hop (Grab.PullIn, timed from when that client first sees the weld); the server sets C0 = Hold after PullIn.
  The held pose (CarryPoses Target) blends in over the same PullIn from the pose each joint was in on the first
  carried frame (Moves carried / carriedStart / carriedFrom; Brice: the body changed to the held pose before the grab
  began: measured, the arms jumped 138 degrees in one frame). Tested side-on on the noob: the arm rose 0 -> 168 over
  0.24 s, at most 8 degrees a frame; the body's turn into the arms 1-5 a frame; thrown, it got up at rest. (The
  server still poses it at once: Transform doesn't replicate, only its own copy, for a throw's limp start.)
- Carrying: the pose's Offset, CarrierHip, the throw swing (SwingMove), the charge lean and the aim line's start are
  multiplied by the carrier's GetScale() (Admin Size; Brice 2026-10-14: enlarged, the body wasn't in your hands; tested
  hands-to-chest x0.5 0.15 / x1 0.40 / x2 0.98 studs). Grab reach with sizes (Brice: "a x2 person can grab a .5
  person without affecting how a 1.0 would grab"): client and server compare roots as if on one floor (+3 x the scale
  difference in y) and the range x max(1, your scale); tested by real clicks: x2 grabbed a x0.5 7 studs away (the old
  rule missed at 8.3), x1 vs x1 still grabs at 7.9 and not at 8.5. Up to Grab.MaxSeconds (120). Arm-held poses (CarryPoses Torso = true) weld the body to the carrier's
  UpperTorso (C0 from the rig's rest attachments), so it moves with the arms; clients soften the carrier's Root +
  Waist walk animation to Grab.CarryBob. Pose loops run on server time on every client, and the server poses carried
  bodies too (Carry's PreSimulation loop), so a throw / drop goes limp from the pose everyone saw (it used to snap to
  the standing pose: the server never saw the client-side pose). Only the carrier's screen shows the timer (bottom
  middle, lifted above Roblox's hotbar: holder at 1, -86 PC / -66 phones). The throw tip ("Hold click, let go to
  throw / Press E to set down"; R2 + X on gamepads; touch: SET DOWN) shows at the top middle for 3.5 s, then fades,
  on your first 3 holds each visit (Brice 2026-10-14: it sat under the hotbar). Any let-go blocks those two from
  grabbing each other for Grab.PairCooldown 3 s, Grab.SetDownPairCooldown 1 s after a SET DOWN (Brice, 2026-10-15),
  none after an Escape (`Carry`'s `apart` table; DevTools' DevDummyGrab / DevPlayerGrab clear it with
  `Carry.forgetApart`: test the wait with the real Grab remote, `Remotes.Grab:FireServer(noob)` from the client).
- Set down (Brice 2026-10-14: "a set down button where they arent ragdolled ... smooth like when picking up"; "drop
  someone rather than throw by pressing E"): E / gamepad X (Grab.SetDownPad; ButtonB is Roblox's own) / a green SET
  DOWN button on touch screens (ESCAPE's size, under the timer) -> remote SetDown -> `Carry.setDown`: SetDownAt on
  both bodies, CarryWeld attribute Down = the C0 of `standSpot` (Grab.SetDownAhead 3.5 x the carrier's scale in front,
  facing them, feet on the carrier's floor); every client glides the body Hold -> Down over Grab.SetDown (0.2 s, a
  0.4-stud lift; 0.3 until 2026-10-15), the held pose eases to standing and the carrier's arms back to the animation;
  the server sets C0 = Down and `letGo("SetDown")` 0.03 s after (was 0.1; on their feet, not limp; the other let-gos
  use standSpot too). The carrier's own screen starts it on the key press (Troll.local predictSetDown: the same
  standSpot math, the carry pose's CarrierHip taken off; m.downPredicted / m.predictDown; the server's SetDownAt doesn't
  restart it and its Down takes over mid-glide; measured: within 0.13 studs and 2 degrees of the server's) (Brice,
  2026-10-15: "it doesnt feel very responsive": it waited a round trip, then 0.3 s, then 0.1 s; now the body moves on
  the first frame after E and is let go at 0.26 s in Studio). While you
  hold someone the client turns ProximityPromptService off (E is the prompts' key too) and binds E / X at High
  priority; no throw or charge while setting down (both sides). Analytics action "Set down". Tested in Play: E ->
  0.3 s glide, at most 0.08 studs a frame, a 0.09-stud settle at the let-go, the noob standing (Running), facing me,
  3.5 in front, prompts back on; gamepad X the same; phone (iphone_17_pro simulated) tap on SET DOWN the same (a
  missed tap throws, like any tap on the screen while holding).
- Being held: the client turns Roblox's reset button off (SetCore ResetButtonCallback false, retried until it works)
  and shows ESCAPE R$ <ShopItems.Escape.Price>, or ESCAPE (n) while the player attribute Escapes = n > 0 (Brice,
  2026-10-15: with the price on it "they wont know they have any") (gamepad X). Escape remote: a bought escape left over (player
  attribute Escapes) is used, else ServerStorage.ShopUse buys one (Shop.server.luau: Id 0 = free in Studio, "coming
  soon" live; else the product prompt). ItemGranted "Escape" adds one and uses it at once if still held (letGo
  "Escape": back on their feet, the carrier stays on their feet and no PairCooldown between the two (Brice, 2026-10-15:
  "the other person doesnt ragdoll, that way u can get payback on them"; it knocked them over before),
  ProtectedUntil = now + Grab.EscapeProtection 10 s: like the
  spawn bubble, nobody can grab or knock them; Fx "Escape": "ESCAPED!" and Troll.local's addLocks pops StudUI.Icons.Lock
  pictures around them every 0.22 s for those 10 s, each grows, drifts out and fades in ~1 s).
- Throwing: hold the click (screen, R2) to charge, let go to throw (a touch that moves > 24 px is a camera drag and
  cancels). Remote Throw(power 0..1) -> `Carry.throw`: ThrowAt on the carrier, C0 jumps to the swing's end
  (Throw.SwingMove), `letGo("Throw")` after Throw.Swing -> `Throw.launch(target, thrower, power)` one Heartbeat after
  the weld goes (every screen has the body loose before it flies; flung in the same frame, the thrower's own game could
  still hold it welded while it flew off), and for Grab.ReleaseApart 0.6 s the thrown / dropped body can't touch the
  one who let it go (`keepBodiesApart`: NoCollisionConstraints across every part of both bodies, 256 for R15; it left
  the arms overlapping them and the push moved the thrower, mostly mid-air: Brice, 2026-10-15, "sometimes their own
  body will grab me and pull me with them slightly"; not reproduced in Studio, both causes suspected; tested: ground and
  mid-air throws fly as before, the thrower doesn't move). 2026-10-16, Brice's live clip of a throw while walking and
  jumping ("i get lifted with the character"): the root parts had been left out, and a walking player's
  HumanoidRootPart is solid; now in, and 0.35 s -> 0.6 s (live the body reaches the thrower's screen a ping late).
  Still not reproduced in Studio (with 0.2 s fake lag a walk + jump + throw rose 7.53 studs, the same as a plain
  jump, before and after); cause suspected; tested after: 256 pairs (31 with a root part), gone after 0.60 s:
  The x2 Throw pass (ShopItems.StrongThrow, 2037842320, R$ 49, sold in the HUD Shop): ThrowPath.strength(player) =
  Throw.PassBoost (sqrt 2: twice as far) for an OwnsStrongThrow player, used by Throw.launch and Troll.local's aim
  line. Tested: owning it took the full throw from 24.0 to 48.0 studs; its Shop card shows (no picture yet: "x2").
  `Shared/ThrowPath.velocity` toward the thrower's HumanoidRootPart facing (not the camera), distance from MinPower
  (a tap) to the full throw over ChargeTime. Half the thrower's own motion carries over, but only along their facing
  (and up / down): strafing with shift lock + A / D slid the throw and its aim line sideways (Brice, 2026-10-13: "it
  should only ever throw them exactly where ur player is facing"). Tested strafing at 16 studs/s (AutoRotate off):
  the aim line stayed 0.02 degrees off the facing, the throw landed 47 studs ahead, 0.5 to the side. Clients draw the swing (the thrower's own starts at release, predicted)
  and, for you, a wind-up while charging; the aim line is one white Beam (attachments in Terrain, curve sizes = the
  exact parabola) to where the throw lands, from ThrowPath.
- `Throw.fly` (every throw, slap, pan hit, yank, admin knock): limp with joint friction x (1 - Throw.Floppiness 0.8)
  (20% of Roblox's: 0.85 until 2026-10-15, Brice "slightly more firm"; the nuke too), bouncy (elasticity Throw.Bounce
  0.8) only while it flies: slower than LandSpeed 4 for LandHold 0.25 s puts the parts' own properties back, faster
  than Rebounce 15 (hit again, a floor gone) makes it bouncy again (Brice, 2026-10-15: lying still the body "appears
  to jitter a little"; measured on its own screen, a bouncy resting body's limbs twitched up to 4.2 degrees a frame,
  not bouncy 1.0). The restore goes over every part: it went over the saved properties, which hold nothing for
  Roblox's defaults, so a thrown body stayed bouncy until it respawned (fixed). Tried and dropped: locking a resting
  body into one piece (welds across its joints): it rocked as a whole 0.4-1.5 degrees a frame, no stiller than
  floppy; limbs not colliding with each other: worse (they slid through each other).
- RestFreeze (Ragdoll Settings, 2026-10-15; Brice: resting bodies "jitter in place after settling", then "sure try it
  ... prep to revert it"): a limp body whose every part has been slower than RestFreezeSpeed 2.5 studs/s and
  RestFreezeSpin 4 rad/s for RestFreezeHold 0.5 s (1 s until 2026-10-16, Brice saw that second of wobble live: "sure
  .5 lets do it"; tested with 0.2 s lag: froze 1.4 s after the torso stopped, 0.13 studs at the freeze on its own
  screen (1 s: 0.07), still while frozen, a swat moved it after 0.022 s), with ground under the torso, gets every body part anchored by the
  server in its average pose over that second. Why: every screen but the one simulating a resting ragdoll gets it
  through Roblox's network smoothing, which guesses between updates and snaps back on each (measured in Studio: the
  receiving side's torso wandered ~0.5 studs, limbs jumped 4-6 degrees a frame, while the simulating side lay still
  within 0.02; the same with the old bounce / joint settings, and whoever simulated it). Anchored parts aren't sent
  that way: every screen shows one still pose. Unfrozen at once by Ragdoll.start (on a limp body) / claim / fling /
  stop, so hits, yanks (the grapple), throws, the nuke, the lava, grabs (Carry.grab stops the ragdoll) and getting up
  all act on it the same frame; by a moving unanchored thing touching it (faster than 2 x RestFreezeSpeed: a player
  walking into it, a body landing on it); by the ground under it moving, losing CanCollide or going; or by the body
  being moved more than 0.5 studs (a teleport, a jail). Anchoring every part, not one per assembly: R15's root joint
  still moved the lower torso 0.17 studs. Tested in Studio: froze 1.9-5 s after going limp (its flight, then 1 s
  still), nothing moved while frozen (all 16 parts), on its own screen the freeze is one frame of 0.05 studs / 1.4
  degrees; a swat while frozen moved it within 1 frame; getting up while frozen stood up normally, nothing left
  anchored, the body its player's again; the noob froze ~3 s after a throw and got up by itself; the floor moved under
  it: unfrozen in 0.11 s; a ball rolled into it: 0.13 s; a dropped, frozen noob grabbed: carried. Not tested: two
  players (how it looks on another screen live), a real grapple yank (same path as the swat). Off: RestFreeze = false
  (one line). The RBLX_Ragdoll kit doesn't have it. Backup rule RestFreezeLoose 1.5 s (2.5 until 2026-10-16; 2026-10-15, after Brice's live
  clip: a thrown real player lying on the floor snapped its upper body up and down ~15 times a second on his screen,
  the same smoothing wobble, stronger over a real network): the torso alone slower than RestFreezeSpeed that long
  freezes it too, in case live limb speeds read too noisy for the main rule. Tested with Studio's
  IncomingReplicationLag 0.2: froze 1.86 s after going limp, nothing moved while frozen, a swat moved it after 0.022 s,
  0.07 studs at the freeze on its own screen; with the main rule forced off, the backup froze it once the torso had
  been slow 2.51 s. Brice (2026-10-15): the test noob doesn't act like a real player (the server simulates it): test
  ragdoll behaviour on your own character (DevSwatMe), with lag, and still say what only a live test can show.
- The ragdoll for other games: `Documents/RBLX_Creations/RBLX_Ragdoll` (Brice, 2026-10-14: "extract the code in which
  the physics for ragdolling works so we can implement it in a new game"; reusable scripts live in RBLX_Creations), as
  it went live (d295385): the core module (same code), Config, Flail (no CarryPoses), RagdollServer (falls + flailing
  from Server/Ragdolls), RagdollClient (startClient, Falls.local, Troll.local's stand-up blend); game attributes
  swapped for NoFallRagdoll / NoFlail / NoStandBlend. Its README: install, API, tests. A ragdoll fix here may belong
  there too.
