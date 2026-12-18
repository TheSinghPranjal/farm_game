# Level Progression Specification

## 1. Principles

- 100 curated missions in 7 chapters. Each introduces **at most two new concepts**.
- Missions are linear for unlocking (mission N requires N−1), but **replayable** and the map stays free to explore. Free Farm covers everything unlocked.
- **Always playable:** each level declares `grantOnStart` items so required inputs exist even if the child sold or used them. `buildUpgrade` missions top up coins ("Grandpa helps!") if the child spent them on decorations.
- No timers, no fail state, no score. Completion always awards 1 star plus coins.
- Mission duration targets: chapters 1–3 about 1 minute, chapters 4–6 1–2 minutes, chapter 7 2–3 minutes.

## 2. Mission lifecycle

```mermaid
stateDiagram-v2
  [*] --> locked
  locked --> available: previous mission completed
  available --> active: child taps mission flag / location glow
  active --> active: events increment objective counters
  active --> completed: all objectives reach count
  completed --> [*]: RewardManager.grant('mission:<id>') once → unlocks → next available
```

Objective counting happens in `FarmProgressionManager.onEvent`. Each `ObjectiveType` maps to one `FarmEvent` type plus an optional `targetId` filter. Events count only while the mission is active, **except** `haveItems`, which checks inventory continuously, and `buildUpgrade`, which checks state.

## 3. Level data format (`assets/data/levels/levels_XXX_YYY.json`)

```json
{
  "levelId": 4,
  "title": "Tomato Time",
  "chapter": 1,
  "location": "vegetable_field",
  "objectives": [
    {"type": "plantCrop", "targetId": "tomato", "count": 1},
    {"type": "removeWeeds", "count": 1},
    {"type": "harvestCrop", "targetId": "tomato", "count": 3}
  ],
  "requiredCrops": ["tomato"], "requiredAnimals": [], "requiredProducts": [],
  "availableVehicles": [], "availableActivities": ["prepare", "plant", "water", "weed", "harvest"],
  "grantOnStart": {},
  "reward": {"coins": 15, "stars": 1, "stickerId": "first_tomato", "unlocks": []},
  "unlockConditions": {"afterLevel": 3},
  "unlocksOnStart": [{"kind": "crop", "id": "tomato"}],
  "tutorial": [
    {"voice": "vo_tomato_intro", "pointer": "seedPouch:tomato", "until": "plantCrop"},
    {"voice": "vo_weed_pull", "pointer": "weed:any", "until": "removeWeeds"}
  ]
}
```

`unlocksOnStart` makes the new crop, animal or recipe usable as soon as its introducing mission begins, so the mission is playable.

## 4. Mission table

Legend: VF vegetable field · OR orchard · FG flower garden · BA barn · PB pond & bees · WS workshop · TF tractor field · MK market · MAP farm map. **New** = concept or content unlocked on start.

### Chapter 1 — Little Gardener (1–10)

| # | Title | Loc | Objectives | New | Coins |
|---|---|---|---|---|---|
| 1 | Hello, Little Farmer! | VF | prepareSoil ×1 | vegetable field, hoe, carrot | 10 |
| 2 | A Carrot Seed | VF | plantCrop carrot ×1, waterPlot ×1 | seed pouch, watering can | 10 |
| 3 | Pop! Carrots | VF | harvestCrop carrot ×3 | basket, growth | 10 |
| 4 | Tomato Time | VF | plantCrop tomato ×1, removeWeeds ×1, harvestCrop tomato ×3 | tomato, weeds | 15 |
| 5 | Two Little Plots | VF | prepareSoil ×2, harvestCrop carrot ×6 | multi-plot sweep | 15 |
| 6 | Potato Dig | VF | harvestCrop potato ×4 | potato | 15 |
| 7 | Rosy Radishes | VF | harvestCrop radish ×3 | radish | 15 |
| 8 | Cabbage Patch | VF | harvestCrop cabbage ×2 | cabbage; U02 purchasable | 20 |
| 9 | Tall, Tall Corn | VF | harvestCrop corn ×3 | corn | 20 |
| 10 | Veggie Basket | VF | haveItems carrot 3, tomato 3, potato 2 | counting basket | 25 + orchard sign |

