# Ragdoll Troll Tower: Developer Notes (current-state technical reference)

> Living-notes rule: any change to architecture, remotes, save data, config or tooling updates this file in the same
> change. Describe the current state only; this is not a changelog (history lives in git).

## How to use this map (split into pages 2026-10-25)
The code map lives in docs/dev/, one page per area. Find your topic below, read only that page, and update it in
place in the same change as the code (describe the current state only; a new system gets a bullet on the page it
belongs to, or a new page plus a row here). A pointer elsewhere ("DEVELOPER_NOTES 'Grabbing'") names a bullet:
find it in the table, or search docs/dev/.

| Page | Covers | Lines | Inside |
|---|---|---|---|
| [01_state_ui.md](dev/01_state_ui.md) | State, UI kit, prices, HUD, Shop, Starter Pack, StudUI | 128 | State; No game code from v1. Brice scrapped g; src/ReplicatedStorage/RBLX_UI; Prices on screen; HUD; Shop window; Starter Pack; The UI for other games; Shared/StudUI.luau |
| [02_client_menus_sounds.md](dev/02_client_menus_sounds.md) | Camera, client scripts, Daily wheel, Settings, Sounds, Admin pass, Analytics, pop-ups | 128 | Camera; src/StarterPlayerScripts/Chevrons.loca; src/StarterPlayerScripts/Swings.local.; HUD buttons wait for Shop's pass check; Chevrons.local; src/StarterPlayerScripts/TrollButtons.; Daily Rewards wheel; Settings window; Sounds; Admin pass; Analytics; Pop-ups |
| [03_ragdoll_grab_throw.md](dev/03_ragdoll_grab_throw.md) | Ragdoll, Trolls, grabbing, carrying, set down, throwing, RestFreeze | 172 | Ragdoll + grab / carry / throw; Trolls; Grabbing; Carrying; Set down; Being held; Throwing; Throw.fly; RestFreeze; The ragdoll for other games |
| [04_getting_up_falls.md](dev/04_getting_up_falls.md) | Getting up, falls, flailing, smoothness, falling out of the world | 148 | Getting up; Falls; Flailing; Smoothness; Known; Falling out of the world while limp ki |
| [05_rooms_items.md](dev/05_rooms_items.md) | Group room, item pedestals, outfit room, carpets, pan, swatter, grapple, coils, KILL EVERYONE | 348 | Group room; Item pedestals; Outfit room; Poor Man's Carpet; Magic Carpet; Grapple while limp; Frying Pan; Fly Swatter + Grapple Hook; Speed Coil / Jump Coil; KILL EVERYONE |
| [06_world_saves.md](dev/06_world_saves.md) | The place: obby, courses, arena, lava, levels, spawn, lighting, leaderboard, saves | 368 | src/ServerScriptService/Server/Obby.se; Workspace.TrollCourse; Workspace.Arena; Workspace.Base.FloorSigns; Workspace.Lava; Workspace.CoilCourse; Workspace.Obby; The place; Workspace.Level02 ... Level10; Spawn drop; Lighting + sky; Leaderboard; Saves; ServerStorage.Coils |
