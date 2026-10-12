# Code: roadmap steps 1-18 built + tested in Studio; launch steps are Brice's (2026-10-12)
Detail: docs/ROADMAP.md, docs/GAME_DESIGN.md, docs/DEVELOPER_NOTES.md (code map), docs/LAUNCH_CHECKLIST.md

## Now
- Whole game built overnight (Brice asleep, "finish it, decide for me": Vault/memory/overnight-finish-standard.md):
  map + lobby, HUD (Brice's RBLX_UI kit), reusable ragdoll, grab / 7 carry poses / throw + funny extras + aim arc,
  escape, items (slaps, Ban Hammer, coils, grapple, carpets, balloons), Data saves, Store (passes / products,
  receipts), playtime rewards board + ads, Animations menu, outfits shop (live catalog), Admin panel, sounds +
  music, leaderboards, badges, tips, celebrations. Last code commit: 1c1aca1 (fixes from a background code review).
- Calls made for Brice: docs/GAME_DESIGN.md "Decided by the agent overnight". Prices / prize names = reference's.
- Tested in Studio with dummies (DevTools switches), phone layout (device simulator), regression: no errors.
  Not tested: 2 real players, saves / leaderboards (Studio API access is off), real purchases (Ids are 0).

## Next
- Brice's reply on the overnight work; then his 2-player test results; then TODO ideas he picks.

## Waiting on Brice (all in docs/LAUNCH_CHECKLIST.md)
- Create 12 passes, 4 products, 6 badges; paste Ids into Shared/Store.luau and Server/Badges.luau.
- Avatar Type R15; optional: Studio API access, rewarded ads, group Id (Store.GroupId).
- Listen to sounds / music (Shared/Sounds.luau); click every HUD window once; 2-player test; icon, thumbnails
  (marketing/STORE_TEXT.md, tools/studio/photo_spots.luau), publish.
- Ctrl+S in Studio (template Baseplate + SpawnLocation were deleted there with his OK).

## Watch out
- Project hard rule kept: own names / floors / code, no straight copy of Hug Tower (he asked "1-1"; told him why).
- Brice: no need to bot-test the obby; spot checks only. Script Sync can lag: check Studio Source before Play.
- Studio left in Edit, device simulator default. Stray empty folders: OneDrive\Documents\ServerScriptService,
  \ServerStorage (from the first sync attempt).
