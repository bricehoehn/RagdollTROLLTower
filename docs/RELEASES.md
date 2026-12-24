# Ragdoll Troll Tower: what each publish shipped

History only, newest first. Current state: docs/DEVELOPER_NOTES.md. Live checks still owed and work not yet
published: Vault/work/archive/code.md. Entries up to 2026-10-19 moved here from the code note on 2026-10-20, as written then.

## 626a6c8 (Brice published 2026-10-21, after 2d3a547)
- Spawn drop off (GameConfig.Spawn.Drop = false): spawns stand on the SpawnLocation with the 5 s invisible bubble;
  death fade, spawn blur, far blur unchanged. Why: average session time 6.3-7.3 min (Oct 15-19) -> 4.7 min on Oct 20.

## 2d3a547 (Brice published 2026-10-21; 6010143 between, the hand-back pose + guard)
- Limp bodies: the server keeps a thrown or knocked body until it gets up (no hand-back to its player: the owner
  switch popped it ~1 s after landing); every screen, the victim's too, shows every limp body it doesn't simulate as
  a smooth copy played 0.1 s behind its updates, until it lies frozen. Roblox's name and health bar over a flying
  player ride the copy (the name had stayed at the thrower's arms, then hopped about).

## b632ff3 (Brice published 2026-10-21, third publish that day; ad135a8 between, the first copy version)
- Thrown bodies: each screen draws a smooth copy of a flying limp body it doesn't simulate (no network steps), slides
  shown, a throw's exact launch sent to every screen (no stall then fling). Self-flown throws off again (the bodies
  he threw looked "suuuper jitery" with them).

## a4ddc3f (Brice published 2026-10-21, second publish that day)
- Throws: the thrown player's own game flies their body from the server's launch (smooth at any ping; his 300-ping
  test was "super studdery"). Knocks from a self-flown body only on a path a throw could take; no answer in 1.5 s =
  the server flies it.

## f51e0bc (Brice published 2026-10-21)
- Trolls + Cash: $100 a Troll, the bottom-left Trolls / Cash pair (pictures), the "+$100" pop flying into it with
  sounds; the top $Trolls bar gone. PC: Admin + Animations in the bottom quarter.
- Shop: Speed / Jump Coil $1,000, Fly Swatter $2,000, Painful Pan $3,000 for Cash, kept until death; OWNED once owned
  for good. Analytics event "Cash buy".
- Bounty: "BOUNTY $500" over the head, pop-ups when someone gets / claims one; PAYBACK marker over whoever trolled you
  (3+ players only).
- Head tags stay upright over a limp body. Your camera locks on your body while your own game simulates it (spawn drop).
- Falling look "Natural": loose joints, slow tumble, arms trailing up; firm again on landing (less bounce).
- In the place: lighting B + warmth (darker, warmer) and the map colours shifted two levels (lobby sky blue).

## b4a4f58 (Brice published 2026-10-20)
- Trolls column renamed "Lifetime Trolls" (player list + wall board), so nobody takes it for the balance.
- Gold "$Trolls: n" bar top centre of the HUD (press = Shop); pop-ups and the nuke banner start under it.
- Far blur: Lighting.DepthOfField medium (in the place) + Settings "Distance blur" ON / OFF (saved: Settings.Blur).
- Spawn drop: every spawn falls limp from just under the top room down the tower; protected (invisible bubble) while
  limp + 2 s after standing (15 s max).
- Death fade: black before respawning, fades back in with a short spawn blur.

## 356e191 (Brice published 2026-10-19)
- The code review's three "Fix first" bugs: paid Escapes / spins saved with their receipt before granting, daily claim
  throttled, a carrier teleporting drops the body (docs/DEVELOPER_NOTES.md Shop).
- $Trolls currency (docs/TODO.md, his picks): step 1 (saved balance, earned per Troll, anti-farm) and step 2 (Shop
  balance, split Escape buttons, 20 Escapes product 3720190551).

## 6c3c4f1 (live since 2026-10-17)
- Troll course swings: the funnel lost 53% between Swings and Plank bridge; boards now 8 x 12, 2.25 apart, swing 4 s /
  7 degrees (his pick "bigger + calmer").
