# Roadmap: TROLL Ragdoll Tower

Build order, one phase at a time; each phase is play-tested before the next starts. Code for a phase starts after
Brice's OK. Gameplay choices are his (docs/GAME_DESIGN.md). Status of the current phase: Vault/work/code.md.

Reference: TROLL Hug Tower (placeId 103037106396302): 13.2K playing, 222M visits since 2026-07-07, 86% likes,
20-player servers (2026-10-12). Match its features and feel; floors, art, names and code are our own.

## 1. The tower (start here)
- One huge hollow tower over a lava sea, bright colors, the whole map slowly cycling colors. Inside: platforms up a
  tall shaft, so falls land on lower ones. Outside: obby paths over the lava. Checkpoints.
- Each floor is one obstacle idea: jump stairs, spinning bars, disappearing tiles, conveyors, trampolines, swinging
  axes, ice slides, wind fans, moving platforms, hanging platforms, balls, truss climbs, narrow beams over holes.
- A lobby at the bottom with room for the store pedestals, an outfits room and a playtime-rewards room (filled in
  phase 4).
- Built by a builder script in Studio, so floors can be resized, re-colored and re-ordered fast; Brice saves the
  place (Ctrl+S). Our own floor designs.
- Floor counter + a side bar showing which floor everyone is on. A prize at the top.
- Done when: climbable on phone, PC and controller; falls land on lower floors; smooth on a phone.

## 2. Ragdoll system (reusable in other games)
- One self-contained folder with no game code inside, so another game can copy it (or it becomes a Roblox package).
- R6 + R15 avatars, server-owned, looks right to every player, stands back up afterwards.
- Funny throws (Brice picks): spin and flail, bouncy landings, bonk sounds + stars, thrown players bowl others over,
  an airtime counter, slow-motion camera on huge throws.
- Tower traps switch to ragdoll.
- Read Blocky Wheels' ragdoll notes first (its rider is a ragdoll): lessons, not its 2D code.

## 3. Grab and throw
- Grab, carry, throw: E / a tap button / a controller button; a big THROW button (Q). The server checks range,
  cooldown and target state.
- A throw count above every player's head.
- A grab lasts 1 minute max, then lets go. Escape button (paid). Grab cooldown and spawn protection.
- Grab animations: a free default + paid ones (drag, barrel, overhead).
- Brice runs a 2-player test.

## 4. Store
| Reference item | Type | Reference price (R$) |
|---|---|---|
| Admin / Mini Admin | pass | 1499 / 599 |
| Rainbow Carpet (flying) / 2x faster carpet | pass | 399 / 39 |
| Grapple Hook / Hammer | pass | 299 / 199 |
| Drag, Barrel, Overhead grab animations | pass | 99 each |
| Jump Coil / Speed Coil | pass | 99 / 8 |
| Starter Pack | pass | 59 |
| Kill Everyone (ours: ragdoll the whole server) | repeatable product | 99 |
| Escape a grab | repeatable product | 19 |
| Spins for a prize wheel (+1 / +5 / +10) | repeatable product | 19 / 92 / 169 |
| Skip playtime, skip animation, gifts | repeatable product | 19-399 |
- Lobby pedestals (walk up, press E to buy), HUD buttons (Starter Pack, Admin, Animations).
- Outfits room: mannequins in avatar outfits with BUY signs (catalog items; the game earns a commission).
- Playtime rewards (lost on leave): items unlock on a timer; skip for R$ or by watching an ad. Like + join group
  reward. Rewarded ads only reach players Roblox allows (age and region).
- Prices are Brice's call. Brice creates the passes and products in Creator Hub (or gives his OK).
- Paid spins are paid random items: Roblox requires showing the odds before purchase, and some countries block them
  (PolicyService).

## 5. Polish and launch
- Sounds, music, effects, menus; buttons laid out for phone, PC and controller (PC: clear of chat and player list).
- Saves (owned items, best floor, throws), leaderboards (playtime column in the player list), badges.
- Icon, thumbnails, store text. Phone test + 2-player test. Brice publishes.

## After launch
- Prize wheel, events, new floors, more troll items.
