# Code: v2 map + obby + top room; item pedestals; grab / throw feel pass done (2026-10-13)
Detail: docs/DEVELOPER_NOTES.md "State" (every part's size and place), CLAUDE.md building rules,
archive/game-v1/README.md (v1's parts to bring back)

## Now
- Map built into the place by hand-run Studio scripts (Brice saves with Ctrl+S): lobby box + rooms, 10 rainbow
  levels, tower obby (tools/studio/build_tower_obby.luau) with a spiral up to the aqua top room + confetti.
- Item pedestals (Shared/ShopItems + Server/Shop.server.luau): Workspace.Shop has balloons (free), magic carpet
  (pass), bomb (product); pass / product Ids are 0. The items don't do anything yet.
- Ragdoll + grab / carry / throw back from v1 (no store: escapes start at 0). Studio test noob by the spawn.
- Grab / throw feel pass (Brice's list, docs/archive/GRAB_THROW_PROMPT.md) built and Play-tested with the noob:
  grab lunge + body glides in, carry walk calmer (hands and body bob together), hold Q / THROW / R2 to charge and
  let go to throw, the way the character faces, plain aim line, throw swing, no limb snap at release.

## Next
- Brice looks at the feel pass in Play (hold Q, tap Q, walk while carrying) and tunes numbers (GameConfig).
- Then: Brice's 2-player test; make the shop items work (carpet flight, balloons lift, bomb = ragdoll everyone),
  saves + progress, room contents (outfits, playtime rewards), look polish (colors, lava sea).

## Waiting on Brice
- Ctrl+S in Studio (map, obby, pedestals live only in the open place until saved).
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
