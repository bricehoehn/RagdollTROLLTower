# Code: map, tower, two courses, arena, items, playtime hall, Admin pass; next the daily wheel (2026-10-14)
Detail: docs/DEVELOPER_NOTES.md "State" (every part's size and place), docs/GAME_DESIGN.md (decisions, the agent's
picks marked), CLAUDE.md building rules, archive/game-v1/README.md (v1's parts to bring back)

## Now
- Map, tower obby (tools/studio/build_tower_obby.luau), rooms, pedestals, outfit podiums: built in the place. Colors
  one step darker; levels 2-10 and the lobby see-through on the north side (the rest solid).
- Grab / carry / throw / ragdoll with Brice: click / tap / R2 (range 8), hold to throw (where you face), 120 s holds,
  ESCAPE, 3 s pair block; falls ragdoll after 40 studs; limp until jump (2 s at the earliest), smooth stand-up; a
  thrown body goes back to its player once still; "N Trolls" above heads, a red outline at 5. Camera: Roblox's stock.
- Troll course (blue L, swings, 3 TROLL pads, Poor Man's Carpet 26 studs/s), coil course (purple L, conveyor belt +
  sweeper pads, free coils), arena (72 across, studded green, north of the coil course's start). Builders in
  tools/studio/.
- Items: carpet (free one at the top is lost on death), swatter, grapple (works while limp: walls / floors; back in
  hand when thrown), coils worn on the arm, nuke, escape. All pass / product ids are in (marketing/store-items.md).
- Playtime hall: 5 / 10 / 15 / 20 min walls, per player, reset on leave; rooms: swatter, jump coil, speed coil,
  Rusty Grapple (50 studs, 5 s); every closed wall shows its own timer; studded R$ / WATCH AD bars.
- Admin pass (R$ 799, 2037182315): HUD ADMIN window, Rocket / Flop / Jail 10 s / Spin / Boom (each 1 min cooldown,
  Brice 2026-10-14) / Size x0.5-2 (no timer; walks at normal speed at every size) / time of day; rainbow ADMIN tag
  overhead and in chat. Cooling bars: dark cover + countdown, can't be hovered or clicked. Outfit room RESET pillar.
  Player list: Playtime H:MM:SS.
- Pass pedestals (carpet, swatter, grapple, coils): a red PERMANENT line between name and price until owned.
- Grapple: someone hooked from below arcs up over your head and lands behind you on your ledge (Grapple.YankOver).
- Sounds (docs/SOUNDS.md): lobby music (3 tracks, quiet, lobby only, mute button bottom right), nuke boom, swatter
  whip crack, grapple whoosh + zip, ragdoll landing thud. Brice wants to pick more next (list in SOUNDS.md).

## Next
- Daily Rewards wheel: docs/DAILY_WHEEL_PROMPT.md section 1; ask Brice its 5 open picks first (both coils 3%? the
  rest of the slices, 24 h vs calendar day, buyable spins, a duplicate forever win).
- Then (his list): controls hints for new players, lobby leaderboards (playtime, Trolls), badges, arena reward.

## Waiting on Brice
- Ctrl+S in Studio: the map and everything built in the place (courses, arena, pedestals, Art.RustyGrapple, RESET
  pillar, colors, walls) lives only in the open place until he saves.
- His 2-player test (grab / throw, Trolls credit, troll pads, arena, swings, admin powers on someone else).
- The floor under the courses (lava?): later. Ads: ID-verified + 2-step, ~2,000 visitors a month, Rewarded Video on
  with Unlock Now.

## Watch out
- Hard rule: copy the trend, never the games. Study his reference photos element by element first
  (Vault/memory/study-his-reference-photos.md). No obby bot tests. Buttons: Vault/memory/studded-buttons.md.
- Studio's ids change per session: list_roblox_studios. A Play he left running may be stopped for tests.
- UI (HUD, windows, StudUI look) belongs to Vault/work/ui.md: read it before touching any button or window.
- The ragdoll copy in Documents/RBLX_Creations/RBLX_Ragdoll lacks this game's later changes.
