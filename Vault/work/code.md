# Code: v2 playable; analytics in; set down done (2026-10-14)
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
- 2026-10-14 afternoon: grabs work at every Admin size (hold + reach scale with the grabber; x1 unchanged), the
  Trolls count / ADMIN tag follow a swapped head and die with the body, Admin panel = player list left (scrolls) +
  buttons right, analytics (Server/Analytics.luau: Visit journey, onboarding / Tower climb / Shop funnels, custom
  events; Studio only logs to workspace AnalyticsLog), Studio music muted (Workspace DevMusicOff: leave it on).
- Owned passes' items: Take at their pedestal puts them in the hotbar (not the hand; nothing on spawn); bought ones go
  to the hotbar at once. Gifts: GameConfig.Gifts (bela075466 has the grapple). A tried-on outfit stays on through
  death (RESET puts your own look back). Rusty grapple: 5 s only after a catch. Grapple re-hook: only its 1 s wait.
- SET DOWN: E / gamepad X / phone button stands the held player in front of you, not limp (0.3 s glide). The throw tip
  moved to the top middle (first 3 holds a visit, fades); the timer / ESCAPE / get-up text sit above the hotbar.

## Next
- Bug seen 2026-10-14 (old, not fixed yet): the ADMIN tag / Trolls count use StudsOffsetWorldSpace, which follows the
  head's tilt: while you lie limp they slide sideways or into the floor. Fix offered to Brice (StudsOffset).
- His list: controls hints for new players, lobby leaderboards (playtime, Trolls), badges, arena reward.
- Sounds still open: TROLL pad warning, kill strips, top-of-tower win, coils, BONK / OOF (options: docs/SOUNDS.md).

## Waiting on Brice
- Ctrl+S + publish: live still has the shifted lobby and none of today's fixes (Vault/work/thumbnails.md).
- His 2-player test (grab / throw, Trolls column, troll pads, arena, admin powers on someone else, wheel buys).
- Outfit room: swap the heart tiara (podium 12) and punk hair (podium 19)? Some clients can't read their meshes
  ("unknown version" in his error report). His picks: save Settings between visits (a new save field: needs his OK); a TROLL pad warning sound or not; rewarded ads: turn on Rewarded Video with Unlock Now in Creator Hub once eligible.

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
