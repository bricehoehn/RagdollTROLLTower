# Game design: Ragdoll Troll Tower

Brice decides gameplay; this holds what he decided. Build order: docs/ROADMAP.md. Undecided ideas: TODO.md.
2026-10-12 evening: Brice scrapped game v1 to start over (archive/game-v1/); the decisions below were made for v1:
re-check each with him as its part comes back.

## v2 map (Brice, 2026-10-12): approved
- Built step by step with Brice (sizes and rules: docs/DEVELOPER_NOTES.md "State", CLAUDE.md building rules): an
  80 x 80 lobby box with a see-through camera side, 10 rainbow pastel levels 32 high, rooms off the lobby, the
  cutout, and the tower obby (one lap per level: checker-topped pieces in each level's color, vanishing white
  stairs, glowing white strips that take a third of your health per touch, trusses, hanging platforms on a bar;
  Brice, 2026-10-13: 33% per touch, not a kill). Brice: "the obby is good, I like the
  tower". Open: stronger colors / brighter walls (offered, his call); the lava sea is in (2026-10-14), the top, the outside
  obby past the cutout.

## Grab and throw, v2 (Brice, 2026-10-13; work order: docs/archive/GRAB_THROW_PROMPT.md): built, waiting for his look
- Grabbing: both arms lunge forward to grab, then you hold them. Walking while carrying must look smooth (arms and the
  held body move together).
- Throwing: toward where your character faces, not the camera. Hold to charge, throw on release: a longer hold
  throws farther, the max = v1's throw. The aim guide is a plain, almost clear line along the path (not rainbow dots).
  The release must read as one smooth motion out of your hands (no twitch).
- Picked by the agent (Brice can change any): a tap throws ~30% of the farthest distance (~20 studs), a full charge
  takes 1.2 s; the grabbed body is yanked into your arms with a little hop; while carrying, the walk bob is halved and
  the body bobs with your arms; you lean back while charging and shake a little at full power; the throw is a quick
  two-handed heave up and forward; SUPER throws stay.
