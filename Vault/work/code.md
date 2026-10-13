# Code: v2 map + obby + top room; item pedestals; ragdoll, grab and throw back (2026-10-13)
Detail: docs/DEVELOPER_NOTES.md "State" (every part's size and place), CLAUDE.md building rules,
archive/game-v1/README.md (v1's parts to bring back)

## Now
- Map built into the place by hand-run Studio scripts (Brice saves with Ctrl+S): lobby box + rooms, 10 rainbow
  levels, tower obby (tools/studio/build_tower_obby.luau) with a spiral up to the aqua top room + confetti.
- Item pedestals (Shared/ShopItems + Server/Shop.server.luau): Workspace.Shop has balloons (free), magic carpet
  (pass), bomb (product); pass / product Ids are 0. The items don't do anything yet.
- Ragdoll + grab / carry / throw back from v1 (no store: escapes start at 0). Studio test noob by the spawn.
  Tested in Play: grab (E), throw (Q), noob ragdolls and gets back up.

## Next
- NOW: the grab / throw feel pass, docs/GRAB_THROW_PROMPT.md (Brice: "write yourself a prompt, get ready for context
  roll over, then after rollover you start working"): grab lunge, smooth carry walk, throw where the character faces,
  hold-to-charge throw on release, plain aim line, no twitch on release.
- Then: Brice's 2-player test; make the shop items work (carpet flight, balloons lift, bomb = ragdoll everyone),
  saves + progress, room contents (outfits, playtime rewards), look polish (colors, lava sea).

## Waiting on Brice
- Ctrl+S in Studio (map, obby, pedestals live only in the open place until saved).
- Pass / product Ids for the shop items (Creator Hub), when he wants them buyable live.

## Watch out
- Project hard rule: own floors / code; colors and sizes from his reference photos are fine.
- Building rules in CLAUDE.md. Re-run the obby builder to change the obby (it rebuilds Workspace.Obby).
- No obby bot tests, no new test tools: screenshots + spot checks (Vault/memory/no-obby-bot-tests.md).
- The HUD look is another chat's job: the shop label / notices and the THROW button are basic placeholders.
