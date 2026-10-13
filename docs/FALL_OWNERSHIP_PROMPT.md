# Prompt: your own falls run on your own game (Brice, 2026-10-13)

Brice OK'd it ("lets ... do 1 fix"): when a fall of your own makes you go limp, your body pauses mid-air ~0.24 s
because the server takes the body over from your client (measured: limp at y 39.6, frozen 0.24 s, then a 5.7-stud
catch-up). Fix: while you're limp from YOUR OWN fall, your own client keeps simulating your body. This is a written
exception to the hard rule "grab, throw and ragdoll are server-owned" (CLAUDE.md now says so). Throws, knocks (OOF),
drops (your carrier fell), the escape knock-over and anything another player causes stay server-owned.

## Read first
CLAUDE.md (the hard rules + the exception), docs/DEVELOPER_NOTES.md "State" ("Falls", "Getting up", "Smoothness"),
docs/STUDIO_TESTING.md (recipes: falls by teleport, the client recorder). Files: src/ReplicatedStorage/Ragdoll/init.luau
(start / stop / setOwner / watchOwners / the GetUp remote / startClient), src/ServerScriptService/Server/Ragdolls.luau
(fallLoop: the FallRagdoll remote + the server backstop), src/StarterPlayerScripts/Falls.local.luau (the client
trigger), Shared/GameConfig.luau Falls.

## Task
1. Ragdoll module: an option for Ragdoll.start, e.g. `Owner = player` (keep that player as the body's network owner
   while limp): skip setOwner(nil) and the Heartbeat re-claim for it, and make watchOwners leave it alone; everything
   else (joints, sockets, CanGetUp, Settle, stop, the tag) unchanged. Document it in the module's header.
2. Ragdolls.luau: the FallRagdoll request and the server backstop start the fall ragdoll with `Owner = player` (and
   don't re-claim). Keep the server's checks on the request. A later server-owned ragdoll on the same body (thrown
   while limp, knocked) must take the body back (Ragdoll.start without Owner claims it).
3. Measure in Play like before (teleport to y 60 in the open middle, x -6 z 6; record the client root Y each frame
   around the Ragdolled attribute): the 0.24 s freeze should be gone. Check get-up (Space after CanGetUp), being
   grabbed while limp, being thrown while limp from a fall (back to server-owned), letting go of the balloons high up.
   Other players' view of your fall needs Brice's 2-player test (Test > Clients and Servers > 2 Players).
4. Update the saved package too: C:\Users\Brice\Documents\RBLX_Creations\RBLX_Ragdoll (src/Ragdoll/init.luau =
   the game's copy, Extras.startFalls passes Owner, README "How it behaves"). Compile-check with loadstring in Edit.
5. Notes: DEVELOPER_NOTES (Falls), GAME_DESIGN (decision), code.md; commit as Brice; move this prompt to docs/archive/.

## Later (Brice: "we can move them later, we still got more to add")
- Re-center the two pedestals left by the spawn (Magic Carpet x 0, KILL EVERYONE x 10, z -17).

## Rules
- Brice's Play session left running may be stopped for tests (Vault/memory/stop-his-play-to-test.md).
- Never publish, never push; no AI attribution; test-only switches Studio-gated; numbers in GameConfig.
- Report to Brice short and plain: what changed, what was tested, what he should test.
