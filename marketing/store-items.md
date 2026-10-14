# Store items: Creator Hub setup + icon prompts (2026-10-14)

## Ids and prices
Every item below works as soon as its id goes in `src/ReplicatedStorage/Shared/ShopItems.luau` (the `Id = 0` on its
line). Until then: free in Studio, "coming soon" in the live game. Passes are checked with Roblox on join and after a
purchase; products are granted through ProcessReceipt.

| Item (ShopItems key) | Type | Id | Price (players pay = game) | Where it's sold |
|---|---|---|---|---|
| Starter Pack (StarterPack) | Game pass | 2037188308 | R$ 29 | HUD Starter Pack button |
| Magic Carpet (MagicCarpet) | Game pass | 2037614312 | R$ 399 | lobby pedestal, Shop |
| Grapple Hook (GrappleHook) | Game pass | 2038094297 | R$ 399 | lobby pedestal 4, Shop |
| Fly Swatter (FlySwatter) | Game pass | 2036072321 | R$ 89 | lobby pedestal 3, Shop |
| Speed Coil (SpeedCoil) | Game pass | 2036498332 | R$ 8 | pedestal by the group room, Shop |
| Jump Coil (JumpCoil) | Game pass | 2038076312 | R$ 8 | pedestal by the group room, Shop |
| KILL EVERYONE (Nuke) | Developer product | 3718508624 | R$ 89 | lobby pedestal, Shop |
| Escape (Escape) | Developer product | 3718508664 | R$ 8 | ESCAPE button while held, Shop |
| Unlock Now (PlaytimeSkip) | Developer product | 3718508721 | R$ 16 | playtime wall's R$ button + WATCH AD reward |
| Admin (Admin) | Game pass | 2037182315 | R$ 799 | HUD ADMIN button |
| x2 Throw (StrongThrow) | Game pass | 2037842320 | R$ 49 | HUD Shop window |
| 1 Spin (Spins1) | Developer product | 3718533179 | R$ 25 | Daily wheel window |
| 5 Spins (Spins5) | Developer product | 3718533265 | R$ 99 | Daily wheel window |

All ids in since 2026-10-14 (checked with Roblox: names and prices match), x2 Throw added the same day ("x2 Throw Strength" on Roblox,
R$ 49, for sale: checked).

- The price shown in the game comes from `Price` in ShopItems: keep it the same as the Creator Hub price. Check prices
  logged out (passes: apis.roblox.com/game-passes/v1/universes/10770502464/game-passes?passView=Full; products:
  apis.roblox.com/developer-products/v1/developer-products/<id>/details): Brice's own account (Creator Hub, Studio's
  GetProductInfo) shows his Premium discount, ~20% less.
- Creator Hub: Creations > Ragdoll Troll Tower > Monetization > Passes (passes) / Developer Products (products).
  Copy each new id into ShopItems (send it to a chat and it gets done).
- Unlock Now is also the rewarded-ad reward: Monetization > Ads > Settings > Rewarded Video, pick this product.

## Names and descriptions to paste
- **Magic Carpet**: "Fly anywhere on your own magic carpet! Soar over the tower, skip the obby and troll from above.
  Yours forever."
- **Speed Coil**: "Wear the Speed Coil and run twice as fast. Outrun anyone trying to grab you! Yours forever."
- **Jump Coil**: "Wear the Jump Coil and jump way higher. Skip gaps and reach floors others can't! Yours forever."
- **Fly Swatter**: "SWAT! Slap other players right off the tower with a giant fly swatter. Yours forever."
- **Grapple Hook**: "Hook a wall to zip up to it, or hook a player and yank them to you. Yours forever."
- **KILL EVERYONE**: "Drop a giant nuke on the tower and blast every other player off it!"
- **Escape**: "Someone's got you? Break free instantly!"
- **Unlock Now**: "Open the next playtime reward room right now, no waiting."
- **Admin**: "Rocket, jail, spin, blow up, shrink or grow anyone in the server, change day and night, and get a rainbow
  ADMIN tag. Yours forever."
- **x2 Throw**: "Throw players TWICE as far! Launch them off the tower with every throw. Yours forever."
- **Starter Pack**: "Start strong! The Speed Coil, the Jump Coil and 3 Escapes in one cheap pack. The coils are yours
  forever."

## Icon prompts (ChatGPT)
Make each at 1024 x 1024, then shrink to 512 x 512 for upload. Roblox shows pass icons as a circle (products: a
circle in lists, a rounded square in the buy pop-up), so everything important stays inside the middle circle.
Attaching a Studio screenshot of the item (its pedestal) helps ChatGPT match its shape.

Paste the shared style block first, then the item's block.

