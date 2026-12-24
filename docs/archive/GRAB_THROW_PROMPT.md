# Prompt: grab and throw feel pass (Brice, 2026-10-13)

Brice played with the restored grab / throw (v1 code, test noob by the spawn) and wants it to feel better. His words:
"clicking should have an animation where both your arms lunge to grab someone. then you're holding them. now as you
walk I'm noticing your arms bobbing up and down and the character stays completely still, it looks odd. not sure if
we should slow down my character's arms or make the character bob with the arms? idk? regardless, let's make it look
smoother there. also when throwing, the throw should throw in the direction of the character facing, not where the
camera is facing. let's also dial in: as you initially throw, the thrown body kinda has a little twitch, it doesn't
seem like a smooth throw from your hands to throwing him. lastly I'd like it to throw on release, not when you click.
and there be a strength dial up, and the current rainbow looking shadow that tells the player where the player will
be thrown should be a regular almost clear line showing their direction as it is now, and the max should be about what
it is now, and holding for a shorter or longer duration should make the distance further or not."

## Read first
CLAUDE.md (hard rules: grab / throw / ragdoll are server-owned, every action on touch + keyboard + gamepad),
docs/DEVELOPER_NOTES.md "State" (the restored files), v1's code map archive/game-v1/docs/DEVELOPER_NOTES.md
"Grab, carry, throw", docs/STUDIO_TESTING.md (the test noob, Dev switches). Files: src/ServerScriptService/Server/
Carry.luau, Throw.luau, Ragdolls.luau; src/ReplicatedStorage/Ragdoll/init.luau, Shared/GameConfig.luau,
Shared/CarryPoses.luau; src/StarterPlayerScripts/Troll.local.luau (poses are written to joint .Transform in
PreSimulation after Roblox's Animator; the aim arc; the THROW button on the RBLX_UI kit).

## Tasks
1. Grab lunge: when you grab (E / tap / X), both arms lunge forward to grab, then settle into the hold. Everyone
   sees it (a server time attribute, e.g. GrabAt on the carrier, drives a short client pose overlay like v1's
   SwingAt). The held body should come into the arms smoothly, not snap.
2. Walking while carrying looks odd: the carrier's arms bob up and down while the held body stays still. Suspected
   cause (confirm first): the walk animation bobs the carrier's torso (and the arms on it) but the held body is
   welded to the HumanoidRootPart, which doesn't bob. Fix so they move together and it reads smooth: e.g. cancel /
   soften the torso's walk bob while carrying, or make the held body follow the torso (a client-side visual offset
   from the carrier's torso), or both. Pick what looks best in a recording; keep it cheap (every client, every carry).
3. Throw direction: the way the carrier's character faces (HumanoidRootPart look vector), not the camera. No camera
   pitch lift either.
4. Throw on release with a strength charge: hold Q / hold the THROW button / hold R2 to charge, release to throw.
   Strength grows with hold time (e.g. 30% at a tap to 100% after ~1.2 s, then holds at max); max = today's throw
   (GameConfig.Throw Speed 80 / Up 78, SUPER throws still possible). The client sends the strength (0..1); the server
   clamps it and keeps owning the throw. Charging shows on the THROW button (a fill / dial) for touch players too.
5. Aim line: replace the rainbow dot arc with a plain, almost clear line along the throw path (same physics as the
   server's throw) that grows with the charge, max = today's arc. Visible while carrying.
6. Smooth release: the thrown body twitches at the moment of the throw. Suspected causes (measure first: record the
   body's position / joints every frame around the release with the noob): the CarriedPose ending a frame before the
   ragdoll takes over, the weld going away and network ownership snapping back (Carry.letGo -> Throw.launch re-claims
   and re-flings on the next Heartbeat), the body starting from the hold spot with a velocity jump. Make it read as
   one motion from the hands: e.g. a short throw swing on the carrier, keep the body server-owned through the
   release, give it its velocity before the weld goes, ragdoll it in the same frame.

## Rules for this work
- Server-owned: clients only request (Grab, Throw with strength); the server checks range, cooldowns, state, clamps.
- Touch, keyboard / mouse and gamepad all work (hold-to-charge on the touch button and R2 too).
- Test in Studio Play with the test noob (E, hold / release Q, DevDummyGrab to be carried); record frames to check the
  twitch is gone; screenshots for Brice (he's often on Chrome Remote: send them with SendUserFile). No bot obby runs.
- Numbers in GameConfig (charge time, min strength, line look). Update docs/DEVELOPER_NOTES.md, docs/GAME_DESIGN.md
  (his decisions above), Vault/work/archive/code.md; commit as Brice; move this prompt to docs/archive/ when done.