### Chapter 2 — Fruit Farm (11–20)

| # | Title | Loc | Objectives | New | Coins |
|---|---|---|---|---|---|
| 11 | The Orchard Opens | OR | waterTree apple ×1 | orchard, apple | 20 |
| 12 | Apple Picking | OR | removeDryLeaves ×2, pickFruit apple ×5 | dry leaves; onion | 20 |
| 13 | Orange Grove | OR | pickFruit orange ×5 | orange | 20 |
| 14 | Leafy Spinach | VF | harvestCrop spinach ×3, harvestCrop onion ×3 | spinach | 20 |
| 15 | Strawberry Bed | OR | pickFruit strawberry ×6 | strawberry | 20 |
| 16 | Flower Garden | FG | plantFlower tulip ×1, collectBouquet ×1 | flower garden, tulip, daisy | 25 |
| 17 | Climbing Cucumbers | VF | harvestCrop cucumber ×3 | cucumber, rose | 20 |
| 18 | Sunny Lemons | OR | pickFruit lemon ×4 | lemon; U07 purchasable | 20 |
| 19 | The Big Pumpkin | VF | harvestCrop pumpkin ×1 | pumpkin | 25 |
| 20 | Fruit Basket Party | OR | pickFruit banana ×4, haveItems apple 2, orange 2, banana 2 | banana; U05 purchasable | 30 + barn sign |

### Chapter 3 — Animal Farm (21–35)

| # | Title | Loc | Objectives | New | Coins |
|---|---|---|---|---|---|
| 21 | Meet Chiku | BA | feedAnimal chicken ×1 | barn, chicken | 25 |
| 22 | Egg Hunt | BA | collectProduct egg ×3 | eggs; grapes | 25 |
| 23 | Hello, Bobo | BA | feedAnimal cow ×1 | cow | 25 |
| 24 | Fresh Milk | BA | collectProduct milk ×2 | milking; mango | 25 |
| 25 | Grapes on the Vine | OR | pickFruit grapes ×4 | – | 25 |
| 26 | Tidy Coop | BA | careAction cleanHome(coop) ×1 | shelter cleaning; watermelon; U06, U08 purchasable | 25 |
| 27 | Wooly's Bath | BA | careAction brush(sheep) ×1 | sheep | 25 |
| 28 | Fluffy Haircut | BA | collectProduct wool ×2 | shearing; U14 purchasable | 30 |
| 29 | Gigi the Goat | BA | feedAnimal goat ×1, careAction brush(goat) ×1 | goat | 25 |
| 30 | Coco's Carrots | BA | feedAnimal rabbit ×1, careAction cleanHome(rabbit) ×1 | rabbit | 25 |
| 31 | Bubble Bath | BA | careAction wash(pig) ×1 | pig | 25 |
| 32 | Daisy's Pond | BA | feedAnimal duck ×1, careAction fillPond ×1 | duck | 25 |
| 33 | Fishy Friends | PB | feedFish ×3 | pond, lavender | 30 |
| 34 | Ruby the Horse | BA | careAction brush(horse) ×1, careAction decorate(horse) ×1 | horse | 30 |
| 35 | Happy Barn Day | BA | feedAnimal any ×3 (distinct), haveItems egg 3, milk 2 | – ; U09 purchasable | 40 + workshop sign |

### Chapter 4 — Farm Workshop (36–50)

