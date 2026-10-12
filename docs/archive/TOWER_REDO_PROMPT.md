# Prompt: tower redo to match Brice's reference photos (2026-10-12)

Brice sent 11 top-down screenshots of the reference tower: "obby should look similar to this. things are spaced out
a bit more to make it more challenging. look at the color ways, base yours off theirs, these pastel colors look nicer
than yours. last photo also shows how many studs wide the tower is, it's smaller than yours. GO!"

## What the photos show (measured)
- Width: the lobby floor is ~79 studs from the lava edge to the far ledge (stud texture = 18.2 px per stud, red line
  1440 px). Ours is 120 inside. New: 84 inside (`INNER_HALF` 42).
- Colors (sampled from the photos, lit surfaces): baby blue lobby (125,205,236), mint (110,220,195), coral
  (240,140,135), lavender (172,160,240), butter (242,214,112), aqua (100,222,235), pink (240,145,212), lime
  (160,218,105), peach (246,170,95), periwinkle (118,150,236), lilac. Saturation ~0.4-0.55, value ~0.85-0.95:
  more color than ours (0.25-0.4 saturation at value 0.98, then washed out further by a stacked grey haze).
- Each section: walls AND pieces in that section's color; the outside of the tower is banded per section too.
- Lighting: sun straight overhead (the sky room's square shadow sits around the spawn in the reference too), strong
  studs, no grey haze. Ours: the place's default Atmosphere (density 0.3, grey) + Bloom stack with the map's own.
- Obby: pieces sticking out of every wall at most heights, small pieces with real gaps between them (gaps about a
  piece's size or more): cubes, pegs, balls, white stair slats, hanging squares on ropes, zig-zag beams, trusses,
  lava strips, ice. The open middle stays big.

## Changes (copy the trend, not the game: our own floors, our own code; colors and sizes are not art)
1. Palette: `Shared/Palette.luau` (shared with the client): the 11 colors, tones (walls darker, landings lighter).
   Section n = its own palette color; lobby = baby blue. The client's color cycling steps the whole map one palette
   color every so often with a short blend (always palette colors, never muddy in-between hues); cheap (no work
   between blends).
2. Tower: 84 inside; inner AND outer walls banded per section; white rim.
3. Route: one wall per segment, 2 walls per section (half a lap), corner landings (10x10) at every corner,
   each wall run 62.8 long climbing 12 (section height 24). Pieces get placed by one spacing rule: equal gaps from
   landing edge to landing edge, the gap growing with the floor (about 4 studs at floor 1 to 7 at floor 20; round
   and tiny pieces a bit less). Every jump stays possible with default jump (7.2 high, 16 speed: ~8 studs at +2).
   Kinds: Blocks, Tiny cubes, Pegs, Balls, WhiteStairs (slats with gaps, vanish), Truss, Hanging, Pads (floating
   squares off the wall), LavaLedge, Ice (separate slabs), Beams (zig-zag), Conveyor.
4. Lobby fitted to 84: shop pedestals in a ring around the spawn, playtime rewards + board on the north wall,
   outfits as an open row of mannequins on the east wall, group reward NE, warm-up stairs on the west wall, white
   chevrons on the floor from the spawn to the stairs, leaderboards + door on the south wall.
5. Top: sky room above the shaft, floating steps with gaps from the last landing. Lava run: same spacing rule.
6. Lighting: reuse the place's Atmosphere / Bloom (only one of each), sun overhead, less ambient, palette-true
   colors.

## Done when
- Screenshots from the same angles as Brice's photos look like the same kind of tower (palette, spacing, width).
- Walk tests: warm-up stairs, a few early runs and a late (floor 18-20) run are jumpable with default movement;
  vanish stairs, hanging platforms, conveyor still work; falling lands on a lower run or the lobby.
- Lobby: every prompt reachable (shop, playtime board, group reward, outfits), nothing overlapping, leaderboards
  readable, lava run door clear. Phone view OK. No script errors; client frame time not worse.
- Notes updated (DEVELOPER_NOTES "Map layout", GAME_DESIGN, code.md); committed; this prompt moved to docs/archive/.
