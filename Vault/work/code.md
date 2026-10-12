# Code: roadmap steps 1-18 built + tested; launch steps are Brice's (docs/LAUNCH_CHECKLIST.md) (2026-10-12)
Detail: docs/ROADMAP.md, docs/GAME_DESIGN.md, docs/DEVELOPER_NOTES.md

## Now
- Steps 1-3 committed: pastel tower shell, lobby at the bottom, warm-up stairs, 20 sections up the inside walls
  (10-piece kit incl. white vanishing stairs), corner landings, floating steps to the sky room with a spinning
  Rainbow Carpet display, the lava run out of a south lobby door (3 green-pad stages) to a Golden Carpet room.
  Prizes are the reference's; Brice didn't pick (swappable in MapConfig.SkyRoom / LavaRun .Prize).
- Step 5: lobby store pedestals, playtime rewards wall, group reward, outfits room with mannequins (looks only;
  names, prices, unlock times are the reference's until Brice sets ours: MapConfig.LobbyShop / PlaytimeRewards).
- Step 6: Brice's RBLX_UI kit in ReplicatedStorage; HUD (Starter Pack, Admin, Animations, Music) + windows, looks
  only; Playtime column in the player list.

- Steps 7-9: reusable ragdoll (ReplicatedStorage/Ragdoll), lava + falls ragdoll, grab (E prompt) / 6 carry poses /
  throw (Q, THROW button) with all the funny extras, escape button, throw counts. Decisions made overnight while
  Brice slept: docs/GAME_DESIGN.md "Decided by the agent overnight".

- Steps 10-15: items (slaps, hammer, coils, grapple, carpets, balloons), saves (Data), store (pedestal prompts,
  HUD buy buttons, receipts, Ragdoll Everyone, Escape), playtime rewards board, timed / pass carry poses.

- Step 18 + polish: sounds and music, leaderboards, badges, tips, celebrations, aim arc, clouds, lava texture,
  landscape lock, marketing/STORE_TEXT.md, tools/studio/photo_spots.luau.

## Next
- After Brice's launch steps: his 2-player test results, then the TODO ideas he picks.

## Waiting on Brice
- Create the passes and products in Creator Hub and paste each Id into src/ReplicatedStorage/Shared/Store.luau
  (until then: free test buys in Studio, "coming soon" live). Rewarded ads: enable them for the universe.
- Optional: Game Settings > Security > Enable Studio Access to API Services (to test saves in Studio).
- Group for the like & join reward: Store.GroupId (0 = anyone can claim).
- Badges: create them and paste Ids into src/ServerScriptService/Server/Badges.luau.
- Listen to the sounds and music (src/ReplicatedStorage/Shared/Sounds.luau) and swap any he doesn't like.
- Click-test the HUD windows (Starter Pack, Admin, Animations, Music): I couldn't click kit buttons via MCP.
- His look check of step 2; Ctrl+S in Studio (template Baseplate + SpawnLocation deleted there with his OK).

## Watch out
- Brice: no need to bot-test the obby (2026-10-12); spot checks only. Walk tests for doors / entrances still.
- Script Sync can lag a few seconds after file writes: check the Studio Source before starting Play.
- Stray empty folders from the first sync attempt: OneDrive\Documents\ServerScriptService and \ServerStorage.
