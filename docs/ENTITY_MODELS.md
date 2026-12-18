# Entity Models

All models are immutable Dart classes with `copyWith`, value equality, `toJson()` and `fromJson()`. **Definitions** (catalog, read-only, loaded from JSON) are kept separate from **runtime state** (inside `FarmState`, saved).

## 1. Shared types

```dart
typedef ItemId = String;      // 'carrot', 'milk', 'strawberry_jam'
typedef LocationId = String;  // 'vegetable_field', ...
typedef AssetId = String;     // 'crop/carrot/stage_3'  (see ASSET_BIBLE.md)

enum ItemCategory { crop, fruit, flower, animalProduct, processed }
enum LocationKind { vegetableField, orchard, flowerGarden, barn, pondBees, workshop, tractorField, market }
enum ToolId { hoe, seedPouch, wateringCan, basket, weedHand, feedBucket, brush, sponge, broom, milkPail, shears, bubbleWand, fishFeed, honeyFrame }
enum GameMode { story, freeFarm, marketDay, animals, tractor }

class ItemStack { final ItemId itemId; final int quantity; }   // quantity >= 1
class Reward { final int coins; final int stars; final String? stickerId; final List<Unlock> unlocks; }
class Unlock { final UnlockKind kind; final String id; }       // location|crop|fruit|flower|animal|recipe|vehicle|attachment|upgrade|decoration|mode
```

## 2. Catalog definitions

```dart
class ItemDef {
  final ItemId itemId; final String displayName; final ItemCategory category;
  final AssetId assetId; final String source;            // 'crop:carrot', 'animal:cow', 'recipe:cheese'
  final String voiceLineId; final List<String> colorTags; // ['orange'] for colour orders
  final int sellPrice;                                    // coins in market orders
}

class CropDef {                    // field crops (vegetable field & tractor field)
  final String cropId; final String name; final ItemId harvestItem;
  final AssetId seedAsset; final List<AssetId> growthStageAssets; // sprout, growing, mature
  final AssetId harvestedAsset;
  final int growthSteps;           // visual steps after watering (2–3)
  final int harvestQuantity;       // per plot (2–4)
  final List<CropAction> requiredActions;  // [prepare, plant, water] (+ weed for some)
  final bool weedsAppear;
  final Set<LocationKind> growsIn; // vegetableField and/or tractorField
  final int unlockLevel;
  final Duration growthAnimation;  // per step, 1.2–2.0 s
}

class FruitPlantDef {              // orchard
  final String plantId; final PlantForm form;  // tree, bush, vine, groundVine
  final ItemId fruitItem; final int fruitsPerCycle; // 3–6 individually pickable
  final List<AssetId> stageAssets; // bare, leafy, blossom, fruiting
  final bool dryLeavesAppear; final int unlockLevel;
}

class FlowerDef { final String flowerId; final List<AssetId> stageAssets; final ItemId bouquetItem; final int nectarValue; final int unlockLevel; }

class CareStepDef {
  final CareAction action;         // feed, pourGrain, milk, brush, wash, shear, cleanHome, fillPond, collect, decorate
  final ToolId tool;               // tool the child drags
  final GestureKind gesture;       // drop, rub (scrub back & forth), pull (drag down), tap, sweep
  final int repetitions;           // rubs/taps needed (3–6)
  final String voiceLineId;
}

class AnimalSpeciesDef {
  final String speciesId; final String category; // 'large', 'poultry', 'small'
  final String defaultName;        // 'Bobo'
  final List<CareStepDef> careSequence;
  final ItemId? productItem; final int productQuantity; // null => sticker/heart reward only
  final String soundId; final AssetId rigId; final int unlockLevel;
}

class RecipeDef {
  final String recipeId; final String stationId; // washBasin, pot, juicer, mill, oven, churn, cheesePress, bottler, honeyExtractor, spinningWheel
  final List<ItemStack> inputs; final ItemStack output;
  final List<ProcessStepDef> steps; // 2–4
  final int unlockLevel;
}
class ProcessStepDef { final ProcessAction action; final GestureKind gesture; final int repetitions; final AssetId propAsset; final String voiceLineId; }
enum ProcessAction { wash, putIn, stir, cook, press, pour, mix, knead, bake, churn, form, fill, closeLid, pack, filter, spin, grind }

class VehicleDef { final String vehicleId; final List<String> compatibleAttachments; final Set<VehicleTask> tasks; final AssetId rigId; final String engineSoundId; final int unlockLevel; }
enum VehicleTask { plough, seed, water, harvest, transport, deliver }

class LocationDef { final LocationId id; final LocationKind kind; final Offset mapPosition; final int unlockLevel; final List<String> visualStates; }

class UpgradeDef { final String upgradeId; final String targetLocation; final int coinCost; final int starsRequired; final int unlockLevel; final List<Unlock> grants; final String visualStateAfter; }
class DecorationDef { final String decorationId; final int coinCost; final int unlockLevel; final AssetId assetId; final Set<String> allowedSlotTags; }
class CustomerDef { final String customerId; final String name; final AssetId rigId; final List<ItemId> favourites; }

class FarmLevel {                 // = mission
  final int levelId; final String title; final int chapter; final LocationId location;
  final List<ObjectiveDef> objectives;
  final List<String> requiredCrops; final List<String> requiredAnimals; final List<ItemId> requiredProducts;
  final List<String> availableVehicles; final List<String> availableActivities;
  final Reward reward; final UnlockCondition unlockConditions; // previous mission(s) + optional stars
  final List<TutorialStep> tutorial; final ScriptedOrder? scriptedOrder;
  final Map<ItemId,int> grantOnStart;   // safety net: items given if missing so the mission is always playable
}
class ObjectiveDef { final ObjectiveType type; final String? targetId; final int count; final AssetId iconAsset; }
enum ObjectiveType {
  prepareSoil, plantCrop, waterPlot, removeWeeds, harvestCrop,
  waterTree, removeDryLeaves, pickFruit,
  plantFlower, collectBouquet,
  feedAnimal, careAction, collectProduct, feedFish, collectHoney,
  makeProduct,
  ploughRows, seedRows, waterRows, harvestRows, loadCargo, deliver,
  completeOrder, sortCrates,
  buildUpgrade, placeDecoration,
  haveItems,
}
class TutorialStep { final String voiceLineId; final String pointerTarget; final ObjectiveType? until; }
```

