# Roadmap: Ragdoll Troll Tower

One step per prompt, in this order: the map first, then the screens, then the hard gameplay (ragdoll, grab, throw),
then items and money. Each step is play-tested (walking, not teleporting) before the next starts; code starts after
Brice's OK. Gameplay choices are his (docs/GAME_DESIGN.md). Current step: Vault/work/archive/code.md.
Status (2026-10-12 evening): Brice scrapped game v1 (steps 1-18, built overnight) to start over; parts come back
one at a time when he asks ("ragdoll, grab etc."), from `archive/game-v1/` (README lists each part and its files).
The steps below are v1's order; the new order is Brice's call.

Reference: TROLL Hug Tower (placeId 103037106396302): 13.2K playing, 222M visits since 2026-07-07, 86% likes,
20-player servers (2026-10-12). Match its layout and feel (docs/GAME_DESIGN.md "In the reference"); our own sections,
art, names and code.

## A. The map (redo of the first draft to match the reference)
1. Tower shell: the lobby is the floor at the bottom of the tower, spawn in the middle (emblem on the floor). Lava
   outside around the tower, bright sky with clouds, open top. Pastel colors, a different one per section, studs on
   everything. The separate lobby building and the lava run go away. Kept from the draft: map built from code,
   Progress, Mechanisms, the client color cycling.
2. Sections up the inside walls, spiraling around an open middle (falling = landing on a lower section or back in
   the lobby). Section kit: blocks and pegs sticking out of the walls, balls, white stairs that vanish after you step
   on them (you fall through), truss climbs, hanging platforms, lava strips, slippery ice, narrow beams, conveyors.
   20 sections, easy at the bottom.
3. The top: floating platforms above the tower to a sky room with the top prize on a pedestal, confetti.
4. Outside lava obby: paths over the lava from the tower base with green checkpoint pads, leading to a side room
   with its own prize; a Jump Coil pedestal nearby.
5. Lobby rooms, looks only: item pedestals (floating item, name + price sign, glowing base), outfits room
   (mannequins + BUY signs), playtime rewards wall (item chain + timer board), like & join group pedestal.

## B. Screens
6. HUD and popup style: Starter Pack button (left), Admin + Animations (right), music toggle, pastel studded popup
   panels (thick outline, chunky font), Playtime column in the player list. Buttons open empty panels for now.
   Brice has UI of his own to import for this step (2026-10-12): ask him for it first and build around it.

## C. Core troll gameplay (the hard part)
7. Ragdoll system, reusable in other games: one self-contained folder; R6 + R15; server-owned so everyone sees the
   same; stands back up. Lava and traps use it. Read Blocky Wheels' ragdoll notes first.
8. Grab and carry: E / tap button / controller button; carry poses made in code (no animation uploads); 1 minute
   max, then you're let go; escape button; grab cooldown and spawn protection. Server checks range, cooldown, target.
9. Throw: Q / big THROW button; funny ragdoll extras (Brice picks: spin and flail, bounces, bonk + stars, thrown
   players knock others over, slow-mo on huge throws); throw count above every head. Brice runs a 2-player test.

## D. Items
10. Slap, Fire Slap, Ban Hammer: a hit ragdolls and knocks back.
11. Speed Coil, Jump Coil, Grapple Hook.
12. Flying carpets (Rainbow, Golden = 2x faster): the hardest item.

## E. Money (Brice creates passes/products in Creator Hub and sets prices)
13. Passes and products wired to the pedestals and buttons: Kill Everyone (ours: ragdoll everyone), Escape, Starter
    Pack (3 escapes + exclusive animation), skips, gifts.
14. Playtime rewards (lost on leave): items unlock on timers; skip for R$ or a rewarded ad (only players Roblox
    allows); like & join group reward.
15. Animations menu: carry poses unlocked with R$ or by playtime timers with SKIP.
16. Outfits shop: real catalog outfits on the mannequins, BUY prompts (the game earns a commission).
17. Admin / Mini Admin commands (Brice picks what each can do).

| Reference item | Type | Reference price (R$) |
|---|---|---|
| Admin / Mini Admin | pass | 1499 / 599 |
| Rainbow Carpet / 2x Faster Golden Carpet | pass | 399 / 39 |
| Grapple Hook / Hammer | pass | 299 / 199 |
| Drag, Barrel, Overhead animations | pass | 99 each |
| Jump Coil / Speed Coil | pass | 99 / 8 |
| Starter Pack | pass | 59 |
| Kill Everyone / Escape | repeatable product | 99 / 19 |
| Spins (+1 / +5 / +10) | repeatable product | 19 / 92 / 169 |
| Skip playtime, skip animation, gifts | repeatable product | 19-399 |
- Paid spins are paid random items: Roblox requires showing the odds before purchase; some countries block them.

## F. Launch
18. Saves (owned items; playtime unlocks reset on leave), badges, sounds and music (Brice picks by ear), effects.
19. Icon, thumbnails, store text; phone test and 2-player test; Brice publishes.

## After launch
- Prize wheel, events, new sections, more troll items.
