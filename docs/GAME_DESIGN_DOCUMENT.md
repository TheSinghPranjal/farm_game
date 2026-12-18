# Little Farm – Happy Harvest Adventure: Game Design Document

## 1. Pitch

A cozy, hand-painted farm for 2–6-year-olds. Plant a seed, water it, and watch a carrot pop up. Feed Bobo the Cow, bottle the milk, make cheese, and hand it to Little Panda at the market. Every activity feeds the next, and the farm visibly grows from a scruffy plot into a blooming homestead.

## 2. Pillars

1. **Living storybook.** Every screen is an illustrated scene, not a menu.
2. **One connected farm.** Harvests go to inventory, then the workshop, then the market, which pays for farm upgrades that unlock new activities.
3. **Tiny hands, big targets.** Two to four actions per task, a hand-pointer on what's next, no reading required.
4. **Never wrong, never late.** No timers, no losing, no punishment. Mistakes bounce back with a smile.
5. **Learn by doing.** Growth cycles, food origins, animal sounds, counting, colors and sorting, all through play.

## 3. Audience and UX constraints

- Ages 2–6. Assume pre-readers. Text is decorative or for parents.
- Touch targets ≥ 96 logical px (design space 1920×1080, scaled), with ≥ 24 px spacing.
- Gestures: tap, drag-and-drop, short drag-along-path, circular stir, hold. No pinch, no multi-touch requirements, no fast swipes.
- Feedback within 100 ms for every touch (squash, sound, sparkle).
- The idle hint escalates: after 5 s a soft glow on the next target, after 10 s an animated hand-pointer, after 20 s a voice line.
- Relaxed mode is the default and the only mode. No timers anywhere.

## 4. Core loop

```mermaid
flowchart LR
  Grow[Grow & Care<br/>field · orchard · barn · garden] --> Collect[Collect<br/>basket → inventory]
  Collect --> Make[Make<br/>workshop recipes]
  Collect --> Sell
  Make --> Sell[Sell & Deliver<br/>market orders · truck]
  Sell --> Earn[Earn<br/>coins · stars · stickers]
  Earn --> Build[Build & Decorate<br/>renovate · expand · decorate]
  Build --> Grow
```

**Session shape (≈5–10 min):** open the map, where a glowing location shows the next mission. Play 1–3 missions of 1–3 minutes each, get a reward celebration, see the farm upgrade animation, return to the map.

## 5. Game modes

| Mode | Entry | Rules |
|---|---|---|
| **Story Farm** | Home → Play/Continue | Guided mission path (100 missions). Map highlights the mission location. |
| **Free Farm** | Home → Free Farm | All unlocked content, no objectives. Seeds, feed and fuel are unlimited. Harvests still go to inventory. |
| **Market Day** | Map → Market (after unlock) | Endless generated picture orders from items currently in stock. If stock is low, Farmer Grandpa brings a "gift crate" so the child is never stuck. |
| **Farm Animals** | Home mode chooser | Opens the barn with all unlocked animals, free care loops. |
| **Tractor Adventures** | Home mode chooser | Free driving tasks on the tractor field plus delivery routes. |

All modes share one `FarmState`, so inventory, coins and decorations carry across.

## 6. Economy (deliberately simple)

- **Coins**: earned from missions, market orders and animal-care cycles (small). Spent only on farm upgrades and decorations. There is no real-money currency.
- **Stars**: one per completed mission, shown on the map path. Some upgrades require a star count, which guarantees story-paced unlocks.
- **Stickers**: collectibles for firsts (first carrot, first milk, each animal befriended). They live in the Collection Book.
- **Inventory**: items are never lost. Wrong basket placements return items. Cancelled recipes refund ingredients.
- **Free inputs**: seeds, water, animal feed, tractor fuel and packaging are unlimited. Children never need to "buy seeds".
- The progression spec defines the income/cost curve, and a simulation test enforces that every mission's coin requirement is reachable.

## 7. Content summary

