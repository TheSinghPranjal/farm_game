# Product Processing Specification

`ProductProcessingService` turns raw ingredients into products using data-driven recipes. The workshop scene shows a row of stations, and each recipe opens a station close-up with 2–4 simple steps.

## 1. Session lifecycle

```mermaid
stateDiagram-v2
  [*] --> picking: open workshop, tap product picture
  picking --> started: start(recipe) — ingredients reserved (removed from inventory)
  started --> stepping: perform step gestures
  stepping --> stepping: step complete → next step
  stepping --> finished: last step complete → output added to inventory
  stepping --> cancelled: back button → reserved ingredients refunded
  finished --> [*]
  cancelled --> [*]
```

- **Start** is rejected with `missingItems` if inputs are short. The UI greys the recipe card and shows the missing ingredient icon with a little arrow toward its source location ("Apples grow in the orchard!"). In story missions, `grantOnStart` guarantees the inputs.
- **Resume:** the session is persisted. Reopening the workshop resumes at `stepIndex`. On boot, a session older than the current launch is resumed if the child opens the workshop, and is otherwise kept (never silently consumed).
- **Atomicity:** reservation and refund are single state transitions. Inventory can never go negative.

## 2. Service API

```dart
class ProductProcessingService {
  bool canMake(FarmState s, String recipeId);
  Map<ItemId,int> missingFor(FarmState s, String recipeId);
  ActionResult start(FarmState s, String recipeId);
  ActionResult performStepGesture(FarmState s);   // one repetition of the current step
  ActionResult cancel(FarmState s);
}
```

## 3. Recipes

| recipeId | Station | Inputs → Output | Unlock | Steps (gesture × reps) |
|---|---|---|---|---|
| milk_bottle | bottler | milk ×1 → milk_bottle ×1 | 36 | 1 pour milk (drag pail to funnel, hold 1 s) → 2 fill clean bottle (tap bottle under spout) → 3 close lid (drag cap onto bottle) |
| apple_juice | juicer | apple ×3 → apple_juice ×1 | 37 | 1 wash apples (drag each to wash basin ×3, splash) → 2 put into juicer (drag ×3) → 3 press (hold the big button / pull lever down) → 4 fill bottle (drag bottle under spout) |
| strawberry_jam | cooking pot | strawberry ×3 → strawberry_jam ×1 | 38 | 1 wash strawberries (×3) → 2 put into pot (×3) → 3 stir and cook (circular drag ×3 loops; bubbles, steam) → 4 fill jam jar (drag jar under ladle, lid pops on) |
| orange_juice | juicer | orange ×3 → orange_juice ×1 | 39 | 1 wash → 2 put in juicer → 3 press → 4 fill bottle |
| flour | windmill mill | wheat ×3 → flour ×1 | 41 | 1 load wheat into hopper (drag bundle ×3) → 2 spin windmill (tap the sails ×4; sails turn, millstone grinds) → 3 fill sack (drag sack under chute) |
| bread | oven | flour ×1 → bread ×1 (water is free) | 42 | 1 mix flour and water (drag flour, drag jug; then stir ×2) → 2 knead dough (tap or press ×4; dough squishes) → 3 bake (drag tray into oven, close door, 2 s timer with a cozy glow) → 4 pack loaf (drag into paper bag) |
| butter | butter churn | milk ×1 → butter ×1 | 43 | 1 pour milk into churn → 2 churn (up-down drag ×5) → 3 shape butter (drag into mould; it pops out a square) |
| cheese | cheese press | milk ×2 → cheese ×1 | 44 | 1 pour milk into container → 2 mix and process (stir ×3) → 3 form cheese (drag curds into round mould, press ×2) → 4 package (drag wax paper / tap to wrap) |
| honey_jar | honey extractor | honey ×1 → honey_jar ×1 | 45 | 1 collect honey (drag frame into extractor, spin handle ×3) → 2 filter (tap the tap; honey flows through sieve) → 3 fill glass jar (drag jar under spout, lid + label) |
| yarn | spinning wheel | wool ×1 → yarn ×1 | 48 | 1 put wool on wheel → 2 spin (circular drag ×3; wool turns to thread) → 3 roll into ball (tap ×3) |

The spec's "fresh milk bottles" uses milk_bottle, and "Milk → Cheese / Butter" uses cheese and butter. The spec's 9 listed products are all covered, plus yarn.

## 4. Gesture kinds (shared with animals)

| GestureKind | Description | Completion |
|---|---|---|
| drop | Drag item onto a glowing target | released inside target (generous hit box) |
| hold | Press and hold target or drag-and-hold | cumulative 0.8–1.2 s |
| rub | Back-and-forth drag over area | each direction change inside area = 1 rep |
| circle | Circular drag around a centre | each 300° of swept angle = 1 rep (radius tolerance 40–260 px) |
| upDown | Vertical drag strokes | each stroke > 120 px = 1 rep |
| tap | Tap target | each tap = 1 rep |
| slideAlong | Drag along a dotted guide | progress ≥ 0.9 |

All gestures have an **assist**: after 8 s idle, the hand-pointer demonstrates the gesture, and after 3 demonstrations a single tap completes the current rep.

## 5. Feedback

- Each rep: squash or wobble of the target, a sound (splash, squish, whirr), and a particle puff.
- Step complete: a green leaf check fills on the step track (2–4 leaf icons across the top).
- Finished: the product slides to the front, sparkles, and the voice names it ("Yummy strawberry jam!"). The product icon flies to the pantry crate icon, the counter bumps, and `ProductMade` is emitted.

## 6. Workshop scene layout

A cozy wooden workshop interior (warm light through windows). Stations are placed left→right in the order they unlock. Locked stations are covered with a cloth. The windmill mill is reached through a door on the right (exterior view of the windmill). A recipe card rack shows each product's picture over its ingredient pictures (e.g. 3 apples → juice), with a lock or greyed state.
