# Studio testing (Ragdoll Troll Tower)

How agents test changes in this place: setup, Dev switches, recipes. Generic Studio / Script Sync / MCP know-how
(clicking GUI, require, screenshots, LibMP, backup scripts): the studio-testing skill.
Game v1 (scrapped 2026-10-12) had its own Dev switches and map recipes: `archive/game-v1/docs/STUDIO_TESTING.md`.

## Setup
- Code on `master` in this folder. Script Sync mirrors `src/` into the open place. Place edits (non-script) need
  Brice's Ctrl+S; Brice publishes.
- `list_roblox_studios`, pick placeId 100576538975404. Never touch other open places.
- Script Sync roots: ServerScriptService, ReplicatedStorage, ReplicatedFirst -> `src/<same name>`;
  StarterPlayer > StarterPlayerScripts -> `src/StarterPlayerScripts`. Studio setting "Resume conflicted sync on place
  open" = "Always keep local version".
- Validate: no validator; Play-test changes.

## Dev switches (Studio-gated, cleared after every test)
- `Server/DevTools.luau` (Studio only): a test noob (classic noob colours, Workspace.DevDummies.Noob; knocked over it lies limp 3.5 s before getting up: attribute StayLimp, read by the Ragdoll module for NPCs; Brice, 2026-10-15) stands south of
  the spawn at (0, 3, 10) whenever you Play; click it to grab, hold the click and let go to throw; it comes back if
  it dies or falls below y -60 and gets up by itself; you stay limp until you press Space. ESCAPE while held: set `DevEscapes` = 1
  first (the Escape product has a real Id, so with none left it opens the purchase prompt); from execute_luau
  (Client) `ReplicatedStorage.Remotes.Escape:FireServer()` presses it. Workspace attributes during Play (Server), each clears itself: `DevDummies` = n (more R15 dummies),
  `DevDummyGrab` / `DevDummyThrow` = "Noob" (it grabs / throws you), `DevPlayerGrab` = "Noob" (you grab it, wherever
  it is; both take the target's spawn bubble off first: nobody can be grabbed inside one), `DevPlayerLetGo` = "Throw" (the farthest throw, with the swing) / "Drop" / "Timeout", `DevSwatMe` = "Noob" (it swats you: the exact knock of a fly swatter hit, Throw.fly "SWAT!"), `DevEscapes` = n,
  `DevPlaytime` = n (seconds: everyone's JoinedAt moves n earlier, so the playtime hall's walls open sooner),
  `DevMusicOff` = true (set in Edit, saved with the place, Brice 2026-10-14: keep it on so his tests are silent; live ignores it), `DevGroup` = "in" / "out" (you as a member of Brice's group or not: the group room's wall and balloons), `DevReceipt` = "<ProductId>:<PurchaseId>" (a fake product receipt for you through the real ProcessReceipt; the decision lands in `DevReceiptResult`; it writes your Studio save: back it up first), `DevCashAnyone` = true (kills pay Cash alone for any victim; the test noob / dummies always pay in Studio, and they burn in the lava and die when they fall out of the map like players; a real Troll: DevPlayerGrab = "Noob", DevPlayerLetGo = "Throw", then pivot the noob onto the lava: skips the 3-player, AFK and same-victim checks; clear it after). Roblox's
  group join prompt is CoreGui: screen_capture can't see it; a second PromptJoinAsync says "already in progress".

## Test profiles and Brice's test data
- Save data: DataStore PlayerData_Studio_v1 in Studio (never the live PlayerData_v1), key u<UserId>, fields in
  docs/DEVELOPER_NOTES.md "Saves". Studio API access is on (Game Settings > Security; Brice turned it on 2026-10-14).
  Playing in Studio adds to Brice's own test key u24843474; a disposable profile isn't needed for playtime.
- Backup keys for the skill's save_backup / save_restore scripts: PlayerData_Studio_v1 / u24843474.
- The leaderboard (Studio OrderedDataStores PlaytimeBoard_Studio_v1 / TrollsBoard_Studio_v1) stays empty in Studio:
  Brice is hidden from it. To see rows, seed keys from the Server in Play (`SetAsync("u" .. id, playtime * 1e7 +
  trolls)` / `trolls * 1e8 + playtime` for real user ids like 1, 156, 261; the board reads every 120 s) and
  RemoveAsync them after. DataStore writes from Edit hung for good after ~300 in one session (2026-10-15): write from
  a Play server.
- Test a save-on-leave with `player:Kick()` (Server), never Studio's Stop: Stop ends the server ~0.1 s into
  BindToClose, so a save started then lands only sometimes (2026-10-14, seen both ways).

- Every part in Workspace is Locked (Brice, 2026-10-16: "make it where my curser cant move anything"; 2987 parts):
  clicks in the 3D view don't select them, scripts and play are unaffected, the Explorer still selects them. Parts a
  tools/studio build script adds later aren't locked: lock them after (`part.Locked = true`).

## Recipes
- Getting up in a test: press Space (user_keyboard_input) once CanGetUp is true. A `require` of
  ReplicatedStorage.Ragdoll in execute_luau is its own copy: its Ragdoll.stop finds no limp body and does nothing.
  Thrown by the noob: DevDummyGrab then DevDummyThrow = "Noob" (wait out your spawn bubble and the 3 s pair block).
- Smooth copies (how a flying body looks on a screen): tools/studio/body_copy_probe.luau in the Client, fake lag
  first (IncomingReplicationLag 0.2 in Edit, back to 0 after), then a throw; it writes frame-to-frame jerks (over 0.4
  studs = a visible snap), how far the copy plays behind the body, when it froze. Throw several times from open
  ground: a throw into a wall a few studs away always snaps once at the hit.
- Brice (2026-10-12, said twice): no bot-testing of the obby and no new test tools: screenshots + spot checks
  (Vault/memory/no-obby-bot-tests.md).
- Map preview without Play (Edit), for a map built from code: clone its module folder into ServerStorage, require
  the clone's builder, screen_capture with camera_position / look_at_position, then destroy the built map and the
  clone (never leave a built map in the place). A builder that sets Lighting in Edit changes the place: note and
  restore what it touched. Play shows the real look.
- Play screenshots: bind a RenderStep at `Enum.RenderPriority.Last.Value + 100` that sets the camera CFrame, capture,
  unbind.
- Moving the character from the Client (execute_luau): `Humanoid:MoveTo` works; setting `Humanoid.Jump` doesn't (the
  player controls overwrite it every frame): `ChangeState(Jumping)` does; requiring PlayerModule hangs. Long runs: in
  task.spawn, results into a player attribute (one call times out at ~30-55 s).
