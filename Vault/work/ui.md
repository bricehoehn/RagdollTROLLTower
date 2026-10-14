# UI: HUD, Shop, Starter Pack, Admin, Settings, Daily wheel, outfit room done; Animations window next (2026-10-14)
Code map: docs/DEVELOPER_NOTES.md "HUD", "Shop window", "Starter Pack", "Admin pass", "Daily Rewards wheel", "Settings
window", "Outfit room", "Saves". Look rules: Vault/memory/studded-buttons.md. Store items (names, prices, descriptions,
icon prompts): marketing/store-items.md. Figma mockup (outdated): figma.com/design/xbqEkMpJjO5VVEo3hNGF6m.

## Now
- Pop-ups: StudUI.toast (studded plate, no lip / shadow, top middle) for every message, shop notice and the throw tip.
- Hud.local + Shared/StudUI: Starter Pack (27% OFF tag; hidden for good once owned), Shop (cart), Daily, Settings
  left; Admin, Animations right. Pictures only, 3D emoji with a thin dark outline. Studs: whole ones only. Buttons
  appear once Shop's pass check is in (PassesChecked). Windows 760 wide; Daily's 960 (spec width).
- Shop: 8 cards (x2 Throw shows its own round-cropped pass icon). Settings: Music volume slider (no other music
  button: Brice), Sound effects and Throw aim line ON / OFF (not saved). Daily: the wheel (exact wedges, store icons
  cropped round inside their slice, lines on top), streak tiles, SPIN, CLAIM / countdown, buy 1 / 5, ODDS.
- Outfit room: 26 whole trending looks (Shared/Outfits, each item's name and price in a comment; Brice may swap any).

## Next
- The Animations window still says COMING SOON: needs Brice's design. Hotbar icons (a Fluent emoji +
  outline_emoji.py).
- A real test buy once he publishes (Studio: he owns every pass, so cards say OWNED; DevShowStarterPack shows the pack).

## Waiting on Brice
- Button click sounds: Roblox's Small Click / Bright Click / Cute Pop / Paper Swipe unless he picks others.

## Watch out
- Never drive his mouse / screen (Vault/memory/no-screen-takeover.md); Figma Starter plan: ~20 read calls a month.
- Not tested: gamepad, a real phone, a full server's chat / player list, real Robux buys of the new products.
