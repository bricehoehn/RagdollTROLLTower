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
- Troll course (tools/studio/build_troll_course.luau, built in the place) out of the west cutout, turning north:
  616 studs, 13 sections, three green TROLL pads (boulder down the ramp, bubble pop, plank pop), an end box with
  the Poor Man's Carpet (free, half speed). Player list: Playtime minutes, highest first.
- Shop row of 4 by the green platform: KILL EVERYONE (a giant nuke falls, everyone else blasted limp), Magic Carpet
  (399, also free at the top room's middle), Fly Swatter (right-to-left slap: ~6 studs, limp),
  Grapple Hook (100 studs: a wall pulls you to it, a player gets yanked to you limp). Held items: bought, the pedestal
  says Equip for you and puts it in your hand; kept until you die (Brice: grab them from the pedestal). No grabbing on
  the carpet (someone already held comes along, and can be thrown); the grapple grabs with a click next to someone; a slap that lands: no more slaps ~4.7 s; the
  grapple in hand = no fall ragdolls. Carpet: fly where the camera looks at 80 studs/s, tips with it, jump rises, bobs at rest,
  smoke trail. Coils (Roblox's classic, 8 R$ each) on two pedestals against the lobby's east wall by the group room's
  doorway: red Speed (run 32), blue Jump (jump 18). Group room: balloons (members only,
  the glass and sign vanish for members). Pass / product Ids are 0 (free in Studio, "coming soon" live).
- Outfit room: 26 podiums, mannequins in placeholder catalog outfits (Shared/Outfits.luau); BUY (click / F) = one
  Roblox purchase of every item, E = Try On / Take Off.
- Playtime hall: 4 rooms behind see-through walls opening at 5 / 10 / 15 / 20 min played; the next wall shows its
  item, "Time Left to Unlock" and R$ 16 / WATCH AD (either opens it now; only rooms with an item). Room 1: the fly
  swatter (free till you die); rooms 2-4 empty. Ads only show once Roblox allows them (see Waiting on Brice).
- Ragdoll package for other games: Documents/RBLX_Creations/RBLX_Ragdoll (not git; has the own-falls change).

## Next
- Brice's look: outfits, podium spacing (4 apart), playtime times, nuke / carpet / swatter / grapple feel (numbers
  in GameConfig Swatter / Grapple; a yanked player slides a few studs past you).
- Items for playtime rooms 2-4 (Brice: Blender, from his references); a hotbar icon for the carpet; saves + progress; look polish (colors, lava sea).

## Waiting on Brice
- Ctrl+S in Studio (the map, obby, rooms, pedestal row, hall walls, outfit podiums, PlaytimePedestal1's item, the
  troll course, PoorCarpetPedestal and Art.PoorCarpet live only in the open place).
- The floor under the troll course (lava?): he decides later.
- Prices for the swatter + grapple (199 = placeholders) and the playtime skip (16); pass / product Ids (Creator Hub)
  when he wants them buyable live; his 2-player test (also how falls look).
- Ads: the WATCH AD button appears by itself once Roblox allows it: he's ID-verified + 2-step, the game is public
  with ~2,000+ visitors a month, and Creator Hub > Monetization > Ads > Settings has Rewarded Video serving on with
  the "Unlock Now" product (ShopItems PlaytimeSkip, its Id filled in).
- His call: the thrower's screen can hold a thrown body still ~0.1-0.25 s right after release (throws only).

## Watch out
- Project hard rule: own floors / code; colors and sizes from his reference photos are fine. Building rules in
  CLAUDE.md. No obby bot tests, no new test tools (Vault/memory/no-obby-bot-tests.md).
- The HUD look is another chat's job: the shop label / notices are basic placeholders.
