# Launch checklist (Brice)

Everything in the game is built and tested in Studio. These steps need your account, your eyes and ears, or
real players. Do them top to bottom; after pasting Ids, Script Sync puts them into Studio, then Ctrl+S and publish.

## 1. Passes (Creator Hub > Creations > TROLL Ragdoll Tower > Monetization > Passes > Create a Pass)
For each: name, description, icon (512x512), Save, then turn on "Item for Sale" and set the price. Copy the pass Id
(the number in its URL) into `src/ReplicatedStorage/Shared/Store.luau` -> `Store.Passes.<Key>.Id`.

| Key in Store.luau | Pass name | Reference price (R$) | What it gives |
|---|---|---|---|
| Admin | Admin | 1499 | Admin panel: 12 commands, everyone or one player |
| MiniAdmin | Mini Admin | 599 | 6 commands, one player at a time |
| RainbowCarpet | Rainbow Carpet | 399 | Flying carpet forever (the top's prize is this server only) |
| GoldenCarpet | 2x Faster Golden Carpet | 39 | The fast carpet forever |
| GrappleHook | Grapple Hook | 299 | Grapple hook |
| BanHammer | Ban Hammer | 199 | Ban Hammer |
| SpeedCoil | Speed Coil | 8 | Speed coil |
| JumpCoil | Jump Coil | 99 | Jump coil |
| StarterPack | Starter Pack | 48 | 3 escapes (once) + the Piggyback carry animation |
| DragAnimation | Drag Animation | 99 | Drag carry pose |
| BarrelAnimation | Barrel Animation | 99 | Barrel carry pose |
| OverheadAnimation | Overhead Animation | 99 | Overhead carry pose |

## 2. Developer products (Monetization > Developer Products > Create)
Same: copy each Id into `Store.Products.<Key>.Id`.

| Key | Product name | Reference price (R$) | What it does |
|---|---|---|---|
| RagdollEveryone | Ragdoll Everyone | 99 | Every other player in the server flies |
| Escape | Escape | 19 | +1 escape, used at once if you're being carried |
| SkipPlaytime | Skip Playtime Reward | 16 | Unlocks the next playtime reward now (also the WATCH AD reward) |
| SkipAnimation | Skip Animation Timer | 19 | Unlocks the next timed carry pose now |

Until an Id is set: Studio gives it free as a test, the live game says "coming soon". Prices on the lobby signs and
in the menus update themselves from Roblox once Ids are in.

## 3. Rewarded ads (optional)
Creator Hub > the experience > Monetization > Ads: turn on rewarded video ads. Roblox shows them only to players it
allows; the WATCH AD buttons appear only when an ad is available.

## 4. Badges (Creator Hub > the experience > Engagement > Badges)
Create these and paste each Id into `src/ServerScriptService/Server/Badges.luau`: Welcome to the Tower, First Throw,
100 Throws, Halfway Up (Floor 10), Reached the Top, Lava Runner. (The first few badges a day are free to create.)

## 5. Group (optional)
For the "like the game & join group" Balloons: put your community's Id in `Store.GroupId`. With 0, anyone can claim.

## 6. Listen and look
- Sounds and music: `src/ReplicatedStorage/Shared/Sounds.luau` lists each one with its name; swap any you don't like.
- Prize names, prices, playtime unlock times: `MapConfig.LobbyShop` / `PlaytimeRewards`, `Shared/Store.luau`,
  `Shared/CarryPoses.luau` (Unlock minutes).
- Click every HUD button and window once on PC.

## 7. Two-player test (Studio: Test tab > Clients and Servers > 2 Players > Start)
1. Player 1: walk up to Player 2, press E (Grab). Player 2 should be lifted in a hug, kicking.
2. Player 1: press Q. Player 2 flies, tumbles with a rainbow trail, BONKs off walls, gets up after landing.
3. Grab again; Player 2 presses E (ESCAPE): with 0 escapes it offers the Escape product (Studio: free test).
4. Wait 60 s while carried: you're let go automatically.
5. Throw Player 2 into a group of players: they get knocked over (OOF).
6. Slap / Ban Hammer (Admin panel or DevGive in Studio) each other; Admin panel commands on the other player.

## 8. Avatar type
Game Settings > Avatar > Avatar Type: R15. The carry poses and item swings are made for R15 bodies (R6 players
still ragdoll and get carried, but in a stiff pose).

## 9. Saves in Studio (optional)
Game Settings > Security > Enable Studio Access to API Services, so saves and leaderboards can be tested in
Studio (they use their own "Studio_" stores; real players' saves are never touched by Studio).

## 10. Publish
File > Publish to Roblox, then in Creator Hub: fill in the experience questionnaire (maturity), set the icon,
thumbnails and description (`marketing/STORE_TEXT.md`), make it Public.
