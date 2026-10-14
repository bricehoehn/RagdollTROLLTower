# UI: HUD baseline built, cleaned up; camera 32 back, 47.5 degrees (2026-10-14)
Work order + his references: docs/HUD_PROMPT.md. Code map: docs/DEVELOPER_NOTES.md "HUD". Look rules:
Vault/memory/studded-buttons.md. Figma: "TROLL Ragdoll Tower UI" (figma.com/design/xbqEkMpJjO5VVEo3hNGF6m).

## Now
- 2026-10-14 polish (Brice: "clean up the ui make this look professional"): thinner lip, smaller shadow, thinner outline
  on text over buttons, the playtime wall's R$ / WATCH AD buttons now StudUI bars like the HUD.
- Hud.local + Shared/StudUI: Starter Pack (x3 VALUE), Shop, Daily, Settings on the left; Admin, Animations on the right;
  Roblox's studs texture, hover tick / press click, windows pop up and shrink away, click outside / X / gamepad B close.
- Tested in Play (PC 1892 x 1163, iPhone 17 Pro emulator): hover, press, open, click inside stays open, click outside
  closes, layouts, sounds fire. Not tested: gamepad, a real phone, Roblox's chat / player list with a full server.

## Next
- Fill the windows (shop items, daily rewards, settings toggles, carry poses, admin), music button, hotbar icons.

## Waiting on Brice
- His look in Studio; sound picks by ear (now Roblox's Small Click / Bright Click / Cute Pop / Paper Swipe).
- Camera: 32 studs back, 47.5 degrees (framed like the 80 degree / 16.8 view he liked), in Play for his look; START in Camera.local.

## Watch out
- The Figma mockup still has drawn studs and the old two-outline tile: the game is the truth now.
- Figma Starter plan: ~20 rate-limited MCP calls a month (reads / exports); writes are exempt.
