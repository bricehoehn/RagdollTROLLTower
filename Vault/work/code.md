# Code: the whole v2 game playable; lava sea, saved Trolls, outfit room, daily wheel done (2026-10-14)
Detail: docs/DEVELOPER_NOTES.md "State" (every part's size and place), docs/GAME_DESIGN.md (decisions, the agent's
picks marked), CLAUDE.md building rules, archive/game-v1/README.md (v1's parts to bring back)

## Now
- Map, tower obby (tools/studio/build_tower_obby.luau), rooms, pedestals, outfit podiums: built in the place. Colors
  one step darker; levels 2-10 and the lobby see-through on the north side (the rest solid). Lobby floor arrows off
  (Chevrons LOBBY_ARROWS; the coil belt's stay).
- Grab / carry / throw / ragdoll: click / tap / R2 (range 8), hold to throw (farthest ~24 studs, Brice halved it),
  120 s holds, ESCAPE, 3 s pair block; falls ragdoll after 40 studs; "N Trolls" overhead, red outline at 5; player
  list Trolls (all-time kills, saved) then Playtime H:MM:SS. Camera: Roblox's stock.
- Lava sea under the whole map (tools/studio/build_lava.luau, top 50 studs under the base; his dark-rock pick, our turned-pieces
  picture 81966121622783): touch = flung up on fire, dead, lobby; warm sunset sky (his pick, sky 119081206335349; Terrain Clouds off). Troll course, coil course, arena (builders in
  tools/studio/). Items: carpet, swatter (the whole swatter hits), grapple (works while limp), coils on the arm, nuke
  (dramatic blast + siren), escape. x2 Throw pass (R$ 49).
- Playtime hall: 5 / 10 / 15 / 20 min walls per player; rooms swatter, jump coil, speed coil, Rusty Grapple.
- Admin pass (R$ 799): Rocket / Flop / Jail / Spin / Boom (1 min each) / Size x0.5-2 (same speed and jump at every
  size) / time of day; blocked while the admin is held; rainbow ADMIN tag.
- Daily wheel (Server/Daily, Shared/DailyUI, Saves Spins / DailyAt / Streak / Won): 13 slices, streak day N = N spins,
  buy 1 / 5 spins (ids in), duplicate forever = 3 spins. Settings: music volume slider, sound effects, aim line.
- Outfit room: 26 whole trending looks (14 on body bundles; girls on doll bodies), Try On / Buy (bulk, bundles too).
- Sounds (docs/SOUNDS.md): Funky Disco Beats everywhere, nuke siren / fall / boom, swatter, grapple, landing, throw,
  grab, buy ding, TROLL pad press, escape, admin rocket / spin / jail; all 25% quieter (Sounds LOUDNESS).
- HUD buttons wait for the pass check (no Starter Pack flash). Game renamed "Ragdoll Troll Tower" in the files.

## Next
- His list: controls hints for new players, lobby leaderboards (playtime, Trolls), badges, arena reward.
- Sounds still open: TROLL pad warning, kill strips, top-of-tower win, coils, BONK / OOF (options: docs/SOUNDS.md).

## Waiting on Brice
- Ctrl+S in Studio: the map and everything built in the place lives only in the open place until he saves.
- His 2-player test (grab / throw, Trolls column, troll pads, arena, admin powers on someone else, wheel buys).
- His picks: save Settings between visits (a new save field: needs his OK); a TROLL pad warning sound or not; rewarded ads: turn on Rewarded Video with Unlock Now in Creator Hub once eligible.

## Watch out
- Hard rule: copy the trend, never the games. Study his reference photos element by element first
  (Vault/memory/study-his-reference-photos.md). No obby bot tests. Buttons: Vault/memory/studded-buttons.md.
- Studio's ids change per session: list_roblox_studios. Script Sync can lag: check a script's Source has the change
  before starting Play. Brice often watches Play tests: say before restarting it.
- execute_luau's require is its own module copy: state set through it (Trolls.blame, a module table) isn't the game's;
  use BindableEvents (ServerStorage.ItemGranted / ShopUse) or real clicks for end-to-end tests.
- Roblox stops ClipsDescendants inside anything rotated (CanvasGroup too): the wheel redraws instead of rotating.
- Scratchpad paths are long: keep file names short (Windows' 260-character limit broke a write).
- Back up his Studio save (PlayerData_Studio_v1 / u24843474) before tests that write it; restore after. Test
  save-on-leave with a Kick, not Stop (docs/STUDIO_TESTING.md).
- UI (HUD, windows, StudUI look) belongs to Vault/work/ui.md: read it before touching any button or window.