- Player list: Playtime has an IsPrimary BoolValue (Roblox's documented switch); order alone left Trolls first live.
- HUD buttons a quarter smaller in one left column (phones: centred a little high, at the screen side; PC: under the
  chat box), Admin / Animations level on the right (Vault/work/archive/ui.md).

## 83602d3 (live since 2026-10-16)
- Swatter hit sound from 0.32 s (a4e1388). Auto stand up 7.5 s (e20d76c, tested 7.59 s).
- Painful Pan: the grey inside sat ~0.01 over the body's inner floor; they crossed in Roblox and the body covered half
  the grey on the pedestal (his photos). ServerStorage.Art.FryingPan.FryingPan_Inside moved 0.05 toward the opening
  (in the place only; tools/blender/models/fryingpan.py notes it). Checked from 3 angles on the pedestal.
- Player list: Playtime first column (the list ranks by it), hours two digits "08:58:12" so text ranking is right (his
  pick: keep the clock look). Thrown / swatted bodies go through walls their player can walk through (group wall,
  opened playtime walls), not others: tested both ways.
- Nuke rework (his picks): 3-2-1 warning, cameras watch it fall, kills everyone hit (+1 Troll each for the buyer),
  username banner + chat line, smoke shockwave / pillar / debris, "YOU NUKED n PLAYERS!" for the buyer. Tested solo.
- Group door sign: the lock emoji ("AI looking") replaced by a drawn lock (Frames: gold body, dark outline like the
  lettering, silver shackle) left of "GROUP ONLY" (in the place: Base.GroupRoom.Door.GroupSign; the inside copy is
  cloned from it by Group.local).
- His real save reset at his ask: Playtime 48707 -> 0, Trolls 121 -> 0 (backup in that chat's scratchpad JSON).
  Saves add deltas, so his live server couldn't put it back; his list showed the old value until he rejoined.

## 290be20 (live since 2026-10-16)
- Throw release covers the thrower's root part and lasts 0.6 s (his live clip: throwing while walking + jumping lifted
  him with the body). Cause suspected, not reproduced in Studio. Funnels: none apply.
- Leaderboard shows the top 100 of each tab (was 25), scrolls itself a row every 1.25 s + glide. Tested with the live
  lists read in Studio: 100 rows each, all named, the list scrolls.
- Freeze sooner (his live clip: the landed body shook ~1 s before freezing): hold 0.5 s, backup 1.5 s (his "sure .5").
  Tested with 0.2 s lag on my own character.

## 84892d6 (live since 2026-10-16)
- Color grading "Crisp" (his pick): ColorCorrection Sat 0.45 / Con 0.25 / tint white, Bloom 0.15 (in the place:
  Lighting; goes live with a publish from Studio). Funnels: none apply.
- Auto stand up 15 s (was 10).
- Resting ragdolls frozen (Ragdoll Settings.RestFreeze): they "jitter in place after settling" on other screens
  (Roblox's network smoothing; measured, not that session's changes); a body at rest 1 s is anchored, anything acting
  on it unfreezes it the same frame (docs/DEVELOPER_NOTES.md "RestFreeze"). Brice: "if its good we publish but prep to
  revert it if its hot ass or gamebreaking": off = RestFreeze = false (one line). Backup rule (torso still 2.5 s) added
  after his live clip (a thrown player lying there shook ~15 times a second on his screen); tested with 0.2 s fake lag.

## 14768ea (live since 2026-10-15) and before
- Leaderboard on the lobby's north wall: tabs PLAYTIME / TROLLS (each list sorted top down, PLAYTIME first),
  usernames, your row fixed at the bottom, Brice hidden, a solid dark back; both lists filled with every saved player
  (playtime 824, Trolls 359) (docs/DEVELOPER_NOTES.md "Leaderboard"). Lobby north wall solid.
- Sky: deep blue realistic clouds + light blue haze (his pick "a"; textures only, game scanned clean).
- Before (aab48fa / 1972d41): set down, hit lag, ragdoll + throw fixes, test noob; UI chat: escape leaves the carrier
  standing + no pair wait, set down pair wait 1 s, ESCAPE (n), every price = what that player pays (Shared/Prices).

## The game as the code note summed it up (2026-10-20)
- Whole v2 game playable: tower obby, troll + coil courses, arena, lobby rooms, grab / throw / ragdoll, items, HUD,
  Shop, Starter Pack, Admin, Daily wheel, Settings (saved), saves (Trolls column saved), analytics.
- Lava sea 50 studs under the map (tools/studio/build_lava.luau, Fabric: no glare), warm sunset sky (Lighting, in the
  place). Floor signs (tools/studio/build_floor_signs.luau + FloorSigns.local): Poor Man's Carpet arrow on the west
  steps, coils arrow at the coil door, Magic Carpet "UP" just north of the spawn (moved 2026-10-15: "so more see it").
- Tuning (2026-10-14/15): get up 1 s after going limp (auto at 15 s, was 10), grab swings 0.5 s apart, Grapple 125
  studs, Rusty grapple 70, Jump Coil out = no fall ragdoll, coils stay on while you hold someone, no walking sound on a
  carpet, studded ESCAPE / SET DOWN, letter holes lined (StudUI.text), Jonchu (indeednt) gifted Admin (GameConfig.Gifts).
- Outfit room: 26 looks alternating woman / man (14 women on doll bodies, 8 with cute faces; 12 men on R15), all white
  skins. Rules: Vault/memory/outfit-room-preferences.md.
- Frying Pan (2026-10-15): the playtime hall's room 3 (in place of the speed coil), works like the fly swatter but
  slams down overhead, "BONK!", 5 damage only on a real hit, clank 1 / 2 at random (docs/DEVELOPER_NOTES.md "Frying
  Pan"; his rules: docs/GAME_DESIGN.md). Tested on the noob; not with 2 players. Fifth pass on his notes: the pan
  resting on the shoulder out of the head (handle tipped in the fist, wrist 45), the slam on to the torso, a swing
  whoosh (swatter too): Brice tested it ("it tests well lets ship it"). Fly swatter then reworked the same way: held
  low at the side, raise-slap-lower, half a stud lower, hits only mid-slap; forearm nudge 0.01 on both. The pan is
  also sold for good: "Painful Pan" pass 2037032574 R$ 89 (pedestal beside the swatter's, HUD Shop), knocks 2x the
  swatter; swatter R$ 49. Lobby row: Carpet, Grapple, Pan, Swatter, then KILL EVERYONE centered on the short platform.
- Analytics: funnels Onboarding, Tower climb, Troll course, Coil course, Shop; events Route, Outfit tried on / buy
  prompt, Action, Window opened, Admin power, Bought.
