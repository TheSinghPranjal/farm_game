# Little Farm – Happy Harvest: Architecture

## 1. Guiding principles

1. **One source of truth.** The whole game is one immutable, serializable `FarmState`. Every screen reads slices of it, and every action produces a new one.
2. **Pure Dart domain.** All game rules live in `domain/` with no Flutter imports, so they are unit-testable in milliseconds and reusable by the playthrough simulator.
3. **Actions in, events out.** A domain service takes `(FarmState, …args)` and returns `ActionResult { FarmState next, List<FarmEvent> events }` or a friendly `Rejection`. Missions, rewards, audio, haptics and analytics-free telemetry react to **events**. They never poll state.
4. **Data-driven content.** Crops, animals, recipes, missions and so on are JSON in `assets/data/`. Adding a crop is a data change plus art; no engine change.
5. **No real-time waiting.** Nothing depends on wall-clock time. Growth is driven by actions and short animations. If the app is killed mid-animation, the restored state resolves forward to the next friendly state, never backward.
6. **Never punish.** Domain services have no failure states that lose items, coins or progress. Wrong moves produce a `Rejection` with a gentle reason that the UI turns into a hint.
7. **Granular rebuilds.** UI widgets `select` the smallest slice they need. Animations live in leaf widgets with their own controllers, and static scenery is cached as raster layers.

## 2. Layer diagram

```mermaid
flowchart TB
  subgraph Presentation["Presentation (Flutter)"]
    Screens[Screens / Scenes]
    Painters[Painted Asset Kit<br/>CustomPainter + raster cache]
    Anim[Animation rigs]
    Input[Gesture + Drag/Drop widgets]
  end
  subgraph Application["Application (Riverpod)"]
    FGC[FarmGameController<br/>Notifier&lt;FarmState&gt;]
    Bus[FarmEventBus]
    Sel[Selector providers]
    Tut[TutorialDirector]
  end
  subgraph Domain["Domain (pure Dart)"]
    Svc[Services:<br/>CropGrowth, Orchard, AnimalCare,<br/>Harvest, Inventory, Processing,<br/>Vehicle, MarketOrder, Progression,<br/>Decoration, Reward, FarmMap]
    Ent[Entities + FarmState]
    Cat[GameCatalog definitions]
  end
  subgraph Infra["Infrastructure"]
    Save[SaveGameManager<br/>Hive CE]
    Audio[AudioManager<br/>audioplayers + flutter_tts]
    Hap[HapticsManager]
    Loader[CatalogLoader<br/>assets/data/*.json]
  end
  Screens --> Sel --> FGC
  Input --> FGC
  FGC --> Svc --> Ent
  Svc --> Cat
  FGC --> Bus
  Bus --> Svc
  Bus --> Audio
  Bus --> Hap
  Bus --> Anim
  FGC --> Save
  Loader --> Cat
```

## 3. Action → event pipeline

```mermaid
sequenceDiagram
  participant UI as Scene widget
  participant C as FarmGameController
  participant S as Domain service
  participant B as FarmEventBus
  participant P as FarmProgressionManager
  participant R as RewardManager
  participant SG as SaveGameManager
  UI->>C: dispatch(WaterPlot(plotId))
  C->>S: cropGrowth.water(state, plotId)
  S-->>C: ActionResult(next, [PlotWatered])
  C->>C: state = next
  C->>B: publish(PlotWatered)
  B->>P: onEvent → mission progress++
  P-->>C: ActionResult(next', [ObjectiveProgressed])
  B->>SG: scheduleSave (debounced 300 ms)
  Note over UI: UI listens to PlotWatered → water-drop animation + sfx
  P-->>B: MissionCompleted(levelId)
  B->>R: grant reward once (idempotent on levelId)
```

**Reentrancy rule:** follow-up results from event handlers (progression, rewards) are applied through `controller.applyFollowUp` inside the same dispatch turn, in a queue. Handlers never call `dispatch` recursively, which keeps event ordering deterministic and testable.

## 4. How crops, animals and products reach the market

