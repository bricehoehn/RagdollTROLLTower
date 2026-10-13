# Code: map + obby; shop items work (carpet, nuke, balloons); swatter + grapple on sale, no item code yet (2026-10-13)
Detail: docs/DEVELOPER_NOTES.md "State" (every part's size and place), docs/GAME_DESIGN.md (decisions, the agent's
picks marked), CLAUDE.md building rules, archive/game-v1/README.md (v1's parts to bring back)

## Now
- Map, obby (tools/studio/build_tower_obby.luau), rooms, pedestals and outfit podiums are built in the place.
- Grab / carry / throw / ragdoll reworked with Brice (click / tap / R2, hold to throw, 120 s holds, ESCAPE R$ 19,
  5 s pair block, stay limp until jump); falls of 20 studs ragdoll (own falls on your own client: no pause); falling
  out of the map kills you; 5 s spawn bubble = can't be grabbed or knocked (no words).
- Shop row of 4 by the green platform: KILL EVERYONE (a giant nuke falls, everyone else blasted limp), Magic Carpet
  (hotbar item: sit and fly where the camera looks, jump rises), Fly Swatter + Grapple Hook (Blender chat,
  2026-10-13: passes, R$ 199 placeholders; buying only sets OwnsFlySwatter / OwnsGrappleHook: no item code yet).
  Group room: balloons (members only, the
  glass and sign vanish for members). Pass / product Ids are 0 (free in Studio, "coming soon" live).
- Outfit room: 26 podiums, mannequins in placeholder catalog outfits (Shared/Outfits.luau); BUY (click / F) = one
  Roblox purchase of every item, E = Try On / Take Off.
- Playtime hall: 4 rooms behind see-through walls opening at 5 / 10 / 15 / 20 min played ("Time Left" countdown);
  its 4 pedestals are empty (the swatter went to the lobby row for sale, Brice 2026-10-13).
- Ragdoll package for other games: Documents/RBLX_Creations/RBLX_Ragdoll (not git; has the own-falls change).

## Next
- Brice's look: outfits, podium spacing (4 apart), playtime times, nuke / carpet feel.
- Fly swatter + grapple hook item code (models ready: ServerStorage.Art.FlySwatter / GrappleHook, built from his
  photos; model origin = the hand grip; swatter 3.5 long, paddle up (+Y), flat facing +-Z; grapple barrel points
  -Z (its LookVector), Grapple_Hook is its own MeshPart so it can fly out on a rope; Troll.local already reads
  GrappleAt). What each does: ask Brice. Sizes / pieces: docs/BLENDER.md.
- Items for the 4 empty playtime pedestals; a hotbar icon for the carpet; saves + progress; look polish (colors, lava sea).

## Waiting on Brice
- Ctrl+S in Studio (the map, obby, rooms, pedestal row, hall walls, outfit podiums live only in the open place).
- Prices for the swatter + grapple (199 = placeholders); pass / product Ids (Creator Hub) when he wants them
  buyable live; his 2-player test (also how falls look).
- His call: the thrower's screen can hold a thrown body still ~0.1-0.25 s right after release (throws only).

## Watch out
- Project hard rule: own floors / code; colors and sizes from his reference photos are fine. Building rules in
  CLAUDE.md. No obby bot tests, no new test tools (Vault/memory/no-obby-bot-tests.md).
- The HUD look is another chat's job: the shop label / notices are basic placeholders.
