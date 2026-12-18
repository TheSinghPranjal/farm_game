import '../core/json.dart';

/// Read-only content definitions loaded from `assets/data/catalog/*.json`
/// (ENTITY_MODELS.md §2).
typedef ItemId = String;

enum ItemCategory { crop, fruit, flower, animalProduct, processed }

enum ItemSize { small, big }

enum ToolId {
  hoe, seedPouch, wateringCan, basket, hand, feedBucket, grassBundle, hayBale, leafyBranch,
  carrotFeed, veggieScraps, waterJug, milkPail, brush, sponge, bubbleWand, broom, shears, ribbon,
  flowerClip, fishFeed, honeyFrame,
}

enum GestureKind { drop, hold, rub, circle, upDown, tap, slideAlong, auto }

enum CareAction { feed, pourGrain, prepareBowl, milk, brush, wash, popBubbles, shear, cleanHome, fillPond, decorate }

enum VehicleTask { plough, seed, water, harvest, transport, deliver }

enum UnlockKind { location, crop, fruit, flower, animal, recipe, vehicle, attachment, upgrade, decoration, mode, sticker }

class Unlock {
  const Unlock(this.kind, this.id);
  factory Unlock.fromJson(Json j) => Unlock(jEnum(UnlockKind.values, j['kind'], UnlockKind.sticker), jStr(j['id']));

  final UnlockKind kind;
  final String id;

  String get key => '${kind.name}:$id';
  Json toJson() => {'kind': kind.name, 'id': id};

  @override
  bool operator ==(Object other) => other is Unlock && other.kind == kind && other.id == id;
  @override
  int get hashCode => Object.hash(kind, id);
  @override
  String toString() => key;
}

class Reward {
  const Reward({this.coins = 0, this.stars = 0, this.stickerId, this.unlocks = const []});
  factory Reward.fromJson(Json j) => Reward(
        coins: jInt(j['coins']),
        stars: jInt(j['stars']),
        stickerId: jStrN(j['stickerId']),
        unlocks: [for (final u in jList(j['unlocks'])) Unlock.fromJson(jMap(u))],
      );

  final int coins;
  final int stars;
  final String? stickerId;
  final List<Unlock> unlocks;

  static const none = Reward();

  Json toJson() => {
        'coins': coins,
        'stars': stars,
        if (stickerId != null) 'stickerId': stickerId,
        if (unlocks.isNotEmpty) 'unlocks': [for (final u in unlocks) u.toJson()],
      };
}

class ItemDef {
  const ItemDef({required this.id, required this.name, required this.category, required this.assetId, this.colors = const {}, this.size = ItemSize.small, required this.sellPrice});
  factory ItemDef.fromJson(Json j) => ItemDef(
        id: jStr(j['id']),
        name: jStr(j['name']),
        category: jEnum(ItemCategory.values, j['category'], ItemCategory.crop),
        assetId: jStr(j['asset']),
        colors: jStrSet(j['colors']),
        size: jEnum(ItemSize.values, j['size'], ItemSize.small),
        sellPrice: jInt(j['price'], 2),
      );

  final ItemId id;
  final String name;
  final ItemCategory category;
  final String assetId;
  final Set<String> colors;
  final ItemSize size;
  final int sellPrice;
}

class CropDef {
  const CropDef({required this.id, required this.harvestItem, required this.growthSteps, required this.harvestQuantity, required this.weeds, required this.growsInField, required this.growsInRows, required this.unlockLevel});
  factory CropDef.fromJson(Json j) {
    final grows = jStrSet(j['growsIn']);
    return CropDef(
      id: jStr(j['id']),
      harvestItem: jStr(j['item'], jStr(j['id'])),
      growthSteps: jInt(j['growthSteps'], 3).clamp(2, 3),
      harvestQuantity: jInt(j['harvestQuantity'], 3),
      weeds: jBool(j['weeds']),
      growsInField: grows.contains('vegetable_field'),
      growsInRows: grows.contains('tractor_field'),
      unlockLevel: jInt(j['unlockLevel'], 1),
    );
  }

