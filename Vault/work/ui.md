# UI: HUD, Shop and Starter Pack built; all 9 ids in, prices = what players pay (2026-10-14)
Code map: docs/DEVELOPER_NOTES.md "HUD", "Shop window", "Starter Pack", "Saves". Look rules:
Vault/memory/studded-buttons.md. Store items (names, prices, descriptions, icon prompts): marketing/store-items.md.
First work order: docs/archive/HUD_PROMPT.md. Figma mockup (outdated): figma.com/design/xbqEkMpJjO5VVEo3hNGF6m.

## Now
- Hud.local + Shared/StudUI: Starter Pack (VALUE tag), Shop, Daily, Settings left; Admin, Animations right.
  Roblox's studs texture, thin colored outlines, slim lip, hover tick / press click, pop-up windows (click outside,
  red X or gamepad B closes). Playtime wall R$ / WATCH AD buttons are StudUI bars.
- Shop window (Shared/StoreUI + Store): cards with 3D previews, R$ / OWNED / SOON; buys via remote ShopBuy.
- Starter Pack: pass, R$ 29, both coils + 3 Escapes once ever (Server/Saves). Escapes are saved. Tag: x1 VALUE.
- Ids in Shared/ShopItems (list: marketing/store-items.md); prices = Roblox's public ones (Brice's account shows
  his Premium discount, ~20% less: never copy prices from Creator Hub or Studio).
- Tested in Play (Studio, ids 0 = free): windows, buying, OWNED, pack once-ever, escapes saved and reloaded.

## Next
- A real test buy once he publishes (Studio: he owns every pass as the creator, so cards say OWNED for him).
- Daily, Settings, Admin, Animations windows still say COMING SOON: each needs Brice's design (rewards, toggles,
  admin powers, carry poses / prices). Music button, hotbar icons.

## Waiting on Brice
- Sound picks by ear (now Roblox's Small Click / Bright Click / Cute Pop / Paper Swipe).
- Escape is R$ 8 (he'd said 19): with 8 the pack is worth 40 for 29 and the tag says "x1 VALUE". Escape to 19
  (x2.5 VALUE), or a "27% OFF" tag, or keep it: his call.

## Watch out
- Never drive his mouse / screen (Vault/memory/no-screen-takeover.md); Figma Starter plan: ~20 read calls a month.
- Not tested: gamepad, a real phone, a full server's chat / player list, two real players with the swatter.
