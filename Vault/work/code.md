# Code: roadmap steps 1-9 done (map, lobby, HUD, ragdoll, grab, throw), step 10 (items) next (2026-10-12)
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

## Next
- Brice's overnight ask: finish the whole roadmap to launch quality (Vault/memory/overnight-finish-standard.md).
  Step 10: Slap, Fire Slap, Ban Hammer.

## Waiting on Brice
- Click-test the HUD windows (Starter Pack, Admin, Animations, Music): I couldn't click kit buttons via MCP.
- His look check of step 2; Ctrl+S in Studio (template Baseplate + SpawnLocation deleted there with his OK).

## Watch out
- Brice: no need to bot-test the obby (2026-10-12); spot checks only. Walk tests for doors / entrances still.
- Script Sync can lag a few seconds after file writes: check the Studio Source before starting Play.
- Stray empty folders from the first sync attempt: OneDrive\Documents\ServerScriptService and \ServerStorage.
