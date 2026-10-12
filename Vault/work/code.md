# Code: game built; tower redone to Brice's reference photos; launch steps are Brice's (2026-10-12)
Detail: docs/ROADMAP.md, docs/GAME_DESIGN.md, docs/DEVELOPER_NOTES.md (code map), docs/LAUNCH_CHECKLIST.md

## Now
- Whole game built overnight (Brice asleep, "finish it, decide for me": Vault/memory/overnight-finish-standard.md):
  map + lobby, HUD (Brice's RBLX_UI kit), reusable ragdoll, grab / 7 carry poses / throw + funny extras + aim arc,
  escape, items, Data saves, Store, playtime rewards + ads, Animations menu, outfits shop, Admin panel, sounds +
  music, leaderboards, badges, tips, celebrations. Calls made for Brice: docs/GAME_DESIGN.md "Decided by the agent".
- Tower redo from Brice's 11 top-down reference photos (prompt: docs/archive/TOWER_REDO_PROMPT.md): reference
  palette (Shared/Palette.luau), 84 wide inside (was 120), walls banded inside + out, 2 walls per section with
  corner landings, small pieces with gaps growing 4 -> 6.2 studs, sun overhead + one Atmosphere (the place's
  template Atmosphere/Bloom were stacking a grey haze), lobby re-laid out (shop ring around the spawn, chevrons to the
  stairs, outfits row on the east wall). Brice saw it: "it looks fine".
- Tested in Studio: overnight features with dummies + phone layout; the redo by screenshots (no script errors).
  Not tested: 2 real players, saves / leaderboards (Studio API access is off), real purchases (Ids are 0). The last
  tweak (Gap.Hard 7 -> 6.2, Pads zig-zag 4 -> 3) shows on the next Play.

## Next
- Brice's reactions to the new tower in Play; then his 2-player test; then TODO ideas he picks.

## Waiting on Brice (all in docs/LAUNCH_CHECKLIST.md)
- Create 12 passes, 4 products, 6 badges; paste Ids into Shared/Store.luau and Server/Badges.luau.
- Avatar Type R15; optional: Studio API access, rewarded ads, group Id (Store.GroupId).
- Listen to sounds / music; click every HUD window once; 2-player test; icon, thumbnails (marketing/STORE_TEXT.md,
  tools/studio/photo_spots.luau), publish. Ctrl+S in Studio.

## Watch out
- Project hard rule kept: own floors / code; palette and size taken from the photos (not art).
- No obby bot tests, no new test tools: screenshots + spot checks (Vault/memory/no-obby-bot-tests.md).
- Script Sync can lag: check Studio Source before Play. Stray empty folders: OneDrive\Documents\ServerScriptService,
  \ServerStorage (from the first sync attempt).
