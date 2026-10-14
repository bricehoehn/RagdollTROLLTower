# Code: map, tower obby, troll course, shop items, playtime hall with R$ / ad skips (2026-10-13)
Detail: docs/DEVELOPER_NOTES.md "State" (every part's size and place), docs/GAME_DESIGN.md (decisions, the agent's
picks marked), CLAUDE.md building rules, archive/game-v1/README.md (v1's parts to bring back)

## Now
- Map, tower obby (tools/studio/build_tower_obby.luau), rooms, pedestals, outfit podiums: built in the place.
- Grab / carry / throw / ragdoll with Brice: click / tap / R2 (range 8), hold to throw (exactly where you face),
  120 s holds, ESCAPE R$ 19, 3 s pair block; limp until jump, 2 s at the earliest, a smooth stand-up on every
  screen; a thrown body goes back to its own player once still; own falls on your own client; scared flailing;
  steady limp camera. Above heads "N Trolls" (deaths you caused this life); at 5 a red outline. Obby strips 35%.
- Troll course (tools/studio/build_troll_course.luau) out of the west cutout, north, then east at the plank bridge
  (an L): 636 studs, 13 sections, swings on ropes from a frame, three green TROLL pads (boulder down the ramp,
  bubble pop, plank pop), an end box with the Poor Man's Carpet (free, 26 studs/s).
- Coil course (tools/studio/build_coil_course.luau): purple, out of the north exit, east then north (an L); a conveyor
  belt (its pad runs it backward) and a sweeper bar (its pad spins it fast); free Speed + Jump Coil in its end box.
  Coils are worn around the right arm (no hold pose).
- Arena (tools/studio/build_arena.luau): a round green floor 72 across north of the coil course's start, a green
  walkway to it, an ARENA arch; fights are the normal grab / throw. Player list: Playtime as H:MM:SS (text: may not rank by time).
- Shop row: KILL EVERYONE, Magic Carpet (399; free in the top room; 80 studs/s, bobs at rest, no grabbing while
  flying but held people come along), Fly Swatter, Grapple Hook; coils (8 R$) by the group room; held items are
  taken from pedestals and kept till death. Pass / product Ids are 0 (free in Studio, "coming soon" live).
- Playtime hall: walls open at 5 / 10 / 15 / 20 min; the next wall shows its item, the time, R$ 16 and WATCH AD
  (rewarded ad; hidden until Roblox allows ads). Rooms: fly swatter, jump coil, speed coil, rusty
  grapple (50 studs, 5 s); every closed wall shows its own timer.
- Outfit room: 26 podiums (placeholder outfits); BUY = one bulk purchase, E = Try On, a RESET pillar puts your own look back. Group room: balloons.

## Next
- Brice runs the troll course and the playtime walls; his look at outfits, playtime times, item feel.
- A hotbar icon for the carpet; saves + progress.

## Waiting on Brice
- Ctrl+S in Studio: the map, obby, rooms, pedestals, outfit podiums, PlaytimePedestal1's item, the troll course,
  PoorCarpetPedestal and Art.PoorCarpet, Art.RustyGrapple and PlaytimePedestal2-4's items, the coil course and its two coil pedestals, the arena, the darker tower colors live only in the open place.
- The floor under the troll course (lava?): later. Prices: swatter + grapple (199), playtime skip (16); pass /
  product Ids when he wants them live; his 2-player test.
- Ads need: him ID-verified + 2-step, the game public with ~2,000+ visitors a month, Creator Hub > Monetization > Ads
  > Settings: Rewarded Video serving on with the "Unlock Now" product (ShopItems PlaytimeSkip, Id filled in).
- His call: the thrower's screen can hold a thrown body still ~0.1-0.25 s right after release (throws only).

## Watch out
- Hard rule: copy the trend, never the games (own layouts; colors / sizes from his photos are fine). Study his
  reference photos element by element first (Vault/memory/study-his-reference-photos.md). No obby bot tests.
- The ragdoll copy in Documents/RBLX_Creations/RBLX_Ragdoll lacks 2026-10-13's changes (camera, hand-back, settle
  fix; GetUpDelay 0 is TROLL's own). The HUD look is another chat's job.