- Kit (RBLX_UI) buttons: user_mouse_input x/y = the button's AbsolutePosition + AbsoluteSize/2 exactly as read
  (the tool adds the 58 px top bar itself). Press with mouseButtonDown, wait ~100 ms, mouseButtonUp. Escape can't be
  sent.
- Remotes: `RemoteEvent:FireServer` works from execute_luau on the Client.
- `require(Server.Carry)` (or any server module) from execute_luau gets its own fresh copy: none of the game's state
  (who carries whom), so its letGo does nothing and its grab skips the carry checks. Use the Dev switches; only
  attribute checks (ProtectedUntil) answer the same.
- Fly swatter: Server `game.ServerStorage.ItemTake:Fire(player, "FlySwatter", true)` puts one in your hand; place the
  noob 4 studs in front (its ProtectedUntil = nil), then a left click at the viewport's center (user_mouse_input)
  slaps; the noob moving ~4-5 studs = a hit.
- Phones: StudioDeviceSimulatorService in Edit (SetDeviceAsync by id, e.g. "iphone_17_pro": the display name fails), then Play and
  screen_capture; StopSimulationAsync afterwards (setters fail during Play).
- 2-player checks (grab, throw, how ragdolls look to others): Studio MCP is single-client; give Brice exact steps for
  Test tab > Clients and Servers > 2 Players > Start.
- Grab / throw: user_mouse_input on the 3D view (not on a GUI): mouseButtonClick = a grab swing; mouseButtonDown in
  one call, mouseButtonUp in a later one = a held throw (a screen_capture in between shows the charge). To catch a
  twitch, first start a Client recorder in task.spawn (RenderStepped: the body's position step, a limb's angle to its
  torso, ReceiveAge; keep a short ring buffer until the Ragdolled attribute turns on, then ~0.5 s more, into a
  workspace attribute), then trigger the throw in the next call (tool calls run one after another, ~1 s apart). The
  pair block (3 s; 1 s after a set down; none after an escape) and the swing cooldown refuse quick re-grabs: DevPlayerGrab
  and DevDummyGrab clear the pair block, so test it with the real remote: `Remotes.Grab:FireServer(noob)` (Client). Server physics reaches the client only ~15 times a second in Studio Play solo: judge a flight's
  smoothness by eye in a normal Play, not from these numbers.
- Hotbar keys (1-9) can't be sent (VirtualInput: "bound to a CoreGUI core action"): equip with
  `Humanoid:EquipTool(player.Backpack.<Tool>)` on the Client, unequip with `Humanoid:UnequipTools()`.
- Balloons: rising next to the tower walls can catch a truss (you climb it and hang there): test floating in the open
  middle (e.g. x -6, z 6). Falls: teleport up (the fall count restarts on a teleport) and record the Y when the
  Ragdolled attribute turns on.
- HUD (Hud.local / Shared/StudUI): the Hud gui ignores the inset, so a button's AbsolutePosition is already in
  user_mouse_input's space: x/y = AbsolutePosition + AbsoluteSize / 2 as read. Press = mouseButtonDown, ~100 ms,
  mouseButtonUp in ONE call (a lone mouseButtonUp in a later call fails: "duplicate button state"). Check sounds by
  hooking SoundService.StudUI_* Played into an attribute; open windows: Hud.Windows.Window_<key> Visible + UIScale.
  Phone layout: Studio's emulator still reports a keyboard, so set the Studio-only workspace attribute
  `DevTouchUI = true` in Edit before Play (clear it after); device by name via GetDeviceListAsync /
  GetDeviceInfoAsync (iPhone 17 Pro = id "iphone_17_pro", viewport 749 x 381), StopSimulationAsync after.
  Starter Pack button: Brice owns every pass (creator), so it's hidden for him; workspace attribute
  `DevShowStarterPack = true` (Studio only, any time) shows it, clearing it hides it again (the bought path).
- Thumbnail photo sets: tools/studio/thumb_kit.luau (posed, anchored rigs; Brice's own avatar as the troll) in a
  ServerStorage.ThumbnailSets folder, Kit.show puts one set in Workspace only for the shot; Edit quality Level21 and
  FOV 50 while shooting; delete the folder and restore both after. Shots and prompts: marketing/thumbnail-prompts.md.
- Network lag (what live players see): `settings().Network.IncomingReplicationLag = 0.2` in Edit before Play (the
  client sees the world 0.2 s late); set it back to 0 after. Used for the pan / swatter hit checks against a noob
  running (Humanoid.WalkSpeed 32, MoveTo back and forth) in front of you.
- (add each reusable test recipe here; scripts in tools/studio/)