  final String id;
  final ItemId harvestItem;
  final int growthSteps;
  final int harvestQuantity;
  final bool weeds;
  final bool growsInField;
  final bool growsInRows;
  final int unlockLevel;
}

class FruitDef {
  const FruitDef({required this.id, required this.form, required this.fruitsPerCycle, required this.dryLeaves, required this.unlockLevel});
  factory FruitDef.fromJson(Json j) => FruitDef(
        id: jStr(j['id']),
        form: jStr(j['form'], 'tree'),
        fruitsPerCycle: jInt(j['fruitsPerCycle'], 4),
        dryLeaves: jBool(j['dryLeaves']),
        unlockLevel: jInt(j['unlockLevel'], 1),
      );

  final String id;
  final String form;
  final int fruitsPerCycle;
  final bool dryLeaves;
  final int unlockLevel;
}

class FlowerDef {
  const FlowerDef({required this.id, required this.unlockLevel});
  factory FlowerDef.fromJson(Json j) => FlowerDef(id: jStr(j['id']), unlockLevel: jInt(j['unlockLevel'], 1));

  final String id;
  final int unlockLevel;
}

class CareStepDef {
  const CareStepDef({required this.action, required this.tool, required this.gesture, required this.reps});
  factory CareStepDef.fromJson(Json j) => CareStepDef(
        action: jEnum(CareAction.values, j['action'], CareAction.feed),
        tool: j['tool'] == null ? null : jEnum(ToolId.values, j['tool'], ToolId.hand),
        gesture: jEnum(GestureKind.values, j['gesture'], GestureKind.drop),
        reps: jInt(j['reps'], 1).clamp(1, 10),
      );

  final CareAction action;

  /// Null for automatic steps (the scene calls `advanceAuto` after the animation).
  final ToolId? tool;
  final GestureKind gesture;
  final int reps;

  bool get isAuto => gesture == GestureKind.auto;
}

class AnimalSpeciesDef {
  const AnimalSpeciesDef({required this.id, required this.name, required this.careSequence, this.productItem, this.productQuantity = 0, this.stickerId, this.firstCycleCoins = 0, required this.unlockLevel, this.shelterId});
  factory AnimalSpeciesDef.fromJson(Json j) => AnimalSpeciesDef(
        id: jStr(j['id']),
        name: jStr(j['name']),
        careSequence: [for (final s in jList(j['care'])) CareStepDef.fromJson(jMap(s))],
        productItem: jStrN(j['product']),
        productQuantity: jInt(j['productQuantity']),
        stickerId: jStrN(j['sticker']),
        firstCycleCoins: jInt(j['firstCycleCoins']),
        unlockLevel: jInt(j['unlockLevel'], 1),
        shelterId: jStrN(j['shelter']),
      );

  final String id;
  final String name;
  final List<CareStepDef> careSequence;
  final ItemId? productItem;
  final int productQuantity;
  final String? stickerId;
  final int firstCycleCoins;
  final int unlockLevel;
  final String? shelterId;
}

class ProcessStepDef {
  const ProcessStepDef({required this.action, required this.gesture, required this.reps});
  factory ProcessStepDef.fromJson(Json j) => ProcessStepDef(
        action: jStr(j['action']),
        gesture: jEnum(GestureKind.values, j['gesture'], GestureKind.tap),
        reps: jInt(j['reps'], 1).clamp(1, 10),
      );

  final String action;
  final GestureKind gesture;
  final int reps;
}

class RecipeDef {
  const RecipeDef({required this.id, required this.station, required this.inputs, required this.output, required this.outputQuantity, required this.steps, required this.unlockLevel});
  factory RecipeDef.fromJson(Json j) => RecipeDef(
        id: jStr(j['id']),
        station: jStr(j['station']),
        inputs: jIntMap(j['inputs']),
        output: jStr(j['output'], jStr(j['id'])),
        outputQuantity: jInt(j['outputQuantity'], 1),
        steps: [for (final s in jList(j['steps'])) ProcessStepDef.fromJson(jMap(s))],
        unlockLevel: jInt(j['unlockLevel'], 1),
      );