| # | Title | Loc | Objectives | New | Coins |
|---|---|---|---|---|---|
| 36 | Workshop Opens | WS | makeProduct milk_bottle ×1 | workshop, milk_bottle | 30 |
| 37 | Squeeze! Apple Juice | WS | makeProduct apple_juice ×1 | apple_juice | 30 |
| 38 | Strawberry Jam | WS | makeProduct strawberry_jam ×1 | jam, poppy | 30 |
| 39 | Orange Juice | WS | makeProduct orange_juice ×1 | orange_juice | 30 |
| 40 | Busy Bees | PB | plantFlower any ×2, collectHoney ×1 | bees (U10 granted); U15 purchasable | 35 |
| 41 | The Windmill Wakes | WS | harvestCrop wheat ×4, makeProduct flour ×1 | wheat, flour (U11 granted) | 35 |
| 42 | Fresh Bread | WS | makeProduct bread ×1 | bread | 35 |
| 43 | Butter Churn | WS | makeProduct butter ×1 | butter | 35 |
| 44 | Say Cheese! | WS | makeProduct cheese ×1 | cheese | 35 |
| 45 | Honey Jars | WS | collectHoney ×1, makeProduct honey_jar ×1 | honey_jar | 35 |
| 46 | First Customer | MK | completeOrder ×1 (Little Panda: carrot 2, milk_bottle 1) | market preview stall | (order) 40 |
| 47 | Breakfast Order | MK | completeOrder ×1 (bread 1, butter 1, egg 2) | – | 40 |
| 48 | Spin the Wool | WS | makeProduct yarn ×1 | yarn | 35 |
| 49 | Juice Stand | MK | completeOrder ×1 (apple_juice 1, orange_juice 1) | – | 40 |
| 50 | Workshop Star | WS | makeProduct any ×3 (distinct), buildUpgrade U12 | workshop renovation | 50 + tractor sign |

### Chapter 5 — Tractor Adventures (51–65)

| # | Title | Loc | Objectives | New | Coins |
|---|---|---|---|---|---|
| 51 | Little Red Tractor | TF | ploughRows ×1 | tractor field, small_tractor, plough | 35 |
| 52 | Seed Rows | TF | seedRows ×2 | seeder, sunflower | 35 |
| 53 | Water Tanker | TF | waterRows ×2 | water_tanker | 35 |
| 54 | Row After Row | TF | ploughRows ×2, seedRows ×2 | – | 35 |
| 55 | Big Harvester | TF | harvestRows ×2 | harvester, trailer | 40 |
| 56 | Trailer Ride | TF | loadCargo (unload trailer at barn) ×1 | transport | 35 |
| 57 | Golden Wheat | TF | seedRows wheat ×2, harvestRows wheat ×2 | – | 40 |
| 58 | Corn Rows | TF | harvestRows corn ×2 | – | 40 |
| 59 | Farm Truck | TF | loadCargo ×3, deliver ×1 (Mr. Fox) | farm_truck, roads | 45 |
| 60 | Bigger Field | MAP | buildUpgrade U13 | field expansion (4 rows) | 40 |
| 61 | Four Rows | TF | ploughRows ×4 | – | 40 |
| 62 | Sunflower Seeds | TF | harvestRows sunflower ×4 | sunflower_seeds | 45 |
| 63 | Flour Run | TF | harvestRows wheat ×2, makeProduct flour ×2 | – | 45 |
| 64 | Veggie Delivery | TF | deliver ×1 (potato 4, corn 3) | – | 50 |
| 65 | Tractor Champion | TF | ploughRows ×4, seedRows ×4, waterRows ×4, harvestRows ×4 | – | 60 |

### Chapter 6 — Market Farmer (66–80)

