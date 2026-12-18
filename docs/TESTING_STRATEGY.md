# Testing Strategy

## 1. Pyramid

| Layer | Tooling | Scope | Target count |
|---|---|---|---|
| Domain unit tests | `flutter_test` (pure Dart) | every service rule, invariant, rejection | ~250 |
| Catalog/data validation | unit | JSON integrity, references, 100 missions | ~30 |
| Simulation | unit, headless | full 1→100 playthrough using only domain services | 3 (greedy, random-order, Free Farm fuzz) |
| Persistence | unit with temp Hive dir | round-trips, migrations, recovery | ~25 |
| Widget tests | `flutter_test` + `ProviderScope` overrides | every screen at 3 sizes; key interactions with `tester.drag` | ~60 |
| Golden tests | `matchesGoldenFile` | painted asset kit samples, map, one frame per scene | ~40 |
| Integration | `integration_test` on emulator/simulator | plant→harvest→make→sell happy path; restart restoration | 4 |

CI command: `flutter analyze && flutter test && flutter test integration_test` (integration on a local device/emulator).

## 2. Required test cases (from spec Part 26)

**Crop:** prepare soil (rub threshold) · plant seed (only on prepared) · water (only seeded) · advance growth through each stage · harvest mature crop adds `harvestQuantity` · reject immature harvest (`notReady`, inventory unchanged) · weeds pause growth until removed · `resolveInterrupted` moves growing → ready · save/restore crop plot exact.

**Animal:** feed cow → step advances · milk cow (4 pulls) → product ready → collect adds milk ×2 · feed chicken → collect eggs ×3 · feed sheep → brush → shear → wool ×2 · wrong tool rejected without state change · care state persists mid-cycle · happiness never < 40 · rabbit/pig/horse award sticker once.

**Inventory:** add harvest · remove ingredients · processing consumes exact inputs · market sale removes items · quantity validation (`missingItems`) · prevent negative stock (property test: random add/remove sequences keep all ≥ 0) · atomic multi-item removal (all or nothing).

**Processing:** apple juice · strawberry jam · cheese · bread · milk bottling · honey packaging (plus flour, butter, orange juice, yarn) · start rejected when short · cancel refunds reservation exactly · session survives save/restore and resumes at the step.

**Vehicle:** select tractor · attach wrong attachment rejected · start mission · progress is monotonic and clamped · complete field row transitions row stage · harvest fills trailer · unload adds to inventory · load goods to truck · deliver marks order delivered · end session returns cargo · complete mission objective counted.

**Market:** create scripted order · generate order only from stock (property test over random inventories) · accept correct item · reject wrong item (inventory unchanged) · reject overfill · complete order · **reward granted exactly once** (double `complete`, restart-and-complete) · abandon refunds basket · colour and sort orders validate.

**Levels:** load all 100 missions · ids 1..100 contiguous and unique · every referenced crop/fruit/animal/recipe/vehicle/item/location/upgrade id exists · `unlockConditions` form a chain with no cycles · each objective's target is unlocked at or before that mission (or in `unlocksOnStart`) · rewards non-negative, each mission ≥ 1 star · every chapter boundary unlocks its location · tutorial pointer targets are valid.

## 3. Widget tests

Farm map (hotspots tappable, locked wiggle, badge shows), crop field (drag hoe/seed/can produces state changes), animal barn (tap animal → care scene, tool drag), vehicle screen (drag along path completes row with fake clock), workshop (recipe steps complete), market (drag correct/wrong item), inventory (counts update live), settings behind parental gate. **Responsive:** each screen pumped at 1920×1080, 2400×1080 (20:9 phone), 2048×1536 (4:3 iPad), and 1334×750. Assert no overflow errors and that all interactive targets are within the viewport and ≥ 48 dp.

## 4. Simulation tests (`test/simulation/`)

`PlaythroughBot` drives only domain services:
1. **Greedy story run:** for mission 1..100, start it, then satisfy each objective with the minimal action sequence (a planner per `ObjectiveType`), complete, and assert the reward was granted once and unlocks were applied. It checks the economy constraints in LEVEL_PROGRESSION_SPECIFICATION.md §7 and ensures no `grantOnStart` top-up was *required* for coins.
2. **Shuffled run:** same, but interleaves random Free Farm actions (selling items, building optional upgrades, buying decorations) between missions. Every mission must still be completable (grants permitted).
3. **Fuzz:** 10,000 random valid/invalid actions on random states. Invariants hold (ENTITY_MODELS.md §4), nothing throws, and save round-trips are stable.

## 5. Performance checks

- `flutter run --profile` on a mid-range Android device. The DevTools timeline must show no frames over 16 ms during the map pan, crop growth with 9 plots, and the market coin burst.
- A widget test counts rebuilds via a `debugRebuildCounter` on map hotspots when one plot changes (expect 0 hotspot rebuilds).

## 6. Resource hygiene

- A test helper pumps each scene, navigates away, and asserts `tester.binding.transientCallbackCount == 0` (no leaked tickers).
- AudioManager tests use a fake player and assert disposal on scene exit.

## 7. Manual QA checklist (release gate)

Fresh install through mission 10 with a real child-sized hand (big taps), airplane mode play, kill app during growth/milking/driving/recipe and verify restore, every settings toggle, parental gate, all 8 locations on phone and tablet, VoiceOver/TalkBack smoke check (buttons labelled), Android back button behaviour (goes to the map, never exits from a scene).
