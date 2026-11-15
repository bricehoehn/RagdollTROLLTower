# UI: HUD, Shop, Starter Pack, Admin, Settings, Daily wheel done; Animations window next (2026-10-15)
Code map: docs/DEVELOPER_NOTES.md "HUD", "Shop window", "Starter Pack", "Admin pass", "Daily Rewards wheel", "Settings
window", "Outfit room", "Saves". Look rules: Vault/memory/studded-buttons.md. Store items (names, prices, descriptions,
icon prompts): marketing/store-items.md. Figma mockup (outdated): figma.com/design/xbqEkMpJjO5VVEo3hNGF6m.

## Now
- Pop-ups: StudUI.toast (studded plate, no lip / shadow, top middle) for every message, shop notice and the throw tip.
- ESCAPE and SET DOWN are StudUI.bar buttons (studded, red / green). StudUI.text lines letter holes (8 / o / e) with
  dark copies behind each label (Brice: the 8's holes showed the button colour).
- Hud.local + Shared/StudUI: Starter Pack (27% OFF tag; hidden for good once owned), Shop (cart), Daily, Settings
  left; Admin, Animations right. Pictures only: the classic noob doing each button's thing (AI, his pick of four
  styles 2026-10-15; marketing/ui-icons/concepts/) with a thin dark outline. Studs: whole ones only. Buttons
  appear once Shop's pass check is in (PassesChecked). Every studded button, bar, title bar and toast is two-tone
  with a soft dome of light on top (his pick of four gloss redos, a little less white than shown); the shine sweep is
  HUD-only (sweeps everywhere would be busy); a red dot
  with a count on Daily while a reward waits (Brice picked them 2026-10-15 from claude.ai/artifact/HGUvjaMyjoeDQMDJNSNMQL;
  the first gloss turned down). Windows 760 wide; Daily's 960 (spec width).
- Shop: 8 cards (x2 Throw shows its own round-cropped pass icon). Settings: Music volume slider (no other music
  button: Brice), Sound effects and Throw aim line ON / OFF (saved between visits). Daily: the wheel (exact wedges, store icons
  cropped round inside their slice, lines on top), streak tiles, SPIN, CLAIM / countdown, buy 1 / 5, ODDS.
- Prices: every price on screen is what that player pays (Shared/Prices: GetProductInfoAsync from their own game;
  Brice's account has Roblox Plus, 20% off); list prices stay in Shared/ShopItems.
- StudUI is packaged for other games in Documents/RBLX_Creations/RBLX_UI (+ Hud, Settings and Wheel modules, a demo;
  updated 2026-10-15 to master 4749cb6): a UI fix here may belong there too.

## Next
- Done when: the Animations window has Brice's design and a real test buy on the live game is checked.
- The Animations window still says COMING SOON: needs Brice's design. Hotbar icons (a Fluent emoji +
  outline_emoji.py).
- A real test buy on the live game (published 2026-10-15; Studio: he owns every pass, so cards say OWNED;
  DevShowStarterPack shows the pack). Check a non-Plus account sees list prices (only his Plus account was tested).

## Waiting on Brice
- Button click sounds: Roblox's Small Click / Bright Click / Cute Pop / Paper Swipe unless he picks others.

## Watch out
- Never drive his mouse / screen (Vault/memory/no-screen-takeover.md); Figma Starter plan: ~20 read calls a month.
- Not tested: gamepad, a real phone, a full server's chat / player list, real Robux buys of the new products.
