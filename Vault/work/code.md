# Code: v2 map + obby + top room; item pedestals; grab / throw reworked (2026-10-13)
Detail: docs/DEVELOPER_NOTES.md "State" (every part's size and place), CLAUDE.md building rules,
archive/game-v1/README.md (v1's parts to bring back)

## Now
- Map built into the place by hand-run Studio scripts (Brice saves with Ctrl+S): lobby box + rooms, 10 rainbow
  levels, tower obby (tools/studio/build_tower_obby.luau) with a spiral up to the aqua top room + confetti.
- Item pedestals (Shared/ShopItems + Server/Shop.server.luau): Workspace.Shop has balloons (free), magic carpet
  (pass), bomb (product); pass / product Ids are 0. The items don't do anything yet.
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
- Falls of 20 studs always ragdoll (client spots it exactly, server checks; measured jumps).
- The ragdoll is saved for other games: Documents/RBLX_Creations/RBLX_Ragdoll (README, module, Extras: falls /
  flail / fly, examples). Not a git repo; the game keeps its own copy.

## Next
- Brice looks at the balloons tool and the falls. His calls: re-center the 2 pedestals left by the spawn (Magic Carpet
  x 0, Nuke x 10)? The ~0.24 s mid-air pause when you go limp from your own fall (and the network steps others see):
  the fix is your own game running your body while limp from your own falls (not throws) = an exception to the
  "server-owned" hard rule, only if he says so.
- Then: Brice's 2-player test; make the other shop items work (carpet flight, bomb = ragdoll everyone), saves +
  progress, room contents (outfits, playtime rewards), look polish (colors, lava sea).

## Waiting on Brice
- Ctrl+S in Studio (map, obby, pedestals, the group room's door live only in the open place until saved).
- Pass / product Ids for the shop items (Creator Hub), when he wants them buyable live.
- His call: the thrower's screen can still hold the body still ~0.1-0.25 s right after release (the body goes from
  the thrower's physics to the server's). Removing it fully means letting the thrower's game run the first moment of
  the flight, which a cheater could abuse (breaks the "server-owned" hard rule): only if he asks.

## Watch out
- Project hard rule: own floors / code; colors and sizes from his reference photos are fine.
- Building rules in CLAUDE.md. Re-run the obby builder to change the obby (it rebuilds Workspace.Obby).
- No obby bot tests, no new test tools: screenshots + spot checks (Vault/memory/no-obby-bot-tests.md).
- The HUD look is another chat's job: the shop label / notices and the THROW button (+ its charge bar) are basic
  placeholders.