  final String id;
  final String station;
  final Map<ItemId, int> inputs;
  final ItemId output;
  final int outputQuantity;
  final List<ProcessStepDef> steps;
  final int unlockLevel;
}

class VehicleDef {
  const VehicleDef({required this.id, required this.tasks, required this.attachments, required this.unlockLevel});
  factory VehicleDef.fromJson(Json j) => VehicleDef(
        id: jStr(j['id']),
        tasks: {for (final t in jStrList(j['tasks'])) jEnum(VehicleTask.values, t, VehicleTask.transport)},
        attachments: jStrSet(j['attachments']),
        unlockLevel: jInt(j['unlockLevel'], 1),
      );

  final String id;
  final Set<VehicleTask> tasks;
  final Set<String> attachments;
  final int unlockLevel;
}

/// Which attachment a task needs (null = built in).
const taskAttachment = <VehicleTask, String?>{
  VehicleTask.plough: 'plough',
  VehicleTask.seed: 'seeder',
  VehicleTask.transport: 'trailer',
  VehicleTask.water: null,
  VehicleTask.harvest: null,
  VehicleTask.deliver: null,
};

class LocationDef {
  const LocationDef({required this.id, required this.unlockLevel, required this.x, required this.y});
  factory LocationDef.fromJson(Json j) => LocationDef(id: jStr(j['id']), unlockLevel: jInt(j['unlockLevel']), x: jDouble(j['x']), y: jDouble(j['y']));

  final String id;
  final int unlockLevel;
  final double x, y;
}

class UpgradeDef {
  const UpgradeDef({required this.id, required this.location, required this.coinCost, required this.starsRequired, required this.availableFrom, required this.effects, required this.visualState});
  factory UpgradeDef.fromJson(Json j) => UpgradeDef(
        id: jStr(j['id']),
        location: jStr(j['location']),
        coinCost: jInt(j['coins']),
        starsRequired: jInt(j['stars']),
        availableFrom: jInt(j['availableFrom'], 1),
        effects: jMap(j['effects']),
        visualState: jStr(j['visualState']),
      );

  final String id;
  final String location;
  final int coinCost;
  final int starsRequired;
  final int availableFrom;

  /// Data-driven effects: vegetablePlots, fieldRows, flowerBeds, beeBeds,
  /// hives, extraOrchardPlants, plotYieldBonus, fruitBonus, marketSpots.
  final Json effects;
  final String visualState;

  /// Free upgrades are only granted by missions.
  bool get grantOnly => coinCost == 0 && starsRequired == 0;
}

class DecorationDef {
  const DecorationDef({required this.id, required this.coinCost, required this.unlockLevel, required this.tags});
  factory DecorationDef.fromJson(Json j) => DecorationDef(id: jStr(j['id']), coinCost: jInt(j['coins']), unlockLevel: jInt(j['unlockLevel'], 1), tags: jStrSet(j['tags']));

  final String id;
  final int coinCost;
  final int unlockLevel;
  final Set<String> tags;
}

class DecorationSlotDef {
  const DecorationSlotDef({required this.id, required this.tag, required this.x, required this.y});
  factory DecorationSlotDef.fromJson(Json j) => DecorationSlotDef(id: jStr(j['id']), tag: jStr(j['tag']), x: jDouble(j['x']), y: jDouble(j['y']));

  final String id;
  final String tag;
  final double x, y;
}

class CustomerDef {
  const CustomerDef({required this.id, required this.name, required this.favourites});
  factory CustomerDef.fromJson(Json j) => CustomerDef(id: jStr(j['id']), name: jStr(j['name']), favourites: jStrList(j['favourites']));

  final String id;
  final String name;
  final List<ItemId> favourites;
}

// ------------------------------------------------------------- missions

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

