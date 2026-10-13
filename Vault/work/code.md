# Code: v2 map + obby + top room; item pedestals; grab / throw reworked; own falls smooth (2026-10-13)
Detail: docs/DEVELOPER_NOTES.md "State" (every part's size and place), CLAUDE.md building rules,
archive/game-v1/README.md (v1's parts to bring back)

## Now
- Map built into the place by hand-run Studio scripts (Brice saves with Ctrl+S): lobby box + rooms, 10 rainbow
  levels, tower obby (tools/studio/build_tower_obby.luau) with a spiral up to the aqua top room + confetti.
- Item pedestals (Shared/ShopItems + Server/Shop.server.luau): a row of 4 by the green platform (bomb, magic
  carpet, 2 empty), balloons (group) in the group room, 4 empty ones in the playtime hall behind see-through walls
  (entrance + between rooms; they open after 5 / 10 / 15 / 20 min played, "Time Left" countdown on the glass);
  pass / product Ids are 0. Carpet and bomb don't do anything yet.
  Pedestal row + hall built in Edit: needs his Ctrl+S.
- Magic Carpet works: a hotbar item for owners (free in Studio); you sit on it with straight legs and fly where the
  camera looks while moving, jump rises, nothing pressed hovers; press its key again to get off.
- KILL EVERYONE works: a giant nuke falls down the tower's shaft, everyone else is blasted limp (buyer and bubbles
  spared). Free in Studio, "coming soon" live until the product exists.
- Outfit room: 26 podiums (built in Edit: Ctrl+S) with mannequins in catalog outfits; BUY (click / F) = Roblox's
  buy-everything prompt, Try On (E) dresses you, again takes it off. Tested in Play.
- Ragdoll + grab / carry / throw back from v1, reworked with Brice (2026-10-13; docs/GAME_DESIGN.md "Grab and
  throw, v2"), Play-tested with the Studio noob: click / tap / R2 swing (arms up, then down to clamp; nothing close =
  just the swing), body glides in, calmer carry walk, hold + let go throws where the character faces, plain aim line,
  throw swing, no limb snap at release; 120 s holds, holder-only timer, ESCAPE R$ 19 (free in Studio), no reset
  while held, 5 s pair block. No Q / E / prompt / THROW button.
- Getting up: you stay limp until you jump (once resting 1.5 s); limbs redraw at once; no throw trail.
- Reach 6, throws ~49 max (Brice: "too strong"); smooth flail waves; smoothed camera while limp (measured).
- Group room (Brice's group bbrriicceeWorks): see-through door opens for members only (join prompt otherwise), the
  Balloons pedestal inside: a hotbar item (1 = float up slowly, hanging straight, sliding out from under things; 1 =
  drop; lost on death). Door + moved pedestal built in Edit: needs his Ctrl+S. 1 s grab cooldown.
- Falls of 20 studs always ragdoll (client spots it exactly, server checks; measured jumps). Your own falls run on
  your own client (Brice OK'd the exception): no mid-air pause, measured; grab / knock while limp go back to the server.
  Falling out of the map while limp kills you (respawn 3 s); it used to leave you stuck with no body.
- The ragdoll is saved for other games: Documents/RBLX_Creations/RBLX_Ragdoll (README, module, Extras: falls /
  flail / fly, examples; has the own-falls change). Not a git repo; the game keeps its own copy.

## Next
- Ask Brice: what goes on the 6 empty pedestals (hall: the fly swatter once it's made in Blender), and whether the
  hall's playtime times (5 / 10 / 15 / 20 min, picked by the agent from his 5th photo) and a skip product suit him.
- Outfit room: 26 placeholder outfits (Shared/Outfits.luau) for Brice to swap; podium spacing (4 apart: mannequins
  stand shoulder to shoulder) is his call.
- Then: Brice's 2-player test (also how your own fall looks to the other player); a carpet icon for the hotbar, saves +
  progress, room contents (outfits, playtime rewards), look polish (colors, lava sea).

## Waiting on Brice
- Ctrl+S in Studio (map, obby, pedestals, the group room's door live only in the open place until saved).
- Pass / product Ids for the shop items (Creator Hub), when he wants them buyable live.
- His call: the thrower's screen can still hold a thrown body still ~0.1-0.25 s right after release (the body goes
  from the thrower's physics to the server's). Only throws now: own falls are fixed.

## Watch out
- Project hard rule: own floors / code; colors and sizes from his reference photos are fine.
- Building rules in CLAUDE.md. Re-run the obby builder to change the obby (it rebuilds Workspace.Obby).
- No obby bot tests, no new test tools: screenshots + spot checks (Vault/memory/no-obby-bot-tests.md).
- The HUD look is another chat's job: the shop label / notices and the THROW button (+ its charge bar) are basic
  placeholders.
