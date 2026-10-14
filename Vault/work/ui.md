# UI: HUD, Shop, Starter Pack, Admin panel, Settings done; Daily / Animations windows next (2026-10-14)
Code map: docs/DEVELOPER_NOTES.md "HUD", "Shop window", "Starter Pack", "Admin pass", "Saves". Look rules:
Vault/memory/studded-buttons.md. Store items (names, prices, descriptions, icon prompts): marketing/store-items.md.
First work order: docs/archive/HUD_PROMPT.md. Figma mockup (outdated): figma.com/design/xbqEkMpJjO5VVEo3hNGF6m.

## Now
- Hud.local + Shared/StudUI: Starter Pack (27% OFF tag; hidden for good once owned), Shop (cart), Daily, Settings
  left, all EDGE from the left; Admin, Animations (a rendered 3D noob) right. Pictures only, 3D emoji with a thin
  dark outline at 0.8 of the tile (marketing/ui-icons/source/: outline_emoji.py, noob_icon.py). Studs: whole ones
  only; 3 x 3 small tiles, 4 x 4 big ones, 3 rows on bars and title bars, 15 down a window body.
- Windows: one outlined body, the title bar inset 8 px, a small red X in the bar's right end; the backdrop is only a
  dim (right-drag turns the camera; a click on nothing closes). Shop grid sized without the pop animation.
- Buttons: holder attribute Disabled turns one off; StudUI.cover = a dark cover the button's shape (Admin countdowns).
- Music button (StarterPlayerScripts/Music.local): a small blue StudUI tile bottom right (phones: above the jump
  button), a white ♪ (emoji drew faint and gray), a red slash when muted. First draft: Brice may want a 3D emoji icon.
- Pedestals: a red PERMANENT line on passes until owned. Escape: 10 s safe, 3D locks popping around you.
- Ids in Shared/ShopItems; prices = Roblox's public ones (Brice's account shows his Premium discount, ~20% less).

## Next
- Settings window done (Music / Sound effects / Throw aim line ON-OFF bars: Shared/SettingsUI).
- Daily (wheel: docs/DAILY_WHEEL_PROMPT.md, code chat), Animations windows still say COMING SOON: each
  needs Brice's design. Music button, hotbar icons (a Fluent emoji + outline_emoji.py).
- Outfit room: replace the 26 placeholder outfits; Brice to pick the way (bestsellers + his eye / his picks / a mix).
- A real test buy once he publishes (Studio: he owns every pass, so cards say OWNED; DevShowStarterPack shows the pack).

## Waiting on Brice
- Sound picks by ear (now Roblox's Small Click / Bright Click / Cute Pop / Paper Swipe).
- Admin sizes: jump height still scales with size (x0.5 jumps half, x2 double); his call to keep or even it out.

## Watch out
- Never drive his mouse / screen (Vault/memory/no-screen-takeover.md); Figma Starter plan: ~20 read calls a month.
- Not tested: gamepad, a real phone, a full server's chat / player list, two real players with the swatter.