- Controls (Brice, 2026-10-13, after trying it: "it looks nice but..."): click to grab: both arms swing out to grab;
  with nobody close it grabs nothing. The arms come down to grab ("looks like a throw" when they came up), and the
  body leans in and pushes off the legs (a lunge pose; the character doesn't move). Click and hold, let go to throw. No Q / E keys, no Grab prompt, no THROW button.
  (Agent: touch = tap / hold the screen, gamepad = R2.)
- Being held (Brice, same day): you can't get out for 120 seconds except by paying 19 R$ (an ESCAPE button for the
  held player; free while testing, products added when the game is done); no resetting to get out. Only the holder
  sees the timer. After a hold, those two can't grab each other for 3 seconds from the let-go (Brice: 2 s to stand up,
  then about 1 s like any grab; was 5 s), 1 second after a SET DOWN (Brice, 2026-10-15) and not at all after an
  Escape; everyone else can (this replaced v1's 3 s "nobody can grab you").

- Reach and distance (Brice, same day: "the range is a little too strong", both): grab reach 6 studs (was 9; 2026-10-13 a stud
  past the arms: 7, then "another stud of reach": 8), the
  farthest throw ~24 studs (2026-10-14: "halve the power"; half again, ~12, was too weak, back to ~24; before: ~49,
  ~65; a tap ~7). Ragdolls should look smooth, not stuttery (his ask: keep refining).
- Getting up (Brice, same day): you stay ragdolled until you jump, and only once your body has stopped moving for a
  moment: 1 second after going limp at the earliest (Brice, 2026-10-14: "make it 1s"; 2 s before that, 3-4.5 s at
  first).
  No jump: you stand up by yourself 10 seconds after going limp (Brice, 2026-10-14).
  Standing up is a smooth half-second rise from how you lay, on every screen (Brice: "a smooth look for both the
  player and those watching"). Thrown bodies leave no trail. (NPCs get up by themselves.)

## Group balloons (Brice, 2026-10-13): built, waiting for his look
- A see-through, studded wall in the lobby (the spot he circled: the small room's doorway on the east wall) with the
  Balloons pedestal behind it, like the reference's "Balloons GROUP" stand. Joining his group bbrriicceeWorks
  (id 564265) "unlocks that wall for that specific character": "basically a way to get them to join my group".
  Balloons raise you very slowly to the top. Once you're in the group the glass wall and its sign disappear
  from your screen (Brice: "once you join the group the iridescent wall and words should disappear"); non-members
  still see them.
- Picked by the agent (Brice can change any): a "🔒 GROUP ONLY / Join bbrriicceeWorks to get in" sign on the glass;
  bumping the wall opens Roblox's join prompt; the balloons lift you at 3 studs/s (~2 minutes) to the top room's
  floor level and hold you there to drift in; they pop when you land up there, after 30 s up there, or when you jump
  (let go), get grabbed, grab someone or go limp; you hold them overhead in your right hand.
- Grab cooldown (Brice): half a second between grab swings, no spamming (1 second until 2026-10-14: "do .5").
- Balloons, second pass (Brice, same day): a hotbar item ("press 1 to use the balloons and press 1 again to fall");
  lost when you die (take them again in the group room); rise a little slower (2.5 studs/s); hang straight under
  them; never get stuck under something (you slide out to open sky, then keep rising). Agent: no auto-pop any more
  (you hang at the top until you press 1); grabbed, grabbing or limp = you let go (they stay in the hotbar); no
  grabbing while you hold them.
- Pedestal layout (Brice, same day, drawn on screenshots): a row of 4 evenly spaced along the green platform north
  of the spawn (like the reference's KILL EVERYONE / Rainbow Carpet / BAN HAMMER / Grapple Hook row); 4 down the
  long east hall with a see-through wall between each and one at the beginning. Agent's pick (from his 5th photo,
  the reference's "Time Left" glass): playtime this visit, 5 / 10 / 15 / 20 minutes, a countdown on the next wall,
  each player's walls open for them only; rejoining starts again. Brice (2026-10-13, his reference's photos): the
  next wall shows its room's item, "Time Left to Unlock" and two buttons, R$ 16 (placeholder: the reference's) and
  WATCH AD, either one opens it now; only rooms with an item sell it. Room 1 = the fly swatter, free until you die
  (not the lobby's buy-for-good one); room 2 the jump coil, room 3 the speed coil (the frying pan since 2026-10-15), room 4 a Rusty Grapple (Brice,
  2026-10-14: "only goes 50 studs and has a 5 second cooldown", then "increase rusty grapple to 70 studs"), each wall with its own timer. Nobody can take a room's item before
  their own wall is open (Brice: "otherwise someone can throw them thru the 1 stud wall").
- Outfit room (Brice, same day, reference photos): mannequins on brown studded podiums with green BUY signs along
  both walls and the back; BUY puts every item of that outfit into one Roblox purchase; E = Try On. Agent's picks:
  26 podiums 4 apart (whole tiles), placeholder outfits from the catalog (themes like All Black, Angel, Ocean, Cozy
  Teddy, Baddie, Pink Y2K...), F / ButtonY = Buy for keyboard and gamepad, Try On again = Take Off.
- Held items (Brice, 2026-10-13: "once purchased, u dont have them in ur hand, but u simply grab them from the
  pedistool to equipt"): the Magic Carpet, Fly Swatter and Grapple Hook are sold for Robux on their pedestals; owners
  press the pedestal (Equip) to put the item in their hand; it stays in the hotbar until they die, then they grab it
  again. Nothing is handed out on spawn (the carpet too: Brice picked "same as the others").
- Fly Swatter (Brice, same day): hold it; a slap from right to left (click / tap / R2) with a bit more reach, whoever
  it hits goes limp and is pushed a few studs; smooth back into the hold. Agent's picks: held out at 45 degrees, 9
  studs reach in front and to the sides, ~6 studs push away and to your left, 0.8 s between swings, "SWAT!".
  2026-10-15: held low at the side, pointing forward ("arm bent down, with the swatter facing forward ... when we
  click to slap itll raise the arm slap and lower the arm again", "hold it lower down at my side"); the slap half a
  stud lower ("seems to aim like half a stud too high"); it only hits during the slap, not just by touching.
- Grabbing with items (Brice, same day): no grabbing on the magic carpet, but someone you already hold comes along
  and you can throw them from it; holding the grapple hook, a click next to someone grabs them (otherwise it fires); the fly swatter always slaps.
- No stun-locking (Brice, same day): after a slap lands, the swatter can't hit anyone again until the one hit could
  get up, plus 1 second (~4.7 s). Not the grapple (Brice took that back): it yanks every 1 s.
- Frying Pan (Brice, 2026-10-15; model: docs/BLENDER.md): "work just like the fly swatter" (knocked limp a few
  studs, the same cooldown and safe time), but swung overhead and slammed down on the head ("the arm should pull it
  up then push it down and let it go bong on contact w person ... rather than a slap like the fly swatter"; then
  "too linear going up then back down ... more natural, a tad bit slower": a whip-like swing with a bounce; then
  "swing up a lil slower than when it swings down ... swing a little lower", no slow drift back into the hold, and
  held pointing a little down: "when holding it its damn near pointing in the air thats odd"; then "walking around
  with a pan like this doesnt look natural" and the swing "a little to linear ... elbow kinda swings outwards from ur
  body in": carried on the shoulder, the elbow swings out going up and back in coming down, the pan tipped in; then
  the pan on the shoulder, not in the head, a gentler wrist, the arm a few degrees clockwise, and the slam on through
  to the top of the torso, flat: stopping on the head "looks odd when u arent hitting anything"). A hit
  takes 5 health (9 at first, then "lets make it do 5dmg"), only from a real swing (click / tap / R2) that makes
  contact and ragdolls them: "just touching someone does no dmg". Hit sound: pan clank 1 or 2 (docs/SOUNDS.md "Frying
  pan hit") at random each hit ("randomly, not back and forth"). Free in the playtime hall's room 3, 2nd to last
  before the Rusty Grapple, in place of the speed coil ("put this item in the timer box ... replace one of the
  coils"). The clank on time (he heard it "like half a second late"): the swinger hears their own hit at once.
  Agent's picks: "BONK!" pop-up; knocked straight away, not to your left; the shoulder carry (the other option shown:
  low by the hip).
- Falling limp (Brice, same day): arms and legs flail like someone scared while flying through the air (arms flung
  up and windmilling, legs kicking), still a ragdoll; limp again once landed.
- Grapple Hook (Brice, same day: "both"): fire where you aim; a player gets yanked to you limp; a wall pulls you up
  to it; range ~100 ("idk how exactly we should do it"), 125 since 2026-10-14 ("make the regular grapple hook go to
  125 studs"). Agent's picks: the hook flies out on a rope (~0.3 s at 100
  studs), the pull is 110 studs/s with a hop at the end (aim at a floor's top to land on it), hooked players land a few
  studs in front of you ("YOINK!"), 1 s between shots; a grapple pull isn't a fall. Works while you're limp (Brice,
  2026-10-14: "so even if someone throws u u can shoot it to save urself"): walls and floors only; when it catches you
  get up at once and it pulls you there; held when someone grabbed you, it's back in your hand as you're thrown.
- Troll course (Brice, 2026-10-13, his reference's outside course as the trend; our own layout): out of the lobby's
  west cutout, a few hop tiles, then it turns and goes straight (Brice's drawing), in the air, sky blue: blocks, a
  big ramp with a TROLL pad at the top that drops a giant boulder which rolls down the ramp onto whoever is climbing
  it (50% of your health on impact and limp; Brice: "see the ramp to make the ball fall"), pads, four candy bubbles
  with a TROLL pad after them that pops them for 3 s, a kill-strip lane, a zigzag, a truss climb, a peg and three
  swings (boards on ropes hanging from a frame, swinging back and forth along the path; Brice: "make sure bars are
  suspending them"; agent's picks: 3 s a swing, ~4 studs each way, each a sixth of a swing behind the one before),
  then the course turns right (Brice's drawing: "L shaped") onto white
  planks spread out to jump across with a TROLL pad after them that pops them, tiny cubes, studded balls, big blocks, white vanishing
  stairs, and a box the size of the top room with the Poor Man's Carpet: brown, raggedy, patched, free, slow (Brice:
  half the magic carpet's speed, then slower: 26 studs/s). TROLL pads (Brice): small, flat, sleek and studded, green, red while they wait (10 s); a
  sign names who pressed it; a death they cause is a Troll for the presser. About 3x the first version's obby
  (Brice). Under it all, a lava sea 50 studs down (Brice, 2026-10-14: "do lava"; his pick of dark rock with glowing
  cracks, turned pieces so it isn't uniform; a warm sunset sky above it, his pick): touching it flings you up limp and on
  fire, then you die and respawn in the lobby.
- Leaderboard (Brice, same day): the player list shows Playtime, highest at the top. 2026-10-14: all the time ever
  played (saved), not this visit ("ALL playtime should count"); the playtime hall's walls still count this visit.
- Magic Carpet (Brice, 2026-10-13): sold in the lobby (399, yours for good, still taken from that pedestal) and free
  from a pedestal in the middle of the box at the top of the tower (you have to get there); 3x faster (120
  studs/s), then a third slower (80; Brice, same day: "too fast"); a little smoke trail behind it; at rest it
  slowly lifts and settles like it's hovering (Brice, same day).
- Coils (Brice, same day): Roblox's classic coil, the red Speed Coil (run 2x) and the blue Jump Coil (jump 2.5x: 18
  studs; while it's out, falls never ragdoll you: Brice, 2026-10-14), 8 R$ each, on their own pair of pedestals on the ground floor, against the lobby's east wall by the group
  room's doorway (Brice drew the spot). Worn around the whole right arm, not held (Brice, 2026-10-13: "like the arm is
  wearing it"). Free ones at the coil course's end (below).
- Coil course (Brice, 2026-10-13, drawn): a second outside obby out of the north exit, an L (east, then north), ending
  in a box with a free Speed Coil and Jump Coil, well away from the troll course's box. Two new TROLL pads (Brice: "be
  creative, something different"; agent's picks): a conveyor belt that normally carries you forward and, trolled,
  runs backward fast for 3 s, throwing everyone on it off its start; and a sweeper, a red bar turning around a post on
  a big square floor (jump over it or it knocks you limp; the corners are safe) that, trolled, spins fast for 6 s.
  Light purple.
- Grapple hook (Brice, same day): with it in your hand a fall never makes you limp, so you can grapple out of it.
- Magic Carpet (agent's picks while Brice was away, 2026-10-13): a hotbar item (press its number to sit on it, again
  to get off, like the balloons); fly toward where the camera looks while you move (look up to climb, down to dive),
  hold jump to rise, let go to hover; 40 studs/s; no grabbing while flying; getting off high up = a big fall (limp).
  Brice (same day): you and the carpet tip up / down with where you look, and turn quickly with the camera.
- KILL EVERYONE (agent's picks while Brice was away, 2026-10-13): a giant copy of the nuke falls down the tower's
  middle in ~2.6 s with a banner naming the buyer, then a flash, shake, fireball and shockwave; everyone else goes
  limp and flies up and outward (off the obby if they're on it); the buyer and anyone in a spawn bubble are spared.
- Spawn bubble (Brice, same day: "where the clear globe is around you, you shouldn't be allowed to be picked up"):
  nobody can grab or knock you while any bubble is on you. 5 s bubble, 5 s safe (Brice; Grab.SpawnProtection): one
  bubble, ours; the game turns the spawn point's own off (it lasted 10 s while the protection lasted 4 s). A grab
  at someone in a bubble is just a swing at nothing, no words (Brice: "leave it wordless").
- Falls (Brice, same day: "when you fall a certain amount of studs you'll always ragdoll ... maybe 20 studs, test
  and see"): 20 studs below your highest point since leaving the ground. Measured: a standing jump rises 7.5, drops
  of 15 and 19 don't ragdoll, 23 and 40 do (limp after 20.8); a jump off an 8-high block falls ~15.5.
  Then (2026-10-14) "double the studs it takes to begin ragdolling": 40 studs.
- Own falls on your own client (Brice OK'd, same day: "do 1 fix"; done): no mid-air pause when your own fall makes
  you go limp (your own game keeps simulating your body; throws, knocks and drops stay server-owned). Re-centering the two spawn pedestals: later ("we still got more to add").

## Starter Pack (Brice, 2026-10-14)
- Both coils + 3 Escapes, R$ 29: a pass; the coils are owned like bought ones, the escapes are handed out once ever
  and saved until used. Worth R$ 40 one by one (Escape R$ 8: on purpose, Brice 2026-10-14) for R$ 29: the HUD tag
  says "27% OFF" (Brice: "x1 VALUE ... fix").
- Prices (Brice, set in Creator Hub 2026-10-14; what players pay, read logged out from Roblox): Starter Pack 29,
  Magic Carpet 399, Grapple Hook 399, Fly Swatter 89 (49 since 2026-10-15), Painful Pan 89 (2026-10-15), coils 8 / 8,
  KILL EVERYONE 89, Escape 8, Unlock Now 16. The
  game shows the same (Shared/ShopItems Price). Creator Hub and Studio show Brice ~20% less: his Premium discount.

## Admin pass (Brice, 2026-10-14)
- R$ 799, the HUD's ADMIN button. Powers on anyone in the server (yourself too), each with its own wait, never on
  someone in a spawn bubble or being held, no kick / ban / fly / god mode: Rocket (launched up, limp), Flop (collapses
  limp), Jail (a cage for 10 s, then 1 min before the next: Brice), Spin (spins, then goes limp when it ends), Boom
  (blown up, limp), Size (x0.5 to x2, yourself too, until you die), the map's time of day for everyone (back to
  normal when that admin leaves), a rainbow ADMIN tag over your head and in chat. Waits (agent's picks): Rocket 30 s,
  Flop 20, Spin 30, Boom 45, Size 15, Time 10.

## Camera (Brice, 2026-10-14)
- A longer lens than Roblox's (70 degrees, ~17 mm): he asked for 50-55 mm, tried 50 mm ("way too strong"), then 35, then
  30 (the agent's thought: a bit narrow for judging jumps and seeing grabbers coming, ~26 suggested), 23 and 20, then
  "what if we did 23 with a 80 degree view" (80 degrees, the camera 16.8 studs back: "nice"), then "lets do 30mm and
  pull it back ... to be similar compare to this view": a 30 mm look (43.6 degrees), the camera 35.2 studs back ("too
  strong"), 32 studs back at 47.5 degrees (~27 mm), then "do 23mm": a 23 mm look (55.1 degrees) with the camera 27
  studs back, you the same size on screen as in the 80 degree view. Then (same day): "make the camera stock like it
  usually is": Roblox's own camera again (70 degrees, Roblox's start distance).

## Decided (Brice, 2026-10-12)
- Genre: troll tower obby (the "TROLL ___ Tower" trend) with ragdoll as the twist.
- Reference: TROLL Hug Tower (roblox.com/games/103037106396302): Brice likes every part of it. Match its features and
  feel; floors, art, names and code are our own.
- Map: one huge tower, bright fun colors like the reference. The map comes first.
- Map, second look (after the first draft): "it needs to be like this map": spawn in the middle (the lobby is the
  bottom of the tower), the route goes up the inside, pastel colors, white stairs that vanish after you step on
  them so you fall through. Build it step by step, one prompt each (docs/ROADMAP.md).
- Main troll move: grab and throw (grab a player, carry them, throw them off).
- A grab lasts 1 minute max.
- Throws: the ragdoll has to be super funny and interesting.
- The ragdoll system gets reused in Brice's other games.
- Checkpoints: none inside the tower, green pads on the outside lava obby, like the reference; our floor counter
  + side bar stay (Brice said "begin" to these recommended picks, 2026-10-12).
- Falling: you ragdoll down and land on whatever lower floor you hit; you lose only the floors you fell (no reset to
  the start).
- Map, third look (11 top-down reference screenshots): "obby should look similar to this. things are spaced out a
  bit more to make it more challenging. look at the color ways, base yours off theirs, these pastel colors look
  nicer than yours. [the tower] is smaller than yours." Done: the reference's pastel palette, a tower ~80 studs
  across (84), small pieces with real gaps that grow with the floor (4 studs at floor 1, 6.2 at the top: about the
  longest jump a player makes reliably).
- Store: passes like the reference's, plus repeatable products like "kill the whole server" for 99 R$.
- Devices: all (phone, PC, console).
- Art: Roblox parts + Creator Store items; no Blender for now.

## In the reference (Brice's in-game screenshots, 2026-10-12): we want all of it
- Map: a giant hollow square tower standing in a lava sea, studs on everything, bright sky with clouds, open top.
  The lobby is the tower's bottom floor with the spawn (a dark star emblem) in the middle. The route climbs the
  inside walls in sections around an open middle, each section its own pastel color (mint, salmon, lavender, butter
  yellow, baby blue...), walls colored to match. Section pieces: blocks and pegs (cylinders) sticking out of the
  walls, balls, white stairs (vanish after you step on them), truss climbs, hanging platforms on ropes, lava strips,
  shiny slippery ice/water-look parts, chevron floor arrows. No checkpoint pads seen inside the tower.
- The top: floating platforms above the tower to a sky room with the Rainbow Carpet on a pedestal, confetti.
- Outside: obby paths over the lava (ramps, white stairs, balls, hanging platforms, truss, small rooms) with green
  checkpoint pads, to a side room with the Golden Carpet; a Jump Coil pedestal by the tower.
- The first screenshots showed the same spots in blue, green, purple, orange: the map's colors change over time.
- The sun stands straight overhead: the shaft is sunlit to the bottom (the sky room's square shadow sits around the
  spawn), the outside of the tower is banded in the section colors too.
- Lobby: items on glowing pedestals with name + price signs (Kill Everyone, Rainbow Carpet, Ban Hammer, Grapple Hook,
  Speed Coil): walk up, press E to buy. A reset button.
- Outfits room: mannequins wearing avatar outfits on brown bases with green BUY signs.
- Starter Pack popup: 3 escapes + an exclusive animation, 48 R$. Animations menu: carry poses, equipped / R$ / timer
  unlocks with SKIP buttons. Popups: pastel panels with a stud pattern, thick outlines, chunky font, red X / CLOSE.
- Playtime rewards room ("lost on leave"): a chain of items (slap, rainbow coil, fire slap, ban hammer) unlocking on
  a timer; skip for 16 R$ or by watching an ad. A "like the game & join group" reward.
- HUD: big THROW button ("Press Q") that changes color, Starter Pack ("x3 value"), Admin, Animations, music toggle;
  a Playtime column in the player list.
- A count above your head (now Trolls, Brice 2026-10-13: see below).

## Decided by the agent overnight (2026-10-12, Brice asleep: "assume what you think I'd decide"; Brice can change any)
- Grab (v2 controls above): carry poses: Classic (a hug, lifted off the ground, kicking and waving), Drag, Barrel,
  Overhead, Hoverboard (you ride them), Pizza (on one hand). A spawn bubble (now Brice's rule: safe
  while any bubble is on you).
- Throw: a high arc up to ~65 studs on flat ground (v2: hold the click and let go, toward where your character faces,
  above). Funny extras: tumble spin, flailing limbs, bouncy until you get up, BONK + circling stars on hard hits,
  flying bodies knock over players they hit (OOF), thrown bodies fly the held end first and stay floppy the whole time
  (Brice, 2026-10-19: Classic holds the shoulders, so head and shoulders first; every future carry animation names
  the part its hands hold and is thrown from there, e.g. held by the legs = legs first), 12% SUPER THROWs (1.65x), YEET / GOTCHA / ESCAPED pop-ups (no
  trail: Brice removed v1's rainbow trail, 2026-10-13). Above every head: Trolls (Brice, 2026-10-13: "1 Troll" for
  each player who dies because of you, thrown / slapped / yanked to their death or dying while you hold them; nothing
  at 0; back to 0 when you die), colored by tier (10 / 50 / 100 / 500). At 5 Trolls a red line around your body
  (Brice, same day) until you die; hidden behind walls (agent's pick: not through walls).
- Escape (v2: the R$ 8 ESCAPE button above, gamepad X; it shows ESCAPE (n) when you have n already): you land on
  your feet in front of the carrier, who stays on their feet so you can grab them back at once for payback (Brice,
  2026-10-15; it knocked them over before), then 10 s nobody can grab or knock you, little locks popping out around
  you (Brice, 2026-10-14). No free struggle: the
  2-minute cap is the free way out. (v1 also had escapes from a Starter Pack: not decided for v2.)
- Falls faster than ~23 studs ragdoll you mid-air; lava throws you up limp and on fire, then you die
  (v2: no checkpoints; back in the lobby).

## Open
- The prizes at the top and in the outside room (the reference's Rainbow / Golden Carpet for now).
- Prices (the reference's for now).
