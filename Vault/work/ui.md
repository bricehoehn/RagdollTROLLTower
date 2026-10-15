# UI: HUD, Shop, Starter Pack, Admin, Settings, Daily wheel done; Animations window next (2026-10-15)
Code map: docs/DEVELOPER_NOTES.md "HUD", "Shop window", "Starter Pack", "Admin pass", "Daily Rewards wheel", "Settings
window", "Outfit room", "Saves". Look rules: Vault/memory/studded-buttons.md. Store items (names, prices, descriptions,
icon prompts): marketing/store-items.md. Figma mockup (outdated): figma.com/design/xbqEkMpJjO5VVEo3hNGF6m.

## Now
- Pop-ups: StudUI.toast (studded plate, no lip / shadow, top middle) for every message, shop notice and the throw tip.
- ESCAPE and SET DOWN are StudUI.bar buttons (studded, red / green). StudUI.text lines letter holes (8 / o / e) with
  dark copies behind each label (Brice: the 8's holes showed the button colour).
- Hud.local + Shared/StudUI: Starter Pack (27% OFF tag; hidden for good once owned), Shop (cart), Daily, Settings
  left; Admin, Animations right. Pictures only, 3D emoji with a thin dark outline. Studs: whole ones only. Buttons
  appear once Shop's pass check is in (PassesChecked). Every studded button, bar, title bar and toast is two-tone
  with a soft dome of light on top (his pick of four gloss redos, a little less white than shown); the shine sweep is
  HUD-only (sweeps everywhere would be busy); a red dot
  with a count on Daily while a reward waits (Brice picked them 2026-10-15 from claude.ai/artifact/HGUvjaMyjoeDQMDJNSNMQL;
  the first gloss turned down). Windows 760 wide; Daily's 960 (spec width).
- Shop: 8 cards (x2 Throw shows its own round-cropped pass icon). Settings: Music volume slider (no other music
  button: Brice), Sound effects and Throw aim line ON / OFF (saved between visits). Daily: the wheel (exact wedges, store icons
  cropped round inside their slice, lines on top), streak tiles, SPIN, CLAIM / countdown, buy 1 / 5, ODDS.
- StudUI is packaged for other games in Documents/RBLX_Creations/RBLX_UI (+ Hud and Settings modules, a demo): a UI
  fix here may belong there too.

## Next
- The Animations window still says COMING SOON: needs Brice's design. Hotbar icons (a Fluent emoji +
  outline_emoji.py).
- A real test buy once he publishes (Studio: he owns every pass, so cards say OWNED; DevShowStarterPack shows the pack).

## Waiting on Brice
- New HUD pictures (2026-10-15, shown in chat; Admin and the noob stay): Starter Pack 1 package / 2 glowing star /
  3 party popper / 4 backpack / 5 toolbox / 6 gem / 7 money bag; Shop 1 bags ... 10 handbag; Daily 1 ferris wheel /
  2 slot machine / 3 tickets / 4 alarm clock / 5 tear-off calendar / 6 clover; Settings 1 wrench / 2 hammer + wrench /
  3 knobs / 4 sliders / 5 nut + bolt / 6 toolbox. Fluent 3D, outlined with outline_emoji.py; picks need an upload (his OK).
- Button click sounds: Roblox's Small Click / Bright Click / Cute Pop / Paper Swipe unless he picks others.

## Watch out
- Never drive his mouse / screen (Vault/memory/no-screen-takeover.md); Figma Starter plan: ~20 read calls a month.
- Not tested: gamepad, a real phone, a full server's chat / player list, real Robux buys of the new products.
