# Prompt: Daily Rewards wheel + Admin panel (written 2026-10-14)

Paste this into a new chat (or say "start the daily wheel prompt"). Brice's open picks are marked **[Brice]**: ask
him in one round before building anything they touch, recommended option first.

---

Build the Daily Rewards wheel for Ragdoll Troll Tower, then the Admin panel (a separate step, after Brice tries the
wheel). Read first: CLAUDE.md, docs/DEVELOPER_NOTES.md (HUD, StudUI, Saves, Shop, Items, Playtime), docs/GAME_DESIGN.md,
Vault/memory/studded-buttons.md, Vault/work/archive/ui.md and code.md. The HUD's Daily (calendar) and Admin buttons already
open empty "COMING SOON" windows (StarterPlayerScripts/Hud.local.luau): fill those windows.

## 1. Daily Rewards = a wheel spin: DONE 2026-10-14 (docs/DEVELOPER_NOTES.md "Daily Rewards wheel"; Brice's picks: the
## odds below + x2 Throw forever 1% (Fly Swatter 14%), day N of the streak = N spins, buyable 1 / 5, duplicate = 3 spins)
"a wheel spin and its RNG showing the spin": open Daily, see a big studded wheel, press SPIN, it spins and slows to
the prize. Brice's odds: 0.1% a permanent Grapple Hook, 1% a permanent Magic Carpet, 3% a permanent Speed Coil (and
3% a permanent Jump Coil: **[Brice]** confirm "3 percent for each" meant both coils). The rest is the agent's
proposal below until Brice OKs it (odds and the economy are his call: never change them without his go-ahead).

Proposed wheel (adds to 100%):

| Prize | Chance | 1 in N |
|---|---|---|
| Grapple Hook, forever | 0.1% | 1 in 1,000 |
| Magic Carpet, forever | 1% | 1 in 100 |
| Speed Coil, forever | 3% | 1 in 33 |
| Jump Coil, forever | 3% | 1 in 33 |
| KILL EVERYONE (one free nuke) | 1% | 1 in 100 |
| Magic Carpet until you die | 5% | 1 in 20 |
| Grapple Hook until you die | 8% | 1 in 13 |
| Fly Swatter until you die | 15% | 1 in 7 |
| 3 Escapes | 6% | 1 in 17 |
| 1 Escape | 25% | 1 in 4 |
| Unlock the next playtime room now | 17% | 1 in 6 |
| Another spin | 15.9% | 1 in 6 |

Rules to build:
- The server rolls (never the client): it picks the prize first, then tells clients where the wheel stops; the
  client only animates. Every slice shows its prize; an odds list (both columns above) is one tap away on the wheel.
- Free spins: one every 24 h since the last claim (saved: DailyAt), plus a streak (Day 1-7; day 7 = 2 spins; a
  missed day resets it). **[Brice]** 24 h timer vs. once per calendar day (UTC); streak yes / no.
- More spins **[Brice]**: buy spins (1 for R$ 25, 5 for R$ 99?), +1 daily spin for group members, a spin per 30
  minutes played. Spins bought with Robux make the wheel a paid random item: show the odds before buying (Roblox
  rule) and hide the buy button where PolicyService:GetPolicyInfoForPlayerAsync says ArePaidRandomItemsRestricted.
- A "forever" win the player already owns (bought pass or earlier win) re-rolls or turns into 3 spins
  **[Brice]**. Forever wins are saved (Saves.luau: add a Won table, e.g. Won = { MagicCarpet = true }; add fields,
  never rename or drop) and set the same Owns<Key> attribute a pass does, so the pedestal says OWNED / Equip.
- "Until you die" prizes go straight into the hotbar like the playtime rooms' (ItemTake, free = true).
- Look: StudUI everywhere (square Roblox studs, thin colored outlines, slim lip); slices in bright alternating
  colors with the prize picture (the 3D emoji style of the HUD, marketing/ui-icons) and a big pointer at the top;
  the spin eases out over ~5 s with ticking clicks and a pop + confetti on the prize; rare prizes get a gold flash
  and a server-wide message ("bbrriiccee won a MAGIC CARPET from the daily wheel!").
- Save format: PlayerData_v1 gets Spins, DailyAt, Streak, Won. Studio uses PlayerData_Studio_v1 only; never touch
  real saves. Back up Brice's Studio save before a test that writes it (studio-testing skill).
- Test in Play: a spin's prize matches the server's roll; 10,000 server-side test rolls land near the odds (a
  Studio-only check, then removed); a spin with none left is refused; a forever win survives a rejoin; the timer
  and streak tick correctly with a Studio-only clock shift.

## 2. Admin panel: DONE 2026-10-14 (Brice's picks; docs/DEVELOPER_NOTES.md "Admin pass"). The proposal below is history.
A game pass (the HUD's ADMIN button: not owned -> the buy prompt; owned -> the panel). "Nothing crazy, but enough to
want to buy it." Agent's proposal, every power on its own cooldown, server-checked, never usable on someone in a
spawn bubble, held, or already limp, and never kick / ban / speed hacks:
- FLING: throw any player within 40 studs as if you'd thrown them (Throw.launch, counts as your Troll). 30 s.
- SHOCKWAVE: everyone within 15 studs goes flying limp away from you. 60 s.
- FREEZE: a player within 40 studs is stuck in an ice block for 3 s (can't move or grab). 45 s.
- BIG HEAD / TINY: a player near you gets a giant head or shrinks to half size for 15 s (looks only). 20 s.
- TO LOBBY / TO TOP OF YOUR LEVEL: teleports yourself only, not to the tower's top (that's the free carpet's
  prize). 60 s.
- A rainbow ADMIN tag above your head and in chat.
Price idea: the reference's admin is in the R$ 299-799 range; **[Brice]** sets ours. Build it like the wheel: a
StudUI window of power tiles with their cooldown rings, a target picker (tap a player or the nearest one in front).