| # | Title | Loc | Objectives | New | Coins |
|---|---|---|---|---|---|
| 66 | Market Square | MK | completeOrder ×2 | full market, Market Day mode | 45 |
| 67 | Counting Carrots | MK | completeOrder (carrot 5) | quantity 5 | 40 |
| 68 | Red Basket | MK | completeOrder colour:red ×3 | colour orders | 40 |
| 69 | Sort the Crates | MK | sortCrates fruit/veg ×6 | sorting | 40 |
| 70 | Two Customers | MK | completeOrder ×2 (simultaneous) | 2 customers | 45 |
| 71 | Flower Stall | MK | completeOrder (bouquet 2) | – | 45 |
| 72 | Dairy Day | MK | completeOrder (milk_bottle 2, cheese 1, butter 1) | – | 50 |
| 73 | Grow the Market | MAP | buildUpgrade U16 | 3 customer spots | 50 |
| 74 | Busy Market | MK | completeOrder ×3 | – | 50 |
| 75 | Big Delivery | MK | deliver ×1 (3-line order) | – | 55 |
| 76 | Honey & Bread | MK | completeOrder (honey_jar 1, bread 2) | – | 50 |
| 77 | Green Basket | MK | completeOrder colour:green ×4 | – | 50 |
| 78 | Big & Small | MK | sortCrates size ×6 | size sorting | 50 |
| 79 | Market Festival | MK | buildUpgrade U17, placeDecoration ×2 | decorations at market | 55 |
| 80 | Market Star | MK | completeOrder ×5 | – | 70 |

### Chapter 7 — Happy Farm Master (81–100)

| # | Title | Loc | Objectives | Coins |
|---|---|---|---|---|
| 81 | Morning Chores | BA | feedAnimal chicken ×1, collectProduct egg ×3, harvestCrop carrot ×3 | 50 |
| 82 | Garden to Glass | OR | pickFruit orange ×6, makeProduct orange_juice ×2 | 55 |
| 83 | Farm Breakfast | WS | collectProduct milk ×2, collectProduct egg ×3, makeProduct bread ×1, completeOrder (bread 1, egg 3, milk_bottle 1) | 60 |
| 84 | Pumpkin Party | VF | harvestCrop pumpkin ×2, deliver ×1 (pumpkin 2) | 60 |
| 85 | Woolly Gift | BA | collectProduct wool ×2, makeProduct yarn ×2 | 55 |
| 86 | Berry Busy | OR | pickFruit strawberry ×6, makeProduct strawberry_jam ×2, completeOrder (jam 2) | 60 |
| 87 | Rainbow Harvest | MAP | haveItems tomato 1, carrot 1, corn 1, cabbage 1, grapes 1 | 60 |
| 88 | Animal Spa Day | BA | careAction full cycle ×4 (distinct animals) | 60 |
| 89 | Bee Happy | PB | plantFlower ×3, collectHoney ×2, makeProduct honey_jar ×1 | 60 |
| 90 | Farmhouse Makeover | MAP | buildUpgrade U18 | 70 |
| 91 | Field to Bakery | TF | harvestRows wheat ×2, makeProduct flour ×1, makeProduct bread ×2, deliver (bread 2) | 70 |
| 92 | Fruit Salad Order | MK | completeOrder (apple 2, banana 2, mango 2, grapes 1) | 60 |
| 93 | Cheese Please | BA | collectProduct milk ×4 (cow + goat), makeProduct cheese ×2 | 65 |
| 94 | Flower Market | FG | collectBouquet ×3, completeOrder (bouquet 3), placeDecoration ×1 | 65 |
| 95 | Big Field Day | TF | harvestRows corn ×4, harvestCrop any ×6 (VF) | 70 |
| 96 | Pond Party | PB | feedFish ×3, placeDecoration pond ×2 | 60 |
| 97 | Market Rush (relaxed) | MK | completeOrder ×3, deliver ×1 | 75 |
| 98 | Everything Farm | MAP | harvestCrop ×3, pickFruit ×3, collectProduct ×2, makeProduct ×1, completeOrder ×1 | 80 |
| 99 | Grand Harvest | VF | harvestCrop distinct ×5 | 80 |
| 100 | Happy Farm Festival | MK | completeOrder festival (5 lines), placeDecoration golden_tractor ×1 | 150 + "Farm Master" sticker |

