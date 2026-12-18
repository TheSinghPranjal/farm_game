# Crop Growth Specification

The crop system is the primary gameplay system. `CropGrowthService` owns vegetable field plots and tractor field rows. Orchard and flower garden follow the same pattern with their own services (§7, §8).

## 1. Plot state machine

```mermaid
stateDiagram-v2
  [*] --> empty
  empty --> prepared: prepare (hoe, 3 rubs)
  prepared --> seeded: plant (drag seed → plot)
  seeded --> watered: water (drag can over plot, 1.2 s pour)
  watered --> sprout: grow step (auto, animation)
  sprout --> growing: grow step (auto)
  growing --> mature: grow step (auto)
  mature --> ready: ready flourish (auto, sparkle + bounce)
  growing --> growing: weed appears / weed removed
  ready --> harvested: harvest (tap or drag to basket)
  harvested --> empty: clear (auto after 1 s)
```

Mapping to the spec's 9 states: Empty soil = `empty`, Soil prepared = `prepared`, Seed planted = `seeded`, Watered = `watered`, Sprout = `sprout`, Growing plant = `growing`, Mature crop = `mature`, Ready to harvest = `ready`, Harvested plot = `harvested`.

## 2. Service API

```dart
class CropGrowthService {
  ActionResult prepareSoil(FarmState s, String plotId, {int rubs = 1}); // counts rubs; transitions at catalog threshold
  ActionResult plantSeed(FarmState s, String plotId, String cropId);
  ActionResult water(FarmState s, String plotId);
  ActionResult advanceGrowth(FarmState s, String plotId);   // called by the scene after each growth animation
  ActionResult removeWeed(FarmState s, String plotId);
  ActionResult harvest(FarmState s, String plotId);         // → HarvestManager.collectFromPlot
  FarmState resolveInterrupted(FarmState s);                // boot/resume: watered|sprout|growing → ready
  Set<CropAction> availableActions(CropPlot p);
}
```

Rejections:
| Situation | Rejection | UI response |
|---|---|---|
| Plant on unprepared soil | `notReady` | Pip points to the hoe; "Let's dig first!" |
| Water before planting | `notReady` | Water splashes, soil darkens briefly, then "Let's plant a seed first!" |
| Harvest before ready | `notReady` | Plant wiggles; "Still growing!" |
| Plant a locked crop | `locked` | Seed packet is not shown in the tray at all |
| Water an already watered plot | `alreadyDone` | Happy plant bounce, no change |

## 3. Growth without real time

- Watering triggers growth. The scene plays `growthSteps` animations (each `growthAnimation` long, 1.2–2.0 s) and calls `advanceGrowth` after each. The whole seed-to-ready sequence is 4–6 s.
- Multiple plots grow concurrently and independently.
- **Interruption rule:** if the app is backgrounded or killed mid-growth, `resolveInterrupted` moves any `watered/sprout/growing/mature` plot straight to `ready` on next launch or resume. The child returns to a ready harvest, never a dead plant.
- **Weeds** (crops with `weedsAppear`): during `growing`, 1–2 weeds pop up (deterministic: seeded by plotId + action counter). Growth pauses on `growing` until weeds are pulled (drag weed up, out of the soil). This is a gentle extra action, not a punishment, and weeds never kill plants. Free Farm mode allows a "weeds off" option.
- No wilting, pests, death or decay.

## 4. Crop catalog

| cropId | Name | Unlock lvl | Steps after water | Harvest qty | Weeds | Grows in | Visual stage notes (seed → sprout → growing → mature → harvested) |
|---|---|---|---|---|---|---|---|
| carrot | Carrot | 1 | 3 | 3 | no | VF | round seed → two-leaf sprout → feathery fronds → tall fronds with orange shoulders peeking → carrot with fronds |
| tomato | Tomato | 4 | 3 | 3 | yes | VF | flat seed → sprout → staked plant with yellow flowers → red tomato clusters → tomatoes in hand-basket |
| potato | Potato | 6 | 3 | 4 | no | VF | seed potato → leafy mound → bushy plant with white flowers → yellowing plant → potatoes in soil clump |
| radish | Radish | 7 | 2 | 3 | no | VF | tiny seed → sprout → rosette with pink tops → radish bunch |
| cabbage | Cabbage | 8 | 3 | 2 | yes | VF | seed → sprout → open rosette → round head → cabbage |
| corn | Corn | 9 | 3 | 3 | no | VF, TF | kernel → shoot → tall stalk → stalk with tasselled ears → corn cob with husk |
| onion | Onion | 12 | 2 | 3 | no | VF | seed → grass-like shoots → tall shoots with bulb tops → onions |
| spinach | Spinach | 14 | 2 | 3 | no | VF | seed → sprout → leafy rosette → spinach bunch |
| cucumber | Cucumber | 17 | 3 | 3 | yes | VF | seed → sprout → vine on little trellis with yellow flowers → hanging cucumbers |
| pumpkin | Pumpkin | 19 | 3 | 1 | no | VF | big seed → sprout → sprawling vine with flower → big orange pumpkin |
| wheat | Wheat | 41 | 3 | 4 | no | VF, TF | grain → green shoots → tall green stalks → golden wheat → tied bundle |
| sunflower | Sunflower | 52 | 3 | 2 | no | TF | striped seed → green stalk → budding head → yellow flower → seed head (sunflower_seeds) |