### Shared style block (paste before every item)
```
Create a square 1024x1024 game store icon for a Roblox game called "Ragdoll Troll Tower".
STYLE: glossy, bright, cartoon 3D render like popular Roblox game pass icons. Thick clean shapes, soft studio lighting,
strong contrast, saturated colors. The icon is a CIRCLE badge: a solid circular background filling the square edge to
edge, with a thick darker ring around its edge. Everything important sits inside the circle, centered, with a small
margin; nothing touches the ring. The object is big: it fills about 70% of the circle.
BACKGROUND inside the circle: a smooth radial gradient (named below) with soft light rays from the center, nothing else.
MAKE IT MAKE SENSE: Roblox proportions (blocky, simple shapes); real, readable object shapes; one object, one idea,
readable when shown tiny (64 px).
DO NOT DRAW: any text, letters, numbers, prices, logos, watermarks, borders outside the circle, extra objects, hands
or characters (unless named below), sparkles covering the object, blur, dark gloomy colors.
```

### Magic Carpet
```
OBJECT: a flying magic carpet seen from the front-left, tilted up slightly as if gliding toward the viewer. Deep
purple fabric with a gold border line around the edge, gold swirl patterns, small blue gems and red and teal diamond
shapes on top. The front edge curls up in a roll. Gold tassels hang from the corners, streaming back as if in wind.
Floating, no character on it.
BACKGROUND: sky blue center to deep blue edge, two small soft white clouds behind the carpet.
RING: gold.
```

### Speed Coil
```
OBJECT: a classic Roblox speed coil: a long red metal spring (a tight helix, about 9 coils) standing upright, slightly
tilted, with small white motion streaks behind it to show speed (streaks behind only, never covering it).
BACKGROUND: bright red-orange center to dark red edge.
RING: dark red.
```

### Jump Coil
```
OBJECT: a classic Roblox jump coil: a long bright blue metal spring (a tight helix, about 9 coils) standing upright,
stretched tall as if bouncing up, with two small white upward arrows beside it (simple shapes, not text).
BACKGROUND: light cyan center to deep blue edge.
RING: dark blue.
```

### Fly Swatter
```
OBJECT: a big black plastic fly swatter, diagonal from bottom-left to top-right: a long flat handle, a short neck, and
a wide paddle with rounded top corners, a raised rim and rows of narrow slots. Mid-swing, with three short white
swoosh lines behind the paddle (behind it only). A small cartoon "impact" star burst at the paddle's top edge.
BACKGROUND: bright green center to dark green edge.
RING: dark green.
```

### Grapple Hook
```
OBJECT: a black cartoon grappling-hook gun pointing up-right: thick rear body, long barrel, a pistol grip with a
trigger and trigger guard, two thin red rings around the muzzle. Out of the muzzle a three-prong metal hook with
arrow-tipped prongs is flying away, attached by a short thin rope.
BACKGROUND: bright orange center to deep orange edge.
RING: dark orange.
```

### KILL EVERYONE (nuke)
```
OBJECT: a round-bellied cartoon nuke bomb falling nose-down at a slight angle: yellow body, black stripes and tail
fins, silver metal nose cap, small glowing red lights on its side. Below it, a small mushroom-shaped orange explosion
cloud (small, at the bottom, not covering the bomb).
BACKGROUND: hot red-orange center to dark red edge.
RING: black with yellow and black hazard stripes.
```

### Escape
```
OBJECT: a cartoon Roblox character (blocky, yellow skin, blue shirt, green pants, classic smile face) breaking free:
both arms thrown up, a broken grey chain snapping apart around the middle, chain links flying outward. Happy, relieved
face.
BACKGROUND: bright cyan center to teal edge.
RING: white.
DO ALSO NOT DRAW: any other character, blood, weapons.
```

### Unlock Now (playtime skip)
```
OBJECT: a big golden padlock popping open (shackle up and open), with a small white stopwatch tilted behind it on the
right, its hand at the top.
BACKGROUND: bright purple center to deep purple edge.
RING: gold.
```

### x2 Throw
```
OBJECT: a big cartoon flexing Roblox arm (blocky, yellow skin, a blue rolled-up sleeve) bent at the elbow with a huge
bulging bicep, and a small blocky Roblox character (yellow skin, blue shirt, green pants) flying away up-right from
the fist, tumbling, with three short white swoosh lines behind it (behind it only).
BACKGROUND: bright orange-yellow center to deep orange edge, soft light rays.
RING: red.
DO ALSO NOT DRAW: the text "x2" or any number (the name says it), blood, weapons.
```

### Starter Pack
```
OBJECT: an open cartoon gift box (bright gold box, red ribbon, lid tilted open on top) with a red metal coil spring
and a blue metal coil spring springing up out of it side by side, and three small silver chain links breaking apart
in the air above them (simple shapes, no text).
BACKGROUND: bright yellow center to orange edge, soft light rays.
RING: gold.
```