class ObjectiveDef {
  const ObjectiveDef(this.type, {this.targetId, this.count = 1, this.distinct = false});
  factory ObjectiveDef.fromJson(Json j) => ObjectiveDef(
        jEnum(ObjectiveType.values, j['type'], ObjectiveType.haveItems),
        targetId: jStrN(j['targetId']),
        count: jInt(j['count'], 1).clamp(1, 99),
        distinct: jBool(j['distinct']),
      );

  final ObjectiveType type;

  /// Optional filter. For `careAction` it is `<action>[@<animal|shelter>]` or
  /// `fullCycle`; for orders it is unused (orders come from the level).
  final String? targetId;
  final int count;

  /// Count distinct targets instead of occurrences.
  final bool distinct;
}

/// One line of an order (or a crate in a sorting order). [want] is an item
/// id, `colour:<c>`, `category:<cat>` or `size:<small|big>`.
class OrderLineDef {
  const OrderLineDef(this.want, this.quantity);
  factory OrderLineDef.fromJson(Json j) => OrderLineDef(jStr(j['want']), jInt(j['qty'], 1).clamp(1, 9));

  final String want;
  final int quantity;

  Json toJson() => {'want': want, 'qty': quantity};
}

class ScriptedOrderDef {
  const ScriptedOrderDef({required this.customerId, required this.lines, this.delivery = false, this.sorting = false});
  factory ScriptedOrderDef.fromJson(Json j) => ScriptedOrderDef(
        customerId: jStr(j['customer'], 'little_panda'),
        lines: [for (final l in jList(j['lines'])) OrderLineDef.fromJson(jMap(l))],
        delivery: jBool(j['delivery']),
        sorting: jBool(j['sorting']),
      );

  final String customerId;
  final List<OrderLineDef> lines;
  final bool delivery;
  final bool sorting;
}

class TutorialStep {
  const TutorialStep({required this.voice, required this.pointer, this.until});
  factory TutorialStep.fromJson(Json j) => TutorialStep(voice: jStr(j['voice']), pointer: jStr(j['pointer']), until: j['until'] == null ? null : jEnum(ObjectiveType.values, j['until'], ObjectiveType.haveItems));

  final String voice;
  final String pointer;
  final ObjectiveType? until;
}

class FarmLevel {
  const FarmLevel({
    required this.levelId,
    required this.title,
    required this.chapter,
    required this.location,
    required this.objectives,
    this.reward = Reward.none,
    this.afterLevel,
    this.unlocksOnStart = const [],
    this.grantOnStart = const {},
    this.orders = const [],
    this.tutorial = const [],
    this.availableActivities = const [],
  });

  factory FarmLevel.fromJson(Json j) => FarmLevel(
        levelId: jInt(j['levelId']),
        title: jStr(j['title']),
        chapter: jInt(j['chapter'], 1),
        location: jStr(j['location']),
        objectives: [for (final o in jList(j['objectives'])) ObjectiveDef.fromJson(jMap(o))],
        reward: Reward.fromJson(jMap(j['reward'])),
        afterLevel: jMap(j['unlockConditions'])['afterLevel'] == null ? null : jInt(jMap(j['unlockConditions'])['afterLevel']),
        unlocksOnStart: [for (final u in jList(j['unlocksOnStart'])) Unlock.fromJson(jMap(u))],
        grantOnStart: jIntMap(j['grantOnStart']),
        orders: [for (final o in jList(j['orders'])) ScriptedOrderDef.fromJson(jMap(o))],
        tutorial: [for (final t in jList(j['tutorial'])) TutorialStep.fromJson(jMap(t))],
        availableActivities: jStrList(j['availableActivities']),
      );

  final int levelId;
  final String title;
  final int chapter;
  final String location;
  final List<ObjectiveDef> objectives;
  final Reward reward;
  final int? afterLevel;
  final List<Unlock> unlocksOnStart;

  /// Safety net: inventory is topped up to these quantities on start.
  final Map<ItemId, int> grantOnStart;
  final List<ScriptedOrderDef> orders;
  final List<TutorialStep> tutorial;
  final List<String> availableActivities;
}
