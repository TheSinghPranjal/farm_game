# Animal Care Specification

`AnimalCareService` runs a data-driven care sequence per animal. All care is gentle and positive. Animals never get sick, sad, hurt or neglected.

## 1. Generic care state machine

```mermaid
stateDiagram-v2
  [*] --> idle
  idle --> hungry: scene opens and the cycle is not started (cosmetic: animal looks at feed)
  hungry --> eating: step 1 (feed) completed
  eating --> caring: eating animation ends
  caring --> caring: next care step completed
  caring --> productReady: all steps done (if species has a product)
  caring --> happy: all steps done (no product)
  productReady --> happy: collect product
  happy --> idle: celebration ends; cycle counter++
```

- `careStepIndex` points into `species.careSequence`. Each step needs `repetitions` gesture completions (rubs, taps or pulls), and each repetition gives instant feedback (bubbles, sparkles, hearts).
- `happiness` rises +20 per step, capped at 100, and never decays below 40. It drives only idle-animation flavour (bouncier when happy).
- A cycle can always be repeated (Free Farm / Animals mode). In story mode, product yield per cycle is fixed.
- Leaving mid-cycle keeps `careStepIndex`. On return the animal continues from that step. Nothing resets or decays.

## 2. Service API

```dart
class AnimalCareService {
  ActionResult performCareGesture(FarmState s, String animalId, ToolId tool); // one repetition
  ActionResult collectProduct(FarmState s, String animalId);                 // → HarvestManager
  CareStepDef? currentStep(FarmState s, String animalId);
  List<AnimalCareTask> tasksFor(FarmState s, String animalId);
  ActionResult feedFish(FarmState s);                       // pond
  ActionResult collectFishFeed(FarmState s);                // tap feed sack (free)
  ActionResult tickHive(FarmState s, String hiveId);        // bees visit blooming flowers (scene-driven)
  ActionResult collectHoney(FarmState s, String hiveId);
}
```
Wrong tool for the current step returns `wrongTool`. The animal tilts its head, and the correct tool in the tray wiggles.

## 3. Species care sequences

| Animal (name) | Unlock lvl | Steps (tool · gesture × reps) | Product |
|---|---|---|---|
| Chicken (Chiku) | 21 | 1 pourGrain (feedBucket · drop onto feeder) → 2 feed (auto: chickens peck, 2 s) → 3 collect (hands · tap each egg ×3, eggs appear in nest after happy dance) | egg ×3 |
| Cow (Bobo) | 23 | 1 feed (fresh grass bundle · drop at trough) → 2 milk (milkPail placed, then gentle pull-down drag ×4; milk streams fill pail) → 3 collect (drag full pail to milk can) | milk ×2 |
| Sheep (Wooly) | 27 | 1 feed (feedBucket · drop) → 2 wash/brush (brush · rub ×4, fluff sparkles) → 3 shear (shears · slide along glowing wool line ×3; wool puffs off, sheep looks fresh and happy, a "haircut", no skin shown) → 4 collect (tap wool pile) | wool ×2 |
| Goat (Gigi) | 29 | 1 feed (leafy branch · drop) → 2 brush (brush · rub ×3) → 3 milk (pail + pull ×3) → collect | milk ×1 |
| Rabbit (Coco) | 30 | 1 choose carrots (drag a carrot from the feed basket; feed is free, not inventory) → 2 feed (drop at bowl, munching) → 3 cleanHome (broom · sweep ×3 over hutch, old straw → fresh straw) | none → "Coco sticker" + 5 coins first time |
| Pig (Pinky) | 31 | 1 prepare bowl (drag veggie scraps then pour water) → 2 feed (auto munch) → 3 wash (sponge · rub ×4 bubbles; then bubbleWand tap to pop bubbles ×3) | none → "Pinky sticker" |
| Duck (Daisy) | 32 | 1 feed (feedBucket · scatter drop) → 2 fillPond (watering can / hose drag, pond level rises) → 3 collect eggs | egg ×2 |
| Horse (Ruby) | 34 | 1 feed hay (hay bale · drop) → 2 brush coat (brush · rub ×4, coat shines) → 3 cleanHome (broom sweep ×3) → 4 decorate (drag ribbon/flower to mane: 3 choices) | none → "Ruby sticker" + mane decoration persists |

Feed items (grass, grain, hay, leafy branch, carrots for Coco, veggie scraps) are **unlimited free tools**, not inventory. Children never need to farm feed before caring for animals.

## 4. Animation set per animal

Each animal rig (ASSET_BIBLE.md §5) supports:
`idle` (breathing loop + species flourish), `blink`, `tailWag`, `walk` (barn wander), `eat`, `happy` (jump/hearts), `sleep` (Zzz on the map at dusk tint), `beingCared` (eyes closed, content), `productCollect` (species-specific: hen stands to reveal eggs, cow moos, sheep shake), `wrongTool` (head tilt + "?").

## 5. Care tools

| Tool | Used for | Gesture |
|---|---|---|
| feedBucket | grain, pellets | drop on feeder/ground |
| grass bundle, hay bale, leafy branch, carrot | species feed | drop at trough/mouth |
| milkPail | cow, goat | place, then pull-down drags on the udder area (simplified glowing "milk here" zone; non-graphic) |
| brush | sheep, goat, horse | rub back and forth on body |
| sponge, bubbleWand | pig | rub; tap bubbles |
| shears (rounded, toy-like) | sheep | slide along a dotted guide |
| broom | rabbit hutch, horse stable, shelters | sweep across |
| watering can / hose | duck pond | drag over pond |
| ribbon, flower clip | horse | drop on mane |

## 6. Barn scene layout

The barn is a wide interior/yard composite with pens. Animals unlock pens progressively (coop → cow stall → sheep shelter → goat pen → rabbit hutch → pig sty → duck pond corner → horse stable). Tapping an animal plays its sound, says its name, and zooms into the **AnimalCareScene** close-up. A small badge over each pen shows the next care tool icon.

"Clean animal shelters" missions (Chapter 3) use a shelter-cleaning mini-scene: sweep old straw (broom ×3 zones), then drop fresh straw bale, then tap the water trough to refill. Domain: `careAction(cleanHome)` on any animal with `cleanHome` in its sequence, plus a standalone `cleanShelter(shelterId)` action for coop, sheep shelter and stable.

## 7. Pond and bees

**Fish pond:** tap the feed sack to scoop fish feed (`collectFishFeed`, up to 3 scoops held). Drag a scoop to the water and the koi trio swims up with bubbles and hearts (`feedFish`). Pond decorations (lily pads, stepping stones, little bridge, frog statue) use pond decoration slots. No fishing or catching.

**Bees:** hives fill as bees visit blooming flowers in the bee garden beds. Each bloom tapped or each bee that reaches a flower adds +20 `honeyFill` (`tickHive`, driven by the scene's bee flight animation). At 100 the hive glows and the child drags the honey frame into the jar crate (`collectHoney` → honey ×1). Bees are drawn as round, friendly cartoon bees. There are no stings and no swarm visuals.

## 8. Rules checklist

- [x] No violence, suffering, harsh treatment or medical procedures.
- [x] Shearing shown as a fluffy haircut. Milking is abstracted to a glowing "milk here" zone with a pail and is not anatomically detailed.
- [x] No penalties for incomplete care. State is preserved.
- [x] Every successful action gives a happy reaction.