```mermaid
flowchart LR
  subgraph Sources
    VF[Vegetable Field<br/>10 crops]
    TF[Tractor Field<br/>wheat · corn · sunflower]
    OR[Orchard<br/>8 fruits]
    AB[Animal Barn<br/>8 animals]
    BG[Bee Garden<br/>bees]
    FG[Flower Garden<br/>5 flowers]
  end
  HM[HarvestManager]
  INV[(InventoryManager)]
  PPS[ProductProcessingService<br/>Workshop + Windmill]
  MOM[MarketOrderManager]
  VGC[VehicleGameController<br/>truck delivery]
  RW[RewardManager]
  DEC[FarmDecorationManager<br/>upgrades + decorations]

  VF -- harvest --> HM
  TF -- trailer unload --> HM
  OR -- pick --> HM
  AB -- milk · eggs · wool --> HM
  BG -- honey --> HM
  FG -- bouquets --> HM
  HM -- add items --> INV
  INV -- ingredients --> PPS -- products --> INV
  INV -- fill basket --> MOM
  MOM -- delivery order --> VGC -- delivered --> MOM
  MOM -- order complete --> RW
  RW -- coins · stars · stickers --> DEC
  DEC -- unlock plots/areas --> Sources
```

## 5. Service responsibilities

Each service is a stateless class over `FarmState` plus `GameCatalog`, except where marked.

| Service | Responsibility | Owns state slice | Emits |
|---|---|---|---|
| **FarmGameController** (Riverpod `Notifier<FarmState>`) | Holds the current `FarmState`; routes actions to services; applies results; publishes events; drives the follow-up queue; exposes `dispatch`. The only mutator of state. | whole state | – |
| **FarmMapManager** | Location unlock checks, location availability badges ("something to do here"), last visited location, map camera targets. | `unlockedLocations`, `mapState` | `LocationUnlocked`, `LocationVisited` |
| **CropGrowthService** | Plot state machine for the vegetable field and tractor field rows: prepare, plant, water, grow-step, weed, ready, harvest hand-off, clear. Startup resolution of interrupted growth. | `cropPlots`, `fieldRows` | `SoilPrepared`, `SeedPlanted`, `PlotWatered`, `CropGrew`, `WeedRemoved`, `CropReady` |
| **OrchardService** | Tree/bush/vine state machine: water, remove dry leaves, blossom, fruit, pick individual fruit. | `orchardTrees` | `TreeWatered`, `DryLeavesRemoved`, `FruitRipened`, `FruitPicked` |
| **FlowerGardenService** | Flower beds: plant, water, bloom, cut bouquet; flower count feeds bee honey rate. | `flowerBeds` | `FlowerPlanted`, `FlowerBloomed`, `BouquetCollected` |
| **AnimalCareService** | Per-animal care-sequence state machine from species data (feed, brush, wash, clean, milk, shear, collect); happiness; product readiness. Also fish feeding and bee hive filling. | `animals`, `pond`, `beehives` | `AnimalFed`, `AnimalCared(action)`, `AnimalHappy`, `ProductReady`, `FishFed`, `HiveFilled` |
| **HarvestManager** | The only path from a source into inventory. Converts a harvest/collect event into item quantities from catalog yields, applies yield bonuses from upgrades, calls InventoryManager. | – | `ItemsHarvested(source, items)` |
| **InventoryManager** | Add/remove/check items atomically; non-negative invariant; per-item capacity (soft, generous); discovered-items set for the collection book. | `inventory`, `discoveredItems` | `InventoryChanged`, `ItemDiscovered` |
| **ProductProcessingService** | Recipe sessions: start (reserve ingredients), advance step, cancel (refund reserved ingredients), finish (consume and produce). Resumable across restarts. | `processingSession` | `ProcessingStarted`, `ProcessingStepDone`, `ProductMade` |
| **VehicleGameController** (domain part) | Vehicle selection, attachment validity, row/route progress tracking (monotonic progress 0..1), row completion effects on field rows, trailer cargo, truck route deliveries. | `vehicles`, `vehicleSession` | `VehicleSelected`, `AttachmentFitted`, `RowCompleted(task)`, `CargoLoaded`, `DeliveryArrived` |
| **MarketOrderManager** | Order creation (scripted for missions, generated for Market Day), basket fill validation, completion, delivery-order hand-off to vehicles, reward claim (idempotent). | `marketOrders`, `marketDay` | `OrderCreated`, `BasketItemAccepted`, `BasketItemRejected`, `OrderCompleted`, `OrderDelivered` |
| **FarmProgressionManager** | Mission state machine (locked, available, active, complete); objective tracking from events; unlock grants (locations, crops, animals, recipes, vehicles); tutorial flags. | `missions`, `unlocks`, `tutorial` | `MissionStarted`, `ObjectiveProgressed`, `MissionCompleted`, `ContentUnlocked` |
| **FarmDecorationManager** | Farm upgrades (renovations, expansions) and slot-based decorations; costs; visual stage of each map building. | `upgrades`, `decorations` | `UpgradePurchased`, `UpgradeBuilt`, `DecorationPlaced` |
| **RewardManager** | Grants coins/stars/stickers exactly once per reward key (`mission:<id>`, `order:<id>`, `care:<animal>:<cycle>`); keeps the ledger of claimed keys. | `wallet`, `rewardLedger`, `stickers` | `RewardGranted` |
| **SaveGameManager** (infra) | Debounced write-through, lifecycle flush, schema versioning and migrations, backup slot, corruption recovery. | – | – |
| **AudioManager** (infra) | Music, ambience, SFX, animal and voice channels; settings-aware; ducking under voice; preloading per scene. | reads `settings` | – |
| **HapticsManager** (infra) | Light/selection haptics mapped from events, settings-aware. | reads `settings` | – |
| **TutorialDirector** (application) | Chooses the next hint (hand-pointer target + voice line) from the active mission objective and current scene state; idle-timer nudges. | `tutorial` flags via progression | – |

