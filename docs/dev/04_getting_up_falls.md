# Ragdoll Troll Tower code map: Getting up, falls, flailing, smoothness, falling out of the world

One page of DEVELOPER_NOTES.md (the index: DEVELOPER_NOTES.md next to dev/). Keep it current: replace stale text instead of appending history.

## Getting up, falls, smoothness

- Getting up (`ReplicatedStorage/Ragdoll`): a Settle ragdoll waits MinTime (every ragdoll here: Falls.MinTime /
  Throw.MinTime 0.5; the nuke too), then for the body to rest SettleHold 0.5 plus Settings.GetUpDelay (0 here): 1 s at
  the earliest (Brice, 2026-10-14: "make it 1s"; 2 s before, from 2026-10-13's "too long, make it like 2 seconds", and
  3.2 / 4.2 before that; tested: CanGetUp 1.02-1.03 s after going limp in a fall); then NPCs stand up and players get CanGetUp = true and stay limp until they jump, or stand up by
  themselves Settings.AutoGetUp 7.5 s after going limp (Brice, 2026-10-14: "auto stand up from ragdoll after 10
  seconds", 2026-10-15: "make auto stand 15 seconds", 2026-10-16: "7.5 seconds"; tested 2026-10-15: a swat, no jump: up by itself at 15.05 s,
  frozen from 1.94 s, nothing left anchored; counted from the latest knock; carried bodies aren't Settle ragdolls, so holds are untouched; tested: a
  fall, no jump: CanGetUp at 2.1 s, up by itself after 10.04 s limp, Running) (Ragdoll.startClient sends UserInputService.JumpRequest to the folder's GetUp RemoteEvent; the server checks
  CanGetUp). Troll.local shows "Press Space / Tap jump / Press A to get
  up". Ragdolled bodies also carry the tag Ragdolled: when it goes, every client nudges the body's joints for one frame
  (a client doesn't re-pose a body it doesn't simulate: the noob kept its limp arms ~0.5 s after getting up).
  The settle loop stops as soon as the body is up or limp again (it used to finish its 0.1 s wait and set CanGetUp
  back on after getting up). Standing up looks smooth on every screen (Brice: "a smooth look for both the player and
  those watching"): the server still stands the body up in one step (root part upright, joints on), and
  Troll.local's standUp blends every joint over Falls.StandBlend 0.5 s from the last limp frame (Moves.limp: each
  part's spot, kept while limp) to its pose now; the root joint is blended in the world, from where the lower torso
  lay to where it stands on the root part, turning the same way round every frame (turnLerp: a body face down turns
  ~180 degrees, and CFrame:Lerp's shortest way flipped sides mid-blend: an 80-degree jump in one frame). The camera
  glides from the lying body to where Roblox's camera follows a standing character (Ragdoll CAMERA_HANDBACK 0.5 s)
  before handing back (it jumped ~2 studs). Tested: my torso rose 0.67 -> 3.47 over 0.5 s, turning 540 deg/s at
  most (the expected peak for 180 degrees), twice; the noob watched from my screen: 362 deg/s at most, joints at
  rest after.
- Falls (`Server/Ragdolls` fallLoop + `StarterPlayerScripts/Falls.local.luau`, GameConfig.Falls): limp mid-air once
  you've dropped RagdollHeight (20) studs below your highest point since leaving the ground while falling faster
  than FallingSpeed (40). Your client watches its own fall (exact) and fires FallRagdoll(cframe, velocity); the server
  checks it (within 40 studs of its view, falling) and ragdolls you with `Owner = player` (Brice OK'd the exception
  to "server-owned", 2026-10-13): your own game keeps simulating your limp body, so there's no mid-air pause (the
  server taking it over paused it ~0.24 s; measured after: the fall speed carries on frame to frame). The body gets
  RagdollSelf = true; your client puts your humanoid in Physics while you're Ragdolled (`Ragdoll.startClient`;
  without it the humanoid went Landed / Running mid-air and braked the fall 90 -> 30 studs/s). Since 2026-10-15 it
  stays in Physics every frame while limp (keepPhysics: the server's Heartbeat for bodies it simulates, the player's
  PreSimulation for their own): in any other state a limp humanoid stands up and walks with its joints off (Brice:
  after a swatter hit someone looked "ragdolled ... like theyre falling" while walking, every screen saw it, and the
  swatter then did nothing to them). Physics used to be set once, when the body went limp; the body moves between
  the server and its player while limp and a state from the other side can come with it (suspected cause: not seen in
  Studio; tested: a forced Running on the server-simulated body was back to Physics the next frame, on the
  player-simulated one too; getting up by Space and by AutoGetUp, swatted off a carpet: all normal) and flails your limbs
  (`Shared/Flail` from Falls.local; the server's pull didn't reach a body it doesn't simulate). Anything
  another player causes takes the body back to the server: a knock (`Ragdoll.start` without Owner) or `claim`; a grab
  stands you up first (`Carry.grab` -> `Ragdoll.stop`), so the throw after it is server-owned as before. The server
  also checks on its own as a backstop, also with Owner (it sees you ~16 studs late; its humanoid state is useless for
  a player's character: it read "Climbing" all the way down).
- Flailing (Brice, 2026-10-13: falling limp looked stiff; "arms and legs kind of swing like someone naturally would
  do as they fall and they're scared"): nothing bends a body in free fall, so it kept its standing pose (the old
  spin waves barely moved it: under 1 rad/s against the joints' friction). `Shared/Flail`: while a limp body flies
  faster than Flail.MinSpeed (18; until below RelaxSpeed 10), each R15 joint (shoulders, elbows, hips, knees, neck,
  waist) gets a soft AlignOrientation (child part "FlailAlign", TwoAttachment from the joint's own rig attachment to
  a "FlailTarget<joint>" attachment on the parent, ReactionTorque on, Flail.Torque 2000, Response 50) toward a
  scared pose on a wave (arms flung up and windmilling, legs kicking, head back; Flail.Speed 9). The joints' limits
  still win (the joint upgrade's: shoulders 110, hips 40, elbows 20, knees 5 degrees). Flail.relax switches them
  off: landed, got up (Server/Ragdolls on Ragdoll.Changed off), carried, or simulated elsewhere. Rigs without the joint
  upgrade keep spin waves. Tested in Play (a 200-stud own fall): limbs moved 15-22 degrees per 0.1 s (8-15 at Torque
  400 / Response 25), switched off on landing; a picture frozen mid-air (gravity off on my screen) showed arms up,
  legs apart. Not tested: a server-simulated body (a throw) flailing, a 2-player view.
  Looks to compare (Brice, 2026-10-21: "more ragdoll-y as it falls"): GameConfig.Flail.Style "Pose" (the above, until
  2026-10-21 the default; now "Natural", below), "Loose" (the same pose pulled softly: LooseSpeed 5, LooseTorque 500, LooseResponse 12) or "Wind" (no
  pose: each limb gets air drag against its own motion, Drag 0.0045 x speed squared x mass, hands / feet 1, lower
  limbs 0.8, upper 0.6, head 0.3, plus a sideways Wobble 0.25; the torso takes the total back at the drag's weighted
  centre, so the fall keeps its speed and the drag can't flip the body head first). Studio: workspace attribute
  DevFlail = "Pose" / "Loose" / "Wind" switches live. Tested 2026-10-21 own spawn drop: all land in 2.0 s; Wind keeps
  the head up (0.4-1.0; before the centre fix it went head first, -1.0), hands rise above the shoulders. Not tested: a
  thrown (server-simulated) body with Wind, 2 players.
  "Natural" (Brice, 2026-10-21: "i want it to ragdoll as it falls and look natural"): no pose; while flying the joints'
  friction drops to Flail.Friction 6 (hips / knees / ankles LegFriction 12; 2 / 8 until Brice found it too loose; each socket's own kept in attribute
  FlailFriction, put back on landing), the torso eases (TumbleEase 1.5) toward a slow turn on a drifting axis (Tumble
  1.2 rad/s), and Wind's drag runs with the legs at LegDrag 0.35, never harder than at DragCap 110 studs/s (uncapped,
  a 330-stud drop's 360 studs/s folded the legs up to chest height). Tested 2026-10-21 own spawn drop: hands above the
  shoulders, feet under the body, body leans slowly (up 0.75-0.98), lands in 1.9 s.
  Landing (Brice, 2026-10-21: "slightly less bounce"): the body slowing by Impact 40 studs/s in one frame along its
  way = a hit: the ragdoll's own joint friction back and no tumble for ImpactHold 1 s (a throw or knock speeds it up,
  so it doesn't count). Tested spawn drop: skid after landing 60 -> 13 studs/s, bounce ~1 stud, still 0.5 s after.
- Smoothness (measured frame by frame with the noob in Play, 2026-10-13): flying ragdolls move their limbs smoothly
  (now the flailing pull above; before it, eased spin waves: the old random 22 rad/s kicks every 0.12 s doubled the
  limb twitch). Your camera follows a smoothed point while you're limp
  (`Ragdoll.startClient`; a "RagdollCameraFocus" part under the camera is the CameraSubject): it moves on at the
  body's reported speed (which only changes at each network step) and closes in on the torso at CAMERA_FOLLOW 6 / s,
  never getting ahead of the torso along its motion (was an alpha-beta filter on the torso: Brice, 2026-10-13, "your
  player camera kind of twitches"; then "when ur falling and hit the ground ur camera goes under the map for a
  second": a point still carried on by the fall's speed went 3.4 studs into the floor; tested after: drops from 60
  and 120, the camera stayed above y 3.7, the point at most 0.5 under the torso). While your own game simulates the body (RagdollSelf:
  your own falls, the spawn drop) the point sits on the torso itself (a gap left from before closes over ~0.3 s):
  Brice, 2026-10-21, saw the spawn drop "studdery"; a body moves in whole 240 Hz physics steps, never in between, so
  the trailing point let it bob ~0.18 studs on screen every frame at any fall speed (capping the fall at 100 studs/s
  didn't help: "just falls slower"); locked, 0.000 over 351 limp frames incl. the landing bounce, camera back on the
  Humanoid after getting up. Measured on a thrown body
  (server-simulated, ~15 steps a second in Studio): the torso's step changed up to 2.1 studs from one frame to the
  next, the camera's 0.14. The body itself shows those steps on your screen while it slides (6-9 frames over 10
  degrees a throw). Self-flown throws (GameConfig.Throw.SelfFly, Brice OK'd the rule change 2026-10-21 after a
  300-ping throw looked "super studdery"; Server/Throw + Falls.local): a thrown player's body goes to their own game
  the frame after the launch (Ragdoll.giveTo) with remote ThrowSelf(token, velocity, spin); their game launches it
  once it simulates it (RagdollSelf and torso ReceiveAge 0) and answers ThrowSelf(token); no answer in SelfTimeout
  1.5 s = the server claims and flies it. Until the answer the body knocks nobody; after it, only while it stays within
  launch speed x t + gravity + SelfSlack 12 studs of the launch and no faster, else the server claims it back. The
  held end's ThrowLead is steered by their game (the server stops setting it). Admin powers, slaps and swatter hits
  go through Throw.fly too. NPC targets: the server, as before. Tested 2026-10-21 Studio with 0.2 s lag, noob throws
  me: handed over at 0.01 s and never taken back (2.6 s), on my screen steady 1-2 studs a frame from the first frame
  (before, no lag: still ~0.25 s, then a 4.8-stud jump, then ~16 Hz pulses). Not tested: a self-flown body knocking
  someone over (a moved dummy goes limp first), 2 real players, the thrower's view (it may hang a moment longer).
  SelfFly is OFF since 2026-10-21 (live for one publish, a4ddc3f): Brice saw the bodies he threw "suuuper jitery"
  (their game -> server -> his: twice the network). Instead: smooth copies (BodyCopy.local, GameConfig.Smooth).
  Since 2026-10-21 (Brice: "no jitter, clean ragdolling" for the viewer and the one ragdolled, "sure do it"): the
  server keeps every thrown or knocked body until it gets up (Ragdoll Settings.HandBack = false: each owner switch
  stalled the body on other screens, then jumped it), and every screen, theirs too, shows each limp body it doesn't
  simulate as a local look-alike (the character cloned, scripts / sounds / joints / effects / tags stripped, anchored,
  no collisions, in Workspace.BodyCopies; the real parts hidden, re-hidden after Roblox's camera script, which showed
  your own body for a frame when you were thrown) from the moment it goes limp until it is frozen at rest. The copy
  plays the body's network updates as a timeline Delay 0.1 s behind the newest: each update's time = the last one's +
  how far it moved / the faster of their two speeds (over TimeBySpeed 4 studs/s; slower: when it arrived), nudged
  Drift 0.2 of the way back to real time; the clock runs up to 25% faster / slower (CatchUp 1.5) to stay Delay behind
  and jumps if over MaxBehind 0.5. Between two updates it glides on a curve through both with their speeds (slow:
  straight); past the newest it carries on along the arc (gravity, spin, at most Ahead 0.3 s; meeting a wall or floor
  it slides along it, at most Clearance 1 off). The copy moves with the timeline's speed (its own momentum carried it
  past walls the timeline stopped at, then pulled it back) and eases onto its place (Follow 25/s fast, FollowSlow 8
  /s slow, by speed up to FastSpeed 20; limbs Pose 20/s); frozen at rest, it settles onto the body over Blend 0.25 s
  and the real one shows. Over MaxGap 15 studs off it jumps (a teleport). Head tags, stars and pop-ups (PlayerGui
  BillboardGuis on the body's parts) move onto it, and so do Roblox's name and health bar over another player's head
  (the real Humanoid's DisplayDistanceType / HealthDisplayType go to the copy's, the real one's are off until the
  copy ends; Brice's live clip, 2026-10-21: the name stayed at the thrower's arms, then hopped about the flying copy);
  for your own body an ObjectValue "SmoothTorso" points Ragdoll's camera at it. Throws: Server/Throw fires remote Launch(character, torso CFrame, velocity, spin) to every screen; the
  timeline restarts at once on that exact arc (LaunchAhead 1.5 s; not Delay behind: it sat still in the thrower's arms
  that long) and ignores updates until the body has left the launch spot on that screen by LaunchWait 2 studs (or
  LaunchHold 1 s). Studio: workspace attribute DevSmooth = false / true. Probe: tools/studio/body_copy_probe.luau.
  Tested 2026-10-21 Studio, 0.2 s lag, 3-4 throws each: thrown by the noob, the biggest frame-to-frame change 0.33-0.59
  studs (before: 1.2-2.2 in the first frames), the copy ends 0.00-0.07 off the frozen body, frozen 1.8-2.8 s after
  the throw, gets up; throwing the noob into the open, 0.39-0.44; into the base's wall a few studs away, one snap of
  1.1-1.3 at the hit (its updates say it hit the wall only after the copy flew on: 0.2 s late). Copy lag behind the
  body: median 0.08-0.18 s. Not tested: 2 real players, real 150-300 ping bursts, fire / smoke on the real torso (it
  stays on the hidden body: a little off the copy). Seen once in Studio: a server-kept body lying on flat ground crept
  0.3-2.6 studs/s for 7 s and never froze (its copy follows it; other runs froze in 1.5-3 s).
  Hand-back (Ragdoll Settings.HandBack, off since 2026-10-21; Brice OK'd the rule change): once the body had landed
  and was under HandBackBelow 2 studs/s for two checks in a row (0.2 s), its own player simulated it (RagdollSelf).
  With it the server sent its pose (Ragdoll RemoteEvent Pose) and the player's game put every part there the frame
  it took over; for HandBackGuard 1 s a torso more than HandBackDrift 4 studs from the hand-back spot went back to
  the server (state.kept). Live (Brice's clip, 150 ping) that stopped the second fling but a small pop stayed: why
  it's off. The code stays for a switch back.
- Known: right after release the thrower's screen can hold the body still for ~0.1-0.25 s (the body goes from the
  thrower's physics to the server's; Studio Play solo shows it most, server physics arriving ~15 times a second
  there). Measured in Play, 2026-10-13.
- Falling out of the world while limp kills you (`Ragdoll`: losing the Head, torso or HumanoidRootPart while limp sets
  Health 0; RequiresNeck is off while limp, so Roblox didn't, and the body lay there with no parts, no respawn and no
  working reset). Measured in Play, 2026-10-13: own fall and thrown off the map both died as the parts went
  (FallenPartsDestroyHeight -500) and respawned 3 s later (Players.RespawnTime).
