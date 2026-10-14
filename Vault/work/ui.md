# UI: HUD (3D emoji, no words), Shop and Starter Pack built; all 9 ids in (2026-10-14)
Code map: docs/DEVELOPER_NOTES.md "HUD", "Shop window", "Starter Pack", "Saves". Look rules:
Vault/memory/studded-buttons.md. Store items (names, prices, descriptions, icon prompts): marketing/store-items.md.
First work order: docs/archive/HUD_PROMPT.md. Figma mockup (outdated): figma.com/design/xbqEkMpJjO5VVEo3hNGF6m.

## Now
- Hud.local + Shared/StudUI: Starter Pack (27% OFF tag), Shop, Daily, Settings left; Admin, Animations right.
  Pictures only (no words), Microsoft Fluent 3D emoji with a thin dark outline at 0.8 of the tile
  (marketing/ui-icons/source/outline_emoji.py makes new ones). Roblox's studs texture, thin colored outlines, slim
  lip, hover tick / press click, pop-up windows (click outside, red X or gamepad B closes). Playtime wall R$ / WATCH AD
  buttons are StudUI bars.
- Shop window (Shared/StoreUI + Store): cards with 3D previews, R$ / OWNED / SOON; buys via remote ShopBuy.
- Starter Pack: pass, R$ 29, both coils + 3 Escapes once ever (Server/Saves). Escapes are saved.
- Escape: 10 s safe after it (Grab.EscapeProtection), 3D lock emoji popping around you.
- Ids in Shared/ShopItems (list: marketing/store-items.md); prices = Roblox's public ones (Brice's account shows
  his Premium discount, ~20% less: never copy prices from Creator Hub or Studio).

## Next
- A real test buy once he publishes (Studio: he owns every pass as the creator, so cards say OWNED for him).
- Daily, Settings, Admin, Animations windows still say COMING SOON: each needs Brice's design (rewards, toggles,
  admin powers, carry poses / prices). Music button, hotbar icons (same emoji + outline_emoji.py).

## Waiting on Brice
- Sound picks by ear (now Roblox's Small Click / Bright Click / Cute Pop / Paper Swipe).
- His look at the new 3D emoji HUD in Studio.

## Watch out
- Never drive his mouse / screen (Vault/memory/no-screen-takeover.md); Figma Starter plan: ~20 read calls a month.
- Not tested: gamepad, a real phone, a full server's chat / player list, two real players with the swatter.