## 6. State management (Riverpod)

- `catalogProvider` – `FutureProvider<GameCatalog>`, loaded once at boot.
- `farmGameControllerProvider` – `NotifierProvider<FarmGameController, FarmState>`.
- Slice selectors (keep widgets granular):
  - `plotProvider(plotId)` → `ref.watch(farmGameControllerProvider.select((s) => s.cropPlots[plotId]))`
  - `animalProvider(animalId)`, `itemQuantityProvider(itemId)`, `walletProvider`, `activeMissionProvider`, `locationStatusProvider(locationId)`.
- `farmEventsProvider` – `StreamProvider<FarmEvent>` from the bus. Scenes listen with `ref.listen` to trigger one-shot animations and sounds.
- `settingsProvider` – a slice of state, but also mirrored synchronously for AudioManager.
- Services are plain objects exposed by `Provider`s so tests can override them.

Riverpod is used **without code generation** to keep the build simple. Models are hand-written immutable classes with `copyWith`, `==`, `toJson` and `fromJson`.

## 7. Navigation (go_router)

```
/                     Boot (load catalog + save) → redirect
/home                 Home screen (Play / Continue / Settings)
/map                  Farm map (hub)
/map/decorate         Decoration mode overlay on the map
/scene/:locationId    Location scene (vegetable_field, orchard, barn, tractor_field,
                      workshop, market, flower_garden, pond_bees)
/scene/barn/:animalId Animal care close-up
/scene/workshop/:recipeId  Recipe station
/scene/tractor_field/drive/:task  Driving scene
/missions             Mission picker (story path)
/reward/:levelId      Reward celebration (modal page)
/collection           Stickers + discovered items book
/avatar               Farmer customization
/parent               Parental gate → /parent/settings, /parent/privacy
```

- The map → scene transition is a **camera zoom** into the tapped location (shared-element style), implemented with a `CustomTransitionPage`.
- Scenes are never nested more than two deep. The back-to-farm button always goes to `/map`.
- Game modes (Story, Free Farm, Market Day, Animals, Tractor) are a `GameMode` value on `FarmState.session`, not separate routes. Modes filter which hints and objectives show.

## 8. Rendering approach