| Category | Count | Items |
|---|---|---|
| Field crops | 12 | carrot, tomato, potato, corn, cabbage, onion, pumpkin, radish, spinach, cucumber, wheat, sunflower |
| Orchard fruits | 8 | apple, orange, banana, mango, strawberry, grapes, watermelon, lemon |
| Flowers | 5 | tulip, rose, daisy, lavender, poppy |
| Animals | 8 | Bobo the Cow, Chiku the Chicken, Wooly the Sheep, Gigi the Goat, Coco the Rabbit, Pinky the Pig, Daisy the Duck, Ruby the Horse |
| Garden creatures | 2 | pond fish (koi trio), honeybees |
| Vehicles | 4 | small tractor (plough / seeder attachments), harvester, water tanker, farm truck |
| Recipes | 10 | flour, bread, cheese, butter, strawberry jam, apple juice, orange juice, milk bottle, honey jar, yarn |
| Locations | 8 + hub | vegetable field, orchard, animal barn, tractor field, workshop, market, flower garden, pond & bee garden; farmhouse hub on map |
| Missions | 100 | 7 chapters (LEVEL_PROGRESSION_SPECIFICATION.md) |
| Upgrades | 18 | see LEVEL_PROGRESSION_SPECIFICATION.md §5 |
| Decorations | 24 | fences, paths, trees, flowers, benches, scarecrow, birdhouse, etc. |

## 8. Characters

**Player:** "Little Farmer", a customizable child avatar (hat, hair, skin tone, shirt, overalls, boots, accessory). Gender-neutral default.

**Animals:** each has a name, a personality idle animation, and a signature sound.
- Bobo the Cow: sleepy, slow blinks, tail swish.
- Chiku the Chicken: busy, head bobs, pecks.
- Wooly the Sheep: fluffy, bounces when happy.
- Gigi the Goat: curious, head tilts.
- Coco the Rabbit: shy, nose twitch, ear flops.
- Pinky the Pig: giggly, rolls in mud and loves bubbles.
- Daisy the Duck: waddles and splashes.
- Ruby the Horse: proud, mane toss, gentle neigh.

**NPCs:**
- Farmer Grandpa: the guide and tutorial voice; brings gift crates.
- Little Panda: favourite market customer, loves bamboo-green veg and juice.
- Market Seller (Mrs. Hedgehog): runs the stall and rings the bell for new orders.
- Friendly Neighbour (Mr. Fox in a sun hat): delivery-order customer at the end of the truck road.
- Farm Helper (Pip the Mole): pops up from the soil to show tools; the tutorial hand-pointer's friend.

All characters are original designs (ASSET_BIBLE.md §6).

## 9. Educational goals and where they live

| Concept | Mechanic |
|---|---|
| Seed → plant lifecycle | Visible stage-by-stage growth with narration ("Look, a sprout!") |
| Food origins | Collection Book shows source → item → product chains; workshop shows the transformation |
| Fruit/vegetable recognition | Picture orders, named by voice when tapped |
| Animal sounds and products | Tap animal → sound plus name; care cycle ends with product |
| Counting | Orders ask for 1–5 items; basket shows dots filling; voice counts aloud |
| Colors | "Find the red tomatoes" order variants; color sorting crates (Chapter 6) |
| Sorting | Crate sorting by type (fruit vs vegetable) missions |
| Shapes | Decoration slots and cheese/bread shaping steps (round, square, triangle) |
| Quantities | "More / fewer" basket comparisons in late missions |
| Vehicles | Each vehicle introduced by name, sound and job |
| Nature and seasons | The map's season cycles every 10 missions (visual only: spring blossoms, summer sun, autumn leaves, winter snow dusting), with narration |

No quizzes, scores or tests.

## 10. Feedback language

Voice lines are short, warm, present tense, and use the child's activity as the subject:
- "Let's plant a carrot seed!" / "Give the little plant some water." / "Look! The carrot is ready!" / "Let's pick it!"
- Rejections: "Hmm, not yet. It's still growing!" / "Little Panda wants apples. Can you find the apples?"
- Celebrations: "Hooray! You did it!" / "Bobo is so happy!"

## 11. Child safety

- No ads, IAP, external links, accounts, chat, social features, location or personal data.
- The player's name is optional and stored only locally, never transmitted.
- Parental gate (hold-to-open plus an arithmetic question) guards Settings, Privacy and save reset.
- Volumes are capped, no sudden loud sounds, and SFX are normalised to -16 LUFS or quieter.
- Target Google Play Families policy compliance and the Apple Kids category (ages 5 & under).