## 3. Runtime state

```dart
class FarmState {
  final int schemaVersion;
  final PlayerProfile playerProfile;
  final Set<LocationId> unlockedLocations;
  final UnlockSet unlocks;                      // crops, fruits, flowers, animals, recipes, vehicles, attachments, modes
  final Map<String, CropPlot> cropPlots;        // vegetable field plots 'vf_0'..'vf_8'
  final Map<String, FieldRow> fieldRows;        // tractor field rows 'tf_0'..'tf_3'
  final Map<String, OrchardPlant> orchard;
  final Map<String, FlowerBed> flowerBeds;
  final Map<String, FarmAnimal> animals;
  final PondState pond; final Map<String, BeeHive> beehives;
  final Inventory inventory;
  final Map<String, VehicleState> vehicles; final VehicleSession? vehicleSession;
  final ProcessingSession? processingSession;
  final Map<String, MarketOrder> marketOrders; final MarketDayState marketDay;
  final UpgradeState upgrades; final Map<String, String> decorations; // slotId → decorationId
  final MissionProgress missions;              // completed ids, active id, per-objective counters
  final Wallet rewards;                         // coins, stars
  final Set<String> rewardLedger;               // claimed reward keys (idempotency)
  final Set<String> stickers; final Set<ItemId> discoveredItems;
  final TutorialFlags tutorial;
  final Settings settings;
  final SessionState session;                   // mode, lastLocation (not gameplay-critical)
}

class PlayerProfile { final String? name; final AvatarLook look; }
class AvatarLook { final String hat, hair, skinTone, shirt, overalls, boots, accessory; }

class CropPlot {
  final String plotId; final String? cropId; final PlotStage currentStage;
  final int growthStep;                         // within sprout..mature
  final WaterState waterState;                  // dry, wet
  final int weeds;                              // 0..3
  final int plantedAtAction;                    // monotonic action counter (no wall-clock), for ordering only
  final int harvestedQuantity;                  // lifetime stat
  Set<CropAction> get availableActions;         // derived, not stored
}
enum PlotStage { empty, prepared, seeded, watered, sprout, growing, mature, ready, harvested }

class FieldRow { final String rowId; final RowStage stage; final String? cropId; final double progress; }
enum RowStage { grass, ploughed, seeded, watered, growing, ready, harvested }

class OrchardPlant { final String plantId; final String fruitId; final TreeStage stage; final int dryLeaves; final Set<int> ripeFruitSlots; final int pickedThisCycle; }
enum TreeStage { thirsty, watered, blossom, fruiting, picked }

class FlowerBed { final String bedId; final String? flowerId; final FlowerStage stage; }
enum FlowerStage { empty, planted, watered, budding, bloom, cut }

class FarmAnimal {
  final String animalId; final String animalType; final String name;
  final int careStepIndex;                      // index into species.careSequence
  final int stepRepetitionsDone;
  final AnimalMood currentCareState;            // idle, hungry, eating, happy, sleepy, productReady
  final int happiness;                          // 0..100, cosmetic only, never drops below 40
  final String? productType; final int availableProducts;
  final int cyclesCompleted;
}
class AnimalCareTask { final String taskId; final String animalId; final CareAction careAction; final bool completionStatus; } // derived view for UI/missions

class PondState { final int fishFeedHeld; final int fishHappiness; final List<String> pondDecor; }
class BeeHive { final String hiveId; final int honeyFill; /* 0..100 */ final bool ready; }

class Inventory { final Map<ItemId, int> items; }   // absent == 0; invariant: all values >= 1

class FarmProduct { final ItemId productId; final String name; final ItemCategory category; final int quantity; final AssetId assetPath; } // view model = ItemDef + quantity

class ProcessingSession { final String recipeId; final int stepIndex; final int stepRepetitionsDone; final Map<ItemId,int> reserved; }
class ProcessingRecipe = RecipeDef;   // spec alias: recipeId, inputProducts, preparationSteps, outputProduct, outputQuantity

class VehicleState { final String vehicleId; final bool unlocked; final String? attachment; final List<ItemStack> cargo; }
class VehicleSession { final String vehicleId; final VehicleTask task; final String? rowId; final String? routeId; final double progress; final String? orderId; }

class MarketOrder {
  final String orderId; final String customerId;
  final List<ItemId> requestedProducts; final List<int> requiredQuantities; // parallel lists, 1–4 lines
  final Map<ItemId,int> basket;                 // filled so far
  final Reward reward; final OrderStatus status; final bool needsDelivery; final int? levelId;
}
enum OrderStatus { waiting, filling, filled, loaded, delivered, completed }

class MissionProgress { final Set<int> completed; final int? activeLevelId; final Map<int, List<int>> objectiveCounters; }
class Wallet { final int coins; final int stars; }
class Settings { final bool music, sfx, animalSounds, voice, masterMute, haptics; final double musicVolume, sfxVolume; final String language; }
```

