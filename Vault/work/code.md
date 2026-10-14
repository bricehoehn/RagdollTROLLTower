# Code: map + obby; shop items work (nuke, balloons; carpet, swatter, grapple grabbed from pedestals) (2026-10-13)
Detail: docs/DEVELOPER_NOTES.md "State" (every part's size and place), docs/GAME_DESIGN.md (decisions, the agent's
picks marked), CLAUDE.md building rules, archive/game-v1/README.md (v1's parts to bring back)

## Now
- Map, obby (tools/studio/build_tower_obby.luau), rooms, pedestals and outfit podiums are built in the place.
- Grab / carry / throw / ragdoll reworked with Brice (click / tap / R2, hold to throw, 120 s holds, ESCAPE R$ 19,
  5 s pair block, stay limp until jump); falls of 20 studs ragdoll (own falls on your own client: no pause); limp
  bodies flying through the air flail scared; falling out of the map kills you; 5 s spawn bubble = can't be grabbed
  or knocked (no words). Above heads: "N Trolls" = players who died because of you this life (hidden at 0); at 5, a
  red outline around your body till you die. The
  obby's white strips take 35% health per touch (Brice: 33%, not a kill).
- Shop row of 4 by the green platform: KILL EVERYONE (a giant nuke falls, everyone else blasted limp), Magic Carpet
  (399, also free at the top room's middle), Fly Swatter (right-to-left slap: ~6 studs, limp),
  Grapple Hook (100 studs: a wall pulls you to it, a player gets yanked to you limp). Held items: bought, the pedestal
  says Equip for you and puts it in your hand; kept until you die (Brice: grab them from the pedestal). Grabbing works
  on the carpet and with the grapple (a click next to someone); a slap that lands: no more slaps ~4.7 s; the
  grapple in hand = no fall ragdolls. Carpet: fly where the camera looks at 120 studs/s, tips with it, jump rises,
  smoke trail. Coils (Roblox's classic, 8 R$ each) on two pedestals against the lobby's east wall by the group room's
  doorway: red Speed (run 32), blue Jump (jump 18). Group room: balloons (members only,
  the glass and sign vanish for members). Pass / product Ids are 0 (free in Studio, "coming soon" live).
- Outfit room: 26 podiums, mannequins in placeholder catalog outfits (Shared/Outfits.luau); BUY (click / F) = one
  Roblox purchase of every item, E = Try On / Take Off.
- Playtime hall: 4 rooms behind see-through walls opening at 5 / 10 / 15 / 20 min played ("Time Left" countdown);
  its 4 pedestals are empty (the swatter went to the lobby row for sale, Brice 2026-10-13).
- Ragdoll package for other games: Documents/RBLX_Creations/RBLX_Ragdoll (not git; has the own-falls change).

## Next
- NEXT UP (Brice, 2026-10-13, after the context reset): a grab teleports the body into your arms instead of a smooth
  grab. Look at Carry.grab's weld (starts where the target stood, server sets the hold after G.PullIn) and
  Troll.local holdBody's client glide; find why it isn't smooth (test with the noob, measure frame by frame).
- Brice's look: outfits, podium spacing (4 apart), playtime times, nuke / carpet / swatter / grapple feel (numbers
  in GameConfig Swatter / Grapple; a yanked player slides a few studs past you).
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
