# Ragdoll Troll Tower code map: Camera, client scripts, Daily wheel, Settings, Sounds, Admin pass, Analytics, pop-ups

One page of DEVELOPER_NOTES.md (the index: DEVELOPER_NOTES.md next to dev/). Keep it current: replace stale text instead of appending history.

## Client, menus, sounds, passes

- Camera: Roblox's own (Brice, 2026-10-14, after trying lens looks: "make the camera stock like it usually is"; the
  lens script Camera.local was removed, it's in git history before this). Zoom-out limit: the place's StarterPlayer 128.
- `src/StarterPlayerScripts/Chevrons.local.luau`: the moving floor arrows (see ChevronPath below).
- `src/StarterPlayerScripts/Swings.local.luau`: the troll course's swings (see Workspace.TrollCourse below).
- HUD buttons wait for Shop's pass check (player attribute PassesChecked, set at the end of checkPasses): an owner's
  Starter Pack flashed on spawn before (Brice, 2026-10-14). Tested: not shown before the check, buttons after it.
- Chevrons.local: the lobby's arrows (paths inside Workspace.Base) are off (LOBBY_ARROWS false, Brice: keep the code);
  the coil course belt's still show.
- `src/StarterPlayerScripts/TrollButtons.local.luau`: the coil course's sweeper bar and conveyor belt (see Workspace.CoilCourse).
- Daily Rewards wheel (Brice, 2026-10-14; GameConfig.Daily, odds Brice OK'd): `Server/Daily.server.luau` owns it,
  remote Daily. "Claim": Saves.claimDaily gives the streak day's spins (day N = N spins, 1-7, then day 1 again) once
  Daily.Every (24 h) after the last claim; claimed again within Daily.Grace (48 h) the streak goes on, else day 1
  (agent's pick). "Spin": costs 1 Spins, the server rolls Daily.Prizes by Chance and answers ("Result", slice); a
  Forever / Spin prize is given at once (leaving mid-spin keeps it), the rest after SpinTime + 0.2 s. Forever ->
  Saves.markWon (already owned: Daily.Duplicate 3 spins); Life -> ItemTake free (MagicCarpetTop also sets
  OwnsMagicCarpetTop); Grant -> ItemGranted (Escape x1 / x3, PlaytimeSkip, Nuke); Spin -> +1. Chance <= Daily.Rare (1%)
  -> a toast to the whole server. Bought spins: products Spins1 (3718533179, R$ 25) / Spins5 (3718533265, R$ 99),
  ShopItems Spins = count, PaidRandom = refused in Shop's ShopBuy where PolicyService says
  ArePaidRandomItemsRestricted (Studio: allowed if the check fails). Studio only: workspace DevDailyReady = true skips
  the 24 h once. `Shared/DailyUI.luau` (Hud's Daily spec, window width 960): the wheel never turns as a GUI object
  (Roblox stops clipping inside rotated things: Brice saw colors spill); buildWheel's setAngle redraws it each frame:
  two half-wheel holders (ClipsDescendants) each painted with round half-discs cut by a hard-step UIGradient
  (Rotation = a - 180 leaves a .. a + 180 opaque), first the slice across the holder's start, then each slice starting
  inside it by start; lines (over everything), pictures and words on spokes turned to their angle. Pictures:
  DailyUI.roundIcon (the store icons are 150 x 150: middle 132 px, rounded), sized to fit inside their slice
  (ICON_AT 0.35 out, 2 * ICON_AT * sin(STEP / 2) * 0.95 across). The spin eases out (quint) 5 rounds onto the
  slice in Daily.SpinTime with a tick per slice; then a pop-up, confetti, a gold flash for a rare prize. Right
  column: day tiles, spins, SPIN, CLAIM / countdown, buy bars (hidden where restricted), ODDS (% and 1 in N).
  Tested in Play with real clicks: claim gave 1 (day 1), DevDailyReady claim gave 2 (day 2); spins landed where the
  server rolled (spin again +1, fly swatter in hand, carpet till you die in hand, playtime room opened, 1 escape
  0 -> 1); saved Spins / DailyAt / Streak and loaded back after a rejoin; 100,000 rolls of the server's method
  matched every Chance; the wheel looked right at rest and mid-spin (screenshots). Not tested: a real Robux spin buy,
  a forever win / duplicate, the rare toast, the nuke prize.
- Settings window (Brice, 2026-10-14: music, sound effects, the aim line; he said no to a shake / flash switch,
  hiding players and low effects): `Shared/SettingsUI.luau` (fill, Hud's Settings spec): three rows. Music volume:
  a studded slider 0-100% (drag or tap; steps of 5%), SettingMusicVolume 0..1 (nil = 0.5 = Music.Volume, 100% =
  twice that, 0 = off). Brice dropped the Music ON / OFF row and the corner mute button for it. Sound effects and
  Throw aim line: a studded ON / OFF bar, SettingSounds (Sounds.play skips every effect; StudUI.muted +
  UiFx.setMuted silence the button clicks) and SettingAim (Troll.local hides the aim line). All are your own player's
  attributes, which only your game sees (nil = on). Distance blur (2026-10-20, Brice: "a button that disables and
  enables it in settings"): SettingBlur turns the place's Lighting.DepthOfField on / off on your screen only. Four
  rows: ROW_TOP 0.073, ROW_PITCH 0.235, ROW_H 0.17 (centred, measured on a screenshot). Tested with real
  clicks and a drag: the toggles went OFF and effects stopped; dragging the slider to 80% set the music to 0.12.
- Sounds (Brice's picks, 2026-10-14; options and ids: docs/SOUNDS.md): `Shared/Sounds.luau` holds the effects and
  play(name, at?, scale?) (client only; every effect at LOUDNESS 0.75 of its listed volume: Brice, "all sounds 25
  percent quieter", the UI clicks in StudUI / RBLX_UI AudioConfig too; a 3D Sound on a part / attachment / spot, or everywhere when `at` is nil;
  Boom gets an EQ bass boost and a reverb tail and plays at 0.7 speed, ~5.8 s). Each game plays its own copy from what
  it already sees, nothing extra on the network: `StarterPlayerScripts/Sfx.local.luau`: Fx "Boom" (the nuke) ->
  Boom; Fx "Hit" with "SWAT!" -> Swat on the one hit, "BONK!" (the frying pan) -> Pan1 or Pan2 at random (Sounds.hit;
  the swinger's own game plays its hit at once and skips the server's: Items.local, HitHeardAt); a swatter or pan
  swing (any character's SwingAt change; your own set locally first, the server's echo skipped within 0.25 s):
  Whoosh1 or Whoosh2 at random, started so it's loudest (WHOOSH_PEAK 0.11 s in, played from 0.10) at SWING_PEAK
  (swatter 0.2 s: the sweep; pan 0.35 s: the slam, before the clank at ~0.39); tested: 9 swings, 9 whooshes on the
  hand, each started 0.24 s after the pan's SwingAt; any limp body (TrollCharacter + Ragdolled) whose torso was
  falling faster than 28 studs/s and stopped 24 of it in one frame (or faster than 28 overall and lost over half and
  24 of it: a wall) -> Land, always full volume (Brice), 0.35 s between two; only the clip's first slam (from 0.09 s:
  its silent start measured with AudioAnalyzer; to 0.6 s: its later stair thumps cut). Clip parts: Sound
  PlaybackRegion / LoopRegion (`from` / `to` in Sounds.List). Sounds.preload() (Sfx.local) keeps one loaded copy of
  each sound in SoundService.SfxTemplates and every play clones it: a brand-new Sound took 0.2 s+ to load before it
  made a sound; a clone starts in 1-2 frames (measured). Round 2 (Brice's picks): Fx "Throw" / "SuperThrow" -> Throw,
  "Grab" -> Grab, "Escape" -> Escape, "Hit" + "ROCKET!" -> Rocket, "AdminSpin" (Admin.server's spin, with SpinTime)
  -> Spin looped that long, "AdminJail" (Admin.server's jail) -> Jail, "Nuke"
  -> NukeSiren (0.45, its first 2.6 s looped through the warning + fall) + NukeFall when it drops, everywhere,
  "NukeReward" -> Bought, "TrollPress" (TrollButtons.server on a press, the cap) -> TrollPress, "Bought" (Shop's
  grant, to the buyer only, passes and products) -> Bought (a ding, everywhere). Tested in Play: every sound starts
  within 2 frames at its trimmed start; a real step on a TROLL pad played TrollPress; Spin looped and was gone after
  its time; the others from fake Fx. Not tested: a real Robux buy's ding (Studio's buy prompt), a real admin spin. Items.local's shoot(): GrappleShot at the muzzle, GrappleZip on the hook when it catches (hold > 0).
  Admin BOOM keeps Roblox's own Explosion sound.
  `StarterPlayerScripts/Music.local.luau`: GameConfig.Music: the APM track(s) in Tracks in turn (just Funky Disco
  Beats since Brice dropped the other two), Volume 0.075 (Brice halved it), everywhere
  (LobbyOnly false since Brice asked; true = full inside LobbyMin / LobbyMax, the Base box, faded out elsewhere over
  Fade 1.5 s); only the Settings slider sets its volume. Tested in Play: all 8 ids load; Funky Disco Beats loops at
  0.075 on the coil course too; Boom (EQ + reverb, 5.8 s), Swat and Land played from a fake Fx / a real throw; a real grapple
  shot played GrappleShot then GrappleZip on the hook.
- Admin pass (Brice, 2026-10-14; ShopItems Admin, pass 2037182315, R$ 799; GameConfig.Admin): the HUD's ADMIN window is
  `Shared/AdminUI.luau` (fill): without the pass, what it gives + a studded R$ bar (ShopBuy "Admin"; Shop's `sold`
  allows it); with it (player attribute OwnsAdmin, set by Shop's pass check) a panel (Brice, 2026-10-14: list on the
  left, buttons on the right): PLAYERS, a vertical ScrollingFrame on the left (x 0.02, w 0.28; YOU first, then by name;
  rows sized in pixels from the list, ~5.3 in view, rebuilt 0.15 s after the list's size settles; mouse wheel / swipe);
  on the right TROLL THEM five power bars (3 + 2, ROCKET / FLOP / JAIL / SPIN / BOOM), SIZE five bars (x0.5-x2), TIME
  2 x 2 (Morning 7 / Day 14 / Sunset 18 / Night 0); while a power cools down its bar wears a dark StudUI.cover over the
  whole tile with the countdown (its word hidden) and is off (holder attribute Disabled: no grow, sound or click); sizes
  have no countdown. Tested in Play: 12 rows scroll with the wheel, x2 from the new spot works.
  `Server/Admin.server.luau`: remote AdminUse(power, who, value): pass, per-power cooldown (Cooldown table: the five
  powers 60 s, Brice 2026-10-14; Size 0.5 only against spam; Time 10), a target in the server not in a spawn bubble or held / holding (yourself allowed). Rocket = Throw.fly up
  RocketUp 170; Ragdoll = Throw.fly 6 up ("FLOP!"); Jail = an anchored 18-part cage (floor, roof, 16 bars, scaled
  with the body) for JailTime 10, character attribute Jailed; Spin = an AngularVelocity on the root (the server makes
  it, the player's own game spins the body) for SpinTime 3, then Throw.fly ("DIZZY!"); Explode = an Explosion (looks
  only, BlastPressure 0) + Throw.fly sideways 70 + up 55 ("BOOM!", fire); Size = Model:ScaleTo (until death; not while
  limp), then WalkSpeed, JumpHeight and JumpPower put back (ScaleTo scales them: x0.5 walked 8, x2 32; Brice:
  every size walks and jumps like x1; tested through the real panel: x2 and x0.5 both 16 studs/s, JumpHeight 7.2,
  JumpPower 50); Time = Lighting.ClockTime tweened, back to the place's own when the admin who set it leaves. Refusals: a
  toast (Remotes.notify); an admin being held (Carried) can't use any power until let go (Brice, 2026-10-14; tested:
  FLOP refused with the toast while held). Throws blame the admin (Trolls). Troll.local: a rainbow ADMIN BillboardGui above the
  Trolls count, and TextChatService.OnIncomingMessage puts a rainbow [ADMIN] before an owner's chat messages.
  Tested in Play (Brice owns the pass as the creator): the window opens with the panel; JAIL caged me (the bar showed
  54), a real click on ROCKET launched me limp, x2 -> scale 2.00, SPIN turned me at 24 rad/s then I went limp, Night
  -> ClockTime 0, BOOM threw me limp (44 studs/s) and a second BOOM inside its cooldown was refused, FLOP answered.
  Not tested: on another player (2-player test), the time going back when its admin leaves.
- Analytics (`Server/Analytics.luau`, started by Main; Brice 2026-10-14: first actions, where they leave, what they open):
  journey "Visit" (places every 1 s after 2 s there: Lobby, Tower levels 2-4 / 5-7 / 8-10, Top room, the rooms, courses
  and arena by per-piece boxes, Lava, Outside; plus actions, windows, buys, Left game; first 40 steps a visit), onboarding
  funnel for new players (PlaytimeBefore 0: Joined, 1 / 5 / 10 / 15 / 20 / 30 min), funnel "Tower climb" per life
  (Spawned, Level 2-10, Top room), funnels "Troll course" / "Coil course" per life that goes there (Brice, 2026-10-14:
  the side routes made the climb funnel unfair: Entered, milestones = the builders' section Models grouped (ROUTES in
  Analytics: troll course 10 steps, coil course 8), End box, Took the prize = an ItemTake while in the end box; boxes
  are each section's bounds + 3 / 20 / 3, steps only go forward; tested in Play: all steps in order, a death starts a
  new life's funnel), custom event "Route" (Tower when a life reaches level 2, or the side course entered), funnel "Shop" (Looked: a store window or the first buy press; Buy prompt from
  Shop.use; Bought from ItemGranted for passes / products), custom events Action / Window opened / Admin power /
  Bought / Left game with the detail in CustomField01. Remote UiOpened(key) from Hud.local's toggle (whitelisted, 0.5 s).
  Studio sends nothing: lines go to workspace attribute AnalyticsLog (last 40). Tested in Play: places, Grab, Throw,
  Settings opened, shop Looked + Buy prompt (Nuke), Tried on outfit, Outfit buy prompt, Left game; no errors. Not
  tested: a real purchase's Bought step, live data in Creator Hub.
- Pop-ups (Brice, 2026-10-14: "any pop ups at the top ... just like our buttons ... aside from the shadow at the bottom
  since they arent pressable"): every message is `Shared/StudUI.toast(text, {Color, Duration})`: a studded plate
  (`StudUI.plate`: a button's face, shine, studs and thin outline; no lip, no shadow) in its own ScreenGui StudToasts
  (DisplayOrder 50) at the top middle, sized with the screen like the HUD, up to 3 stacked (the oldest goes), popping
  in and shrinking away; it returns a dismiss function. Users: the server's Remotes.notify(player, text, kind) (kind
  "error" red, "success" green, else blue: Troll.local), the shop's ShopNotice (green for "Bought / Got ...":
  Pedestals.local; it was Roblox's grey corner notification), the throw tip (green, two lines). Roblox's own chat and
  purchase prompts can't be restyled. Tested in Play: a red, a green and the two-line tip stacked at the top, all gone
  after their time, no errors.