## 4. Invariants (enforced in domain, covered by tests)

1. `Inventory.items` values are ≥ 1. Removal of more than is held is rejected atomically.
2. A `PlotStage` only advances along the defined graph (CROP_GROWTH_SPECIFICATION.md). The only backward edge is `harvested → empty`/`prepared`.
3. `rewardLedger` contains each reward key at most once. Granting an existing key is a no-op.
4. `MarketOrder.basket[item] ≤ requiredQuantity(item)`. Items not in the order are never accepted.
5. `ProcessingSession.reserved` items are removed from inventory at session start and either consumed at finish or fully refunded on cancel/restore failure.
6. `FarmAnimal.happiness ≥ 40` always. It is cosmetic and there is no neglect mechanic.
7. Only one `vehicleSession` and one `processingSession` at a time.
8. Every `levelId` in `MissionProgress.completed` refers to a catalog level.

## 5. Serialization

- JSON via hand-written `toJson`/`fromJson`. Enums are serialized by `name`.
- Unknown enum values or ids from older or newer saves are dropped with defaults, never thrown.
- `schemaVersion` starts at 1. See SAVE_GAME_SPECIFICATION.md.

## 6. Implementation notes (Stage 3)

Where the code deliberately differs from the sketches above:

- **Actions are commands, not classes.** The controller runs `FarmCommand = ActionResult Function(FarmServices, FarmState)`, e.g. `dispatch((f, s) => f.crops.water(s, 'vf_0'))`. This avoids ~60 action classes, and the fuzz test drives the same commands.
- **One event class.** `FarmEvent(type, target, id, amount, data)`: `target` is *what* (crop, species, item, order customer…), `id` is *which instance* (plot, animal, slot, order). Objective matching is a table in `ProgressionService.objectiveEvents`.
- **Unlocks are one set of `kind:id` keys** (`crop:carrot`, `location:orchard`, `mode:marketDay`). `unlockedLocations` is derived from it.
- **Extra runtime fields:** `cutBlooms` (blooms waiting to become a bouquet), `shelterCleaning` (broom sweeps per shelter), `trailer` (harvester cargo until unloaded), `ownedDecorations`, `orderCounter`, and `Settings.weeds` (the Free Farm "weeds off" option).
- **Order lines** (`OrderLineDef.want`) are an item id or `colour:<c>`, `category:<fruit|veg|…>` or `size:<small|big>`. This covers colour orders and sorting crates with one model. Each line has its own basket map, and sorting orders place items into a specific line (crate).
- **Delivery orders reuse the order basket as the truck crates.** `VehicleService.loadCargo` calls `MarketOrderService.placeItem`. Leaving mid-drive returns a loaded order to `filled`, so the crates are kept.
- **Content gates** use "the mission the child is on" = highest completed + 1. An upgrade that the active mission asks for is always purchasable.
- **Care sequences** exclude the final "collect" step. A species with a product goes to `productReady` after its last step, and `collectProduct` finishes the cycle. Feeding steps (`feed`, `pourGrain`, `prepareBowl`) emit `animalFed` once per cycle. Ducks always lay 2 eggs; the `collectDuckEggs` level flag was dropped.
- **Decoration id** `garden_gnome_bunny` is `bunny_statue` in code and art.
- Completed orders are removed from `orders`. Their reward key stays in `rewardLedger`, so a repeated `complete` is a no-op.