VF = vegetable field (per plot); TF = tractor field (per row; row harvest qty = plot qty × 2).

Every crop has unique art for **seed, sprout, growing, mature/ready and harvested item** (5 assets) plus a seed packet icon: 12 × 6 = 72 crop assets (ASSET_BIBLE.md §4).

## 5. Interaction workflows (vegetable field)

| Step | Tool | Gesture | Domain call | Feedback |
|---|---|---|---|---|
| 1 Prepare | Hoe | Drag hoe onto plot and rub 3× (or tap 3×) | `prepareSoil` ×3 | Soil clods flip, dirt particles, hoe "chk" sound; plot becomes furrowed dark soil |
| 2 Plant | Seed pouch → seed packet picker | Drag seed packet onto plot | `plantSeed` | Seed falls into furrow, soil pats closed (two little paw-pats), "plip" |
| 3 Water | Watering can | Drag can over plot; it tilts and pours while held over the plot (1.2 s cumulative) | `water` | Droplets, soil darkens with a wet sheen, "Give the little plant some water." |
| 4 Grow | – (auto) | Watch | `advanceGrowth` ×N | Sprout pops (squash-stretch), plant grows with sway, flowers bloom, fruit swells; "Look! The carrot is ready!" |
| 5 Harvest | Hands / basket | Tap plant (pulls up) or drag produce to basket | `harvest` | Produce pops out with a sparkle and arcs into the basket; counter bubble "+3" with the item icon; "Let's pick it!" |

**Multi-plot helper:** after the child has done a step once in a mission, the tool can be dragged across multiple plots in one continuous stroke (a "paintbrush" sweep), which makes 9-plot missions quick for older kids.

## 6. Tractor field rows

Rows use `RowStage` (grass → ploughed → seeded → watered → growing → ready → harvested). Each transition is driven by `VehicleGameController` completing a row with the matching task (VEHICLE_GAMEPLAY_SPECIFICATION.md). `growing → ready` is an automatic 3 s time-lapse after watering. Harvested rows return to `grass` once the trailer unloads.

## 7. Orchard (OrchardService)

```mermaid
stateDiagram-v2
  [*] --> thirsty
  thirsty --> watered: drag watering can to tree base
  watered --> blossom: auto (remove dry leaves first if present)
  blossom --> fruiting: auto 2 s (blossoms → fruits swell)
  fruiting --> fruiting: pick fruit (tap fruit → falls into basket)
  fruiting --> picked: last fruit picked
  picked --> thirsty: auto after basket collected
```

- Dry leaves (0–3 brown leaves) appear on `watered` for plants with `dryLeavesAppear`. Tap or drag each one off; they float down. Blossom starts after they are cleared.
- Each fruit is individually tappable; `ripeFruitSlots` tracks which positions still hold fruit.
- Basket: when the basket is full or all fruit is picked, tap the basket and it flies to the inventory (crate icon). `HarvestManager.collectFruit` is called per fruit, so counts are live.

| fruit | Form | Unlock | Fruits per cycle | Dry leaves |
|---|---|---|---|---|
| apple | tree | 11 | 5 | yes |
| orange | tree | 13 | 5 | yes |
| strawberry | bush (bed) | 15 | 6 | no |
| lemon | tree | 18 | 4 | yes |
| banana | tree (plant) | 20 | 1 bunch = 4 | yes |
| grapes | vine on pergola | 22 | 4 bunches | no |
| mango | tree | 24 | 4 | yes |
| watermelon | ground vine | 26 | 2 | no |

## 8. Flower garden (FlowerGardenService)

`empty → planted → watered → budding → bloom → cut`. Cutting 3 blooms (tap each) and tying them with a ribbon (drag ribbon to the bunch) yields one `bouquet`. Flowers in bloom raise `nectar`, which speeds bee hive filling (§ANIMAL_CARE 7). Flowers: tulip (16), daisy (16), rose (17), lavender (33), poppy (38).

## 9. HarvestManager contract

```dart
ActionResult collectFromPlot(FarmState s, String plotId);      // qty = crop.harvestQuantity + upgradeBonus
ActionResult collectFromRow(FarmState s, String rowId);
ActionResult collectFruit(FarmState s, String plantId, int slot);
ActionResult collectBouquet(FarmState s, String bedId);
ActionResult collectAnimalProduct(FarmState s, String animalId);
ActionResult collectHoney(FarmState s, String hiveId);
ActionResult unloadTrailer(FarmState s, String vehicleId);
```
All of these call `InventoryManager.add` and emit `ItemsHarvested(sourceId, items)` plus `ItemDiscovered` on first-ever collection.

Upgrade yield bonuses: Rich Soil (U04) +1 per plot; Big Baskets (U06) +1 fruit per orchard cycle.