- **Flutter widgets:** menus, dialogs, HUD, inventory tray, progress, drag-and-drop (`Draggable`/`DragTarget` plus a custom `DragSource` for big targets).
- **CustomPainter:** scenery, plots, crops, animals, vehicles, products. See ASSET_BIBLE.md for the "Storybook Brush" painted asset kit.
- **Raster cache:** each painted asset is rendered once per (assetId, variant, size bucket) to a `ui.Image` via `PictureRecorder` and drawn with `drawImageRect`. Animations transform cached parts (rig layers) rather than repainting paths every frame.
- **Optional PNG override:** `AssetRegistry` resolves `assetId` → bundled PNG if present, otherwise the painter. Commissioned or generated art can drop in later without code changes.
- **No Flame.** Tractor driving is path-following under the finger, which is easy with `GestureDetector` plus `AnimationController`. Physics are explicitly out of scope.

## 9. Dependencies

| Package | Purpose |
|---|---|
| `flutter_riverpod` | State management |
| `go_router` | Navigation |
| `hive_ce`, `hive_ce_flutter` | Local persistence (maintained Hive fork; stores JSON maps, no adapters/codegen) |
| `audioplayers` | Music/SFX |
| `flutter_tts` | On-device voice narration fallback until recorded voice lines exist |
| `path_provider` | Hive directory |
| `collection` | Equality helpers |
| dev: `flutter_test`, `integration_test`, `flutter_lints` | Tests and lints |

Exact versions are resolved with `flutter pub add` at Stage 3 and pinned in `pubspec.lock`. No network, ads, analytics or IAP packages.

## 10. Folder structure

As built (Stage 3). The domain is grouped by layer rather than per feature, because every service shares one `FarmState`.

```
lib/
  main.dart                     // orientation lock, ProviderScope, runApp (Stage 4)
  application/                  // Riverpod: boot.dart, farm_game_controller.dart,
                                //   farm_event_bus.dart, selectors.dart
  domain/                       // pure Dart, no Flutter imports
    core/        action_result.dart (ActionResult, Rejection, Tx), farm_event.dart, json.dart
    catalog/     definitions.dart (ItemDef, CropDef, …, FarmLevel), game_catalog.dart
    state/       farm_state.dart (FarmState and every runtime model)
    services/    farm_services.dart (bundle + run/follow-up queue) and one service per system:
                 inventory, reward, unlock, crop_growth, orchard, flower_garden,
                 animal_care, processing, vehicle, market_order, progression,
                 decoration, farm_map
  infrastructure/
    catalog/     catalog_loader.dart (asset bundle → GameCatalog)
    save/        save_store.dart (Hive CE + in-memory), save_game_manager.dart,
                 migrations.dart, sanitizer.dart
  core/
    constants/   palette.dart
    utilities/   noise.dart
    art/         brush.dart, shapes.dart, art_asset.dart, rig_builder.dart, art_registry.dart,
                 raster_cache.dart, art_image.dart, paper_texture.dart
      library/   one painter file per family (crops, orchard, flowers, products, tools, animals,
                 characters, vehicles, buildings, decorations, props, ui_art, backgrounds)
  features/      screens and scene widgets (Stage 4)
assets/data/
  catalog/       items, crops, fruits, flowers, animals, recipes, vehicles, locations,
                 upgrades, decorations (+ 24 map slots), customers, farm (new game, shelters)
  levels/        levels_XXX_YYY.json (Stage 5)
test/
  domain/        one test file per service + catalog, fuzz (10,000 random actions)
  infrastructure/ save/load/recovery/debounce/sanitiser
  application/   controller, selectors, asset-bundle catalog load
  art/           gallery, registry, asset catalog
```

## 11. Offline and lifecycle

- There is no network code path. The release Android manifest declares no INTERNET permission, and there are no iOS ATS exceptions.
- `AppLifecycleListener`: on `pause`/`inactive`/`detached`, flush the save immediately and pause audio. On `resume`, resume ambience and re-run `CropGrowthService.resolveInterrupted` (idempotent).
- Boot: load catalog → open Hive → load save (or backup, or new game) → migrate → resolve interrupted sessions → route.

## 12. Error handling

- Domain: `Rejection` enum (`notReady`, `wrongTool`, `wrongItem`, `missingItems`, `locked`, `alreadyDone`, `full`). The UI maps each one to a gentle hint animation and voice line. There are no error dialogs for children.
- Infrastructure: catalog validation errors fail fast in debug. Save corruption falls back to the backup, then to a fresh state with a logged warning. A crash never wipes the save.
- `FlutterError.onError` / `PlatformDispatcher.onError` log locally only.