Every chapter 7 mission introduces no new content. Combined objectives can be done in any order, with the mission banner showing all objective icons.

## 5. Farm upgrades

| id | Upgrade | Location | Coins | Stars | Available from | Visible result / grant |
|---|---|---|---|---|---|---|
| U01 | Fresh Paint | farmhouse | 30 | 4 | 5 | peeling farmhouse → painted, flower boxes |
| U02 | More Plots | vegetable_field | 40 | 7 | 8 | 4 → 6 plots, new fence |
| U03 | Big Garden | vegetable_field | 80 | 20 | 25 | 6 → 9 plots, scarecrow |
| U04 | Rich Soil | vegetable_field | 100 | 35 | 40 | darker soil; +1 harvest per plot |
| U05 | Orchard Expansion | orchard | 60 | 18 | 20 | second apple and orange tree, stone wall |
| U06 | Big Baskets | orchard | 80 | 25 | 26 | +1 fruit per cycle, woven basket art |
| U07 | Flower Beds | flower_garden | 40 | 17 | 18 | 3 → 6 beds, arch trellis |
| U08 | Chicken Coop | barn | 50 | 25 | 26 | shed → cute red coop with ramp |
| U09 | Cow Barn | barn | 120 | 34 | 35 | patched barn → renovated red barn, weathervane |
| U10 | Beehives | pond_bees | free | – | mission 40 | 2 beehives, bee garden |
| U11 | Windmill | workshop | free | – | mission 41 | broken windmill → turning windmill (map + workshop) |
| U12 | Workshop Renovation | workshop | 100 | 49 | 50 | shed → timber workshop, chimney smoke |
| U13 | Bigger Field | tractor_field | 120 | 59 | 60 | 2 → 4 rows |
| U14 | Sheep Shelter | barn | 60 | 27 | 28 | lean-to → cozy shelter |
| U15 | Water Garden | pond_bees | 70 | 39 | 40 | lily pads, bridge, reeds |
| U16 | Market Square | market | 150 | 72 | 73 | 1 stall → 3 stalls, awning |
| U17 | Festival Bunting | market | 80 | 78 | 79 | bunting, lanterns, music box |
| U18 | Cozy Farmhouse | farmhouse | 200 | 89 | 90 | porch, swing, smoking chimney, garden path |

Construction animation: dust puff → scaffold sketch outline (pencil line draws on) → watercolor fill washes in → sparkles. About 2.5 s and skippable by tap.

## 6. Decorations (24)

wooden_fence, white_picket_fence, stone_path, flower_path, apple_sapling, pine_tree, cherry_tree, tulip_pot, sunflower_patch, bench, swing, scarecrow, birdhouse, wishing_well, haystack_pile, wheelbarrow, mailbox, lantern_post, bunny_statue (original bunny statue), duck_statue, lily_pad_set, stepping_stones, little_bridge, golden_tractor (mission 100 reward). Costs 10–60 coins. Unlock levels are spread from 10 to 100.

## 7. Economy check (enforced by test)

The simulator (TESTING_STRATEGY.md §4) plays missions 1→100 greedily, completing objectives with minimal actions and **buying no optional items**. It asserts:
1. Every mission's objectives are achievable with content unlocked at that point (or `grantOnStart`).
2. Coins before each `buildUpgrade` mission are ≥ cost. Top-up exists as a safety net, but the curve should not need it.
3. Stars before each upgrade's availability are ≥ `starsRequired`.

Mission coins per chapter (cumulative): ch1 155 (155), ch2 220 (375), ch3 405 (780), ch4 535 (1315), ch5 620 (1935), ch6 735 (2670), ch7 1365 (4035). Market Day and care-cycle coins come on top. Total optional + required upgrade spend ≈ 1,380 coins. Decorations ≈ 700 coins.
