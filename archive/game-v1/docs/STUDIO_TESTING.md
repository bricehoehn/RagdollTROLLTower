# Studio testing (TROLL Ragdoll Tower)

How agents test changes in this place: setup, Dev switches, recipes. Generic Studio / Script Sync / MCP know-how
(clicking GUI, require, screenshots, LibMP, backup scripts): the studio-testing skill.

## Setup
- Code on `master` in this folder. Script Sync mirrors `src/` into the open place. Place edits (non-script) need
  Brice's Ctrl+S; Brice publishes.
- `list_roblox_studios`, pick placeId 100576538975404. Never touch other open places.
- Script Sync roots: ServerScriptService, ReplicatedStorage, ReplicatedFirst -> `src/<same name>`;
  StarterPlayer > StarterPlayerScripts -> `src/StarterPlayerScripts`. Studio setting "Resume conflicted sync on place
  open" = "Always keep local version".
- Validate: no validator; Play-test changes.

## Dev switches (Studio-gated, cleared after every test)
- `Server/DevTools.luau` (runs only in Studio; each switch clears itself): Workspace attributes `DevDummies` = n
  (R15 dummies around the spawn, grabbable), `DevDummyGrab` / `DevDummyThrow` = "Dummy1" (a dummy grabs / throws
  you), `DevPlayerGrab` = "Dummy1" (you grab it, in your `EquippedPose`), `DevPlayerLetGo` = "Throw" / "Drop" /
  "Timeout", `DevEscapes` = n, `DevGive` = item name or "All". Dummies carry in their `DevPose` attribute.

## Test profiles and Brice's test data
- Disposable profiles: none yet (no save data).
- Backup keys for the skill's save_backup / save_restore scripts: none yet (no save data).

## Recipes
- Map preview without Play (Edit): clone `ServerScriptService.Server.Map` into ServerStorage, `require(clone.MapBuilder)
  .Build()`, screen_capture with camera_position / look_at_position, then destroy `Workspace.Map` and the clone
  (never leave a built map in the place: the server builds its own). Edit shows the place's default lighting and
  the template Baseplate covers the lava; Play shows the real look.
- Play screenshots: bind a RenderStep at `Enum.RenderPriority.Last.Value + 100` that sets the camera CFrame, capture,
  unbind. Server probes: teleport with `char:PivotTo(workspace.Map.FloorNN.Checkpoint.CFrame + Vector3.new(0, 3, 0))`,
  read the player's Floor / Checkpoint attributes.
- Walk tests, not just teleports (teleports hid a blocked door, 2026-10-12): teleport just before a spot, then
  `Humanoid:MoveTo` on the Server and read HumanoidRootPart positions every 0.15 s. Bounce pads work this way
  (floor 3 leg A: start (7, 76, -67), walk to (7, 84, -30), land at y ~87).
- Climb bot: tools/studio/climb_bot.luau (Client): hops section pieces in order, reports where it falls. Run long
  batches in task.spawn and read a player attribute (one call times out at ~55 s). It walks into lava strips and
  can't climb trusses: those FAILs are the bot. Brice (2026-10-12, said twice): no need to bot-test the obby; spot
  checks only, and use the tools here instead of writing new ones. Moving the character from the Client: MoveTo
  works; setting Humanoid.Jump doesn't (the controls overwrite it every frame): ChangeState(Jumping) does; requiring
  PlayerModule from execute_luau hangs.
- Kit (RBLX_UI) buttons: user_mouse_input x/y = the button's AbsolutePosition + AbsoluteSize/2 exactly as read
  (the tool adds the 58 px top bar itself; GetMouseLocation then reads y + 58). Press with mouseButtonDown, wait
  ~100 ms, mouseButtonUp. Works (2026-10-12): Animations window opened, window X closed it. Escape can't be sent.
- Remotes: `RemoteEvent:FireServer` works from execute_luau on the Client (e.g. Remotes.Buy:FireServer("Pass",
  "StarterPack") = a free Studio test buy while the Id is 0).
- Headroom probe: for every block in Workspace.Map, `GetPartsInPart` with a 5.5-tall box on its top surface;
  expected hits only: checkpoint pads on landings, the crown, beams meeting their pads.
- Grab / throw end to end: DevDummies, stand 4 studs from one, user_keyboard_input keyPress E (the prompt), then Q.
  Log `Remotes.Fx` on the Client to see Throw / Bonk / Knock. Side-view shots: a client RenderStep binding that
  reads Workspace attributes `ShotOffset` (Vector3 in the player's flat frame) / `ShotLookY`.
- Phones: StudioDeviceSimulatorService in Edit (SetDeviceAsync by name, e.g. "iPhone 17 Pro"), then Play and
  screen_capture; StopSimulationAsync afterwards (setters fail during Play). Checked 2026-10-12: HUD, THROW and
  touch controls clear of each other on iPhone 17 Pro.
- 2-player checks (grab, throw, how ragdolls look to others): Studio MCP is single-client; give Brice exact steps for
  Test tab > Clients and Servers > 2 Players > Start.
- (add each reusable test recipe here; scripts in tools/studio/)
