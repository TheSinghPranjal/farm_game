import 'package:collection/collection.dart';

import '../catalog/definitions.dart';
import '../core/json.dart';

/// Runtime state (ENTITY_MODELS.md §3). Every class is immutable with
/// `copyWith`, value equality and lenient JSON round-tripping. Collections
/// are never mutated in place — services copy on write.
const _eq = DeepCollectionEquality();
const _keep = Object();

mixin JsonValue {
  Json toJson();

  @override
  bool operator ==(Object other) => other.runtimeType == runtimeType && _eq.equals(toJson(), (other as JsonValue).toJson());

  @override
  int get hashCode => _eq.hash(toJson());

  @override
  String toString() => '$runtimeType${toJson()}';
}

enum PlotStage { empty, prepared, seeded, watered, sprout, growing, mature, ready, harvested }

enum RowStage { grass, ploughed, seeded, watered, growing, ready, harvested }

enum TreeStage { thirsty, watered, blossom, fruiting, picked }

enum FlowerStage { empty, planted, watered, budding, bloom, cut }

enum AnimalMood { idle, hungry, eating, caring, productReady, happy }

enum OrderStatus { waiting, filling, filled, loaded, delivered, completed }

enum GameMode { story, freeFarm, marketDay, animals, tractor }

class CropPlot with JsonValue {
  const CropPlot({required this.plotId, this.cropId, this.stage = PlotStage.empty, this.growthStep = 0, this.prepareRubs = 0, this.weeds = 0, this.plantedAt = 0, this.harvestedTotal = 0});
  factory CropPlot.fromJson(Json j) => CropPlot(
        plotId: jStr(j['plotId']),
        cropId: jStrN(j['cropId']),
        stage: jEnum(PlotStage.values, j['stage'], PlotStage.empty),
        growthStep: jInt(j['growthStep']),
        prepareRubs: jInt(j['prepareRubs']),
        weeds: jInt(j['weeds']).clamp(0, 3),
        plantedAt: jInt(j['plantedAt']),
        harvestedTotal: jInt(j['harvestedTotal']),
      );

  final String plotId;
  final String? cropId;
  final PlotStage stage;
  final int growthStep;
  final int prepareRubs;
  final int weeds;

  /// Monotonic action counter at planting (ordering only, never wall-clock).
  final int plantedAt;
  final int harvestedTotal;

  bool get isWet => stage.index >= PlotStage.watered.index && stage.index <= PlotStage.ready.index;

  CropPlot copyWith({Object? cropId = _keep, PlotStage? stage, int? growthStep, int? prepareRubs, int? weeds, int? plantedAt, int? harvestedTotal}) => CropPlot(
        plotId: plotId,
        cropId: identical(cropId, _keep) ? this.cropId : cropId as String?,
        stage: stage ?? this.stage,
        growthStep: growthStep ?? this.growthStep,
        prepareRubs: prepareRubs ?? this.prepareRubs,
        weeds: weeds ?? this.weeds,
        plantedAt: plantedAt ?? this.plantedAt,
        harvestedTotal: harvestedTotal ?? this.harvestedTotal,
      );

  @override
  Json toJson() => {'plotId': plotId, 'cropId': cropId, 'stage': stage.name, 'growthStep': growthStep, 'prepareRubs': prepareRubs, 'weeds': weeds, 'plantedAt': plantedAt, 'harvestedTotal': harvestedTotal};
}

class FieldRow with JsonValue {
  const FieldRow({required this.rowId, this.stage = RowStage.grass, this.cropId});
  factory FieldRow.fromJson(Json j) => FieldRow(rowId: jStr(j['rowId']), stage: jEnum(RowStage.values, j['stage'], RowStage.grass), cropId: jStrN(j['cropId']));

  final String rowId;
  final RowStage stage;
  final String? cropId;

  FieldRow copyWith({RowStage? stage, Object? cropId = _keep}) =>
      FieldRow(rowId: rowId, stage: stage ?? this.stage, cropId: identical(cropId, _keep) ? this.cropId : cropId as String?);

  @override
  Json toJson() => {'rowId': rowId, 'stage': stage.name, 'cropId': cropId};
}

class OrchardPlant with JsonValue {
  const OrchardPlant({required this.plantId, required this.fruitId, this.stage = TreeStage.thirsty, this.dryLeaves = 0, this.ripeSlots = const {}, this.cycles = 0});
  factory OrchardPlant.fromJson(Json j) => OrchardPlant(
        plantId: jStr(j['plantId']),
        fruitId: jStr(j['fruitId']),
        stage: jEnum(TreeStage.values, j['stage'], TreeStage.thirsty),
        dryLeaves: jInt(j['dryLeaves']).clamp(0, 3),
        ripeSlots: {for (final s in jList(j['ripeSlots'])) jInt(s)},
        cycles: jInt(j['cycles']),
      );

  final String plantId;
  final String fruitId;
  final TreeStage stage;
  final int dryLeaves;
  final Set<int> ripeSlots;
  final int cycles;

  OrchardPlant copyWith({TreeStage? stage, int? dryLeaves, Set<int>? ripeSlots, int? cycles}) => OrchardPlant(
        plantId: plantId,
        fruitId: fruitId,
        stage: stage ?? this.stage,
        dryLeaves: dryLeaves ?? this.dryLeaves,
        ripeSlots: ripeSlots ?? this.ripeSlots,
        cycles: cycles ?? this.cycles,
      );

  @override
  Json toJson() => {'plantId': plantId, 'fruitId': fruitId, 'stage': stage.name, 'dryLeaves': dryLeaves, 'ripeSlots': ripeSlots.toList()..sort(), 'cycles': cycles};
}

class FlowerBed with JsonValue {
  const FlowerBed({required this.bedId, this.flowerId, this.stage = FlowerStage.empty});
  factory FlowerBed.fromJson(Json j) => FlowerBed(bedId: jStr(j['bedId']), flowerId: jStrN(j['flowerId']), stage: jEnum(FlowerStage.values, j['stage'], FlowerStage.empty));

  final String bedId;
  final String? flowerId;
  final FlowerStage stage;

  /// Bee-garden beds are prefixed `bee_`.
  bool get isBeeBed => bedId.startsWith('bee_');

  FlowerBed copyWith({Object? flowerId = _keep, FlowerStage? stage}) =>
      FlowerBed(bedId: bedId, flowerId: identical(flowerId, _keep) ? this.flowerId : flowerId as String?, stage: stage ?? this.stage);

  @override
  Json toJson() => {'bedId': bedId, 'flowerId': flowerId, 'stage': stage.name};
}

class FarmAnimal with JsonValue {
  const FarmAnimal({required this.animalId, required this.species, required this.name, this.step = 0, this.reps = 0, this.mood = AnimalMood.hungry, this.happiness = 60, this.productsWaiting = 0, this.cycles = 0, this.decoration});
  factory FarmAnimal.fromJson(Json j) => FarmAnimal(
        animalId: jStr(j['animalId']),
        species: jStr(j['species']),
        name: jStr(j['name']),
        step: jInt(j['step']),
        reps: jInt(j['reps']),
        mood: jEnum(AnimalMood.values, j['mood'], AnimalMood.hungry),
        happiness: jInt(j['happiness'], 60).clamp(minHappiness, 100),
        productsWaiting: jInt(j['productsWaiting']),
        cycles: jInt(j['cycles']),
        decoration: jStrN(j['decoration']),
      );

  static const minHappiness = 40;

  final String animalId;
  final String species;
  final String name;

  /// Index into the species care sequence.
  final int step;

  /// Repetitions done within [step].
  final int reps;
  final AnimalMood mood;

  /// Cosmetic 40..100; never decays.
  final int happiness;
  final int productsWaiting;
  final int cycles;

  /// Horse mane decoration (`ribbon` / `flowerClip`).
  final String? decoration;

  FarmAnimal copyWith({int? step, int? reps, AnimalMood? mood, int? happiness, int? productsWaiting, int? cycles, Object? decoration = _keep}) => FarmAnimal(
        animalId: animalId,
        species: species,
        name: name,
        step: step ?? this.step,
        reps: reps ?? this.reps,
        mood: mood ?? this.mood,
        happiness: (happiness ?? this.happiness).clamp(minHappiness, 100),
        productsWaiting: productsWaiting ?? this.productsWaiting,
        cycles: cycles ?? this.cycles,
        decoration: identical(decoration, _keep) ? this.decoration : decoration as String?,
      );

  @override
  Json toJson() => {'animalId': animalId, 'species': species, 'name': name, 'step': step, 'reps': reps, 'mood': mood.name, 'happiness': happiness, 'productsWaiting': productsWaiting, 'cycles': cycles, 'decoration': decoration};
}

class PondState with JsonValue {
  const PondState({this.fishFeedHeld = 0, this.fishHappiness = 60, this.timesFed = 0});
  factory PondState.fromJson(Json j) => PondState(fishFeedHeld: jInt(j['fishFeedHeld']).clamp(0, maxFeed), fishHappiness: jInt(j['fishHappiness'], 60).clamp(40, 100), timesFed: jInt(j['timesFed']));

  static const maxFeed = 3;

  final int fishFeedHeld;
  final int fishHappiness;
  final int timesFed;

  PondState copyWith({int? fishFeedHeld, int? fishHappiness, int? timesFed}) =>
      PondState(fishFeedHeld: fishFeedHeld ?? this.fishFeedHeld, fishHappiness: fishHappiness ?? this.fishHappiness, timesFed: timesFed ?? this.timesFed);

  @override
  Json toJson() => {'fishFeedHeld': fishFeedHeld, 'fishHappiness': fishHappiness, 'timesFed': timesFed};
}

class BeeHive with JsonValue {
  const BeeHive({required this.hiveId, this.fill = 0});
  factory BeeHive.fromJson(Json j) => BeeHive(hiveId: jStr(j['hiveId']), fill: jInt(j['fill']).clamp(0, 100));

  final String hiveId;
  final int fill;

  bool get ready => fill >= 100;

  BeeHive copyWith({int? fill}) => BeeHive(hiveId: hiveId, fill: (fill ?? this.fill).clamp(0, 100));

  @override
  Json toJson() => {'hiveId': hiveId, 'fill': fill};
}

class VehicleState with JsonValue {
  const VehicleState({required this.vehicleId, this.attachment});
  factory VehicleState.fromJson(Json j) => VehicleState(vehicleId: jStr(j['vehicleId']), attachment: jStrN(j['attachment']));

  final String vehicleId;
  final String? attachment;

  VehicleState copyWith({Object? attachment = _keep}) => VehicleState(vehicleId: vehicleId, attachment: identical(attachment, _keep) ? this.attachment : attachment as String?);

  @override
  Json toJson() => {'vehicleId': vehicleId, 'attachment': attachment};
}

class VehicleSession with JsonValue {
  const VehicleSession({required this.vehicleId, this.task, this.rowId, this.routeId, this.cropId, this.orderId, this.progress = 0});
  factory VehicleSession.fromJson(Json j) => VehicleSession(
        vehicleId: jStr(j['vehicleId']),
        task: j['task'] == null ? null : jEnum(VehicleTask.values, j['task'], VehicleTask.transport),
        rowId: jStrN(j['rowId']),
        routeId: jStrN(j['routeId']),
        cropId: jStrN(j['cropId']),
        orderId: jStrN(j['orderId']),
        progress: jDouble(j['progress']).clamp(0, 1),
      );

  final String vehicleId;
  final VehicleTask? task;
  final String? rowId;
  final String? routeId;
  final String? cropId;
  final String? orderId;
  final double progress;

  bool get driving => task != null;

  VehicleSession copyWith({Object? task = _keep, Object? rowId = _keep, Object? routeId = _keep, Object? cropId = _keep, Object? orderId = _keep, double? progress}) => VehicleSession(
        vehicleId: vehicleId,
        task: identical(task, _keep) ? this.task : task as VehicleTask?,
        rowId: identical(rowId, _keep) ? this.rowId : rowId as String?,
        routeId: identical(routeId, _keep) ? this.routeId : routeId as String?,
        cropId: identical(cropId, _keep) ? this.cropId : cropId as String?,
        orderId: identical(orderId, _keep) ? this.orderId : orderId as String?,
        progress: progress ?? this.progress,
      );

  @override
  Json toJson() => {'vehicleId': vehicleId, 'task': task?.name, 'rowId': rowId, 'routeId': routeId, 'cropId': cropId, 'orderId': orderId, 'progress': progress};
}

class ProcessingSession with JsonValue {
  const ProcessingSession({required this.recipeId, this.stepIndex = 0, this.reps = 0, this.reserved = const {}});
  factory ProcessingSession.fromJson(Json j) =>
      ProcessingSession(recipeId: jStr(j['recipeId']), stepIndex: jInt(j['stepIndex']), reps: jInt(j['reps']), reserved: jIntMap(j['reserved']));

  final String recipeId;
  final int stepIndex;
  final int reps;

  /// Ingredients removed from inventory at start; consumed at finish or refunded.
  final Map<ItemId, int> reserved;

  ProcessingSession copyWith({int? stepIndex, int? reps}) => ProcessingSession(recipeId: recipeId, stepIndex: stepIndex ?? this.stepIndex, reps: reps ?? this.reps, reserved: reserved);

  @override
  Json toJson() => {'recipeId': recipeId, 'stepIndex': stepIndex, 'reps': reps, 'reserved': reserved};
}

class MarketOrder with JsonValue {
  const MarketOrder({required this.orderId, required this.customerId, required this.lines, required this.basket, this.reward = Reward.none, this.status = OrderStatus.waiting, this.delivery = false, this.sorting = false, this.levelId});
  factory MarketOrder.fromJson(Json j) {
    final lines = [for (final l in jList(j['lines'])) OrderLineDef.fromJson(jMap(l))];
    final basket = [for (final b in jList(j['basket'])) jIntMap(b)];
    return MarketOrder(
      orderId: jStr(j['orderId']),
      customerId: jStr(j['customerId']),
      lines: lines,
      basket: [for (var i = 0; i < lines.length; i++) i < basket.length ? basket[i] : const <String, int>{}],
      reward: Reward.fromJson(jMap(j['reward'])),
      status: jEnum(OrderStatus.values, j['status'], OrderStatus.waiting),
      delivery: jBool(j['delivery']),
      sorting: jBool(j['sorting']),
      levelId: j['levelId'] == null ? null : jInt(j['levelId']),
    );
  }

  final String orderId;
  final String customerId;
  final List<OrderLineDef> lines;

  /// Per line: item → quantity placed.
  final List<Map<ItemId, int>> basket;
  final Reward reward;
  final OrderStatus status;
  final bool delivery;
  final bool sorting;

  /// Scripted orders belong to a mission (paid by the mission reward).
  final int? levelId;

  int filledOf(int line) => basket[line].values.fold(0, (a, b) => a + b);
  bool lineFull(int line) => filledOf(line) >= lines[line].quantity;
  bool get isFilled => [for (var i = 0; i < lines.length; i++) lineFull(i)].every((x) => x);
  bool get isOpen => status != OrderStatus.completed;

  /// Everything in the basket, summed across lines.
  Map<ItemId, int> get basketTotals {
    final m = <ItemId, int>{};
    for (final line in basket) {
      line.forEach((k, v) => m[k] = (m[k] ?? 0) + v);
    }
    return m;
  }

  MarketOrder copyWith({List<Map<ItemId, int>>? basket, OrderStatus? status, Reward? reward}) => MarketOrder(
        orderId: orderId,
        customerId: customerId,
        lines: lines,
        basket: basket ?? this.basket,
        reward: reward ?? this.reward,
        status: status ?? this.status,
        delivery: delivery,
        sorting: sorting,
        levelId: levelId,
      );

  @override
  Json toJson() => {
        'orderId': orderId,
        'customerId': customerId,
        'lines': [for (final l in lines) l.toJson()],
        'basket': basket,
        'reward': reward.toJson(),
        'status': status.name,
        'delivery': delivery,
        'sorting': sorting,
        'levelId': levelId,
      };
}

class MarketDayState with JsonValue {
  const MarketDayState({this.counter = 0, this.sessionCoins = 0});
  factory MarketDayState.fromJson(Json j) => MarketDayState(counter: jInt(j['counter']), sessionCoins: jInt(j['sessionCoins']));

  static const coinCap = 200;

  /// Seed for deterministic order generation; increments per generated order.
  final int counter;
  final int sessionCoins;

  MarketDayState copyWith({int? counter, int? sessionCoins}) => MarketDayState(counter: counter ?? this.counter, sessionCoins: sessionCoins ?? this.sessionCoins);

  @override
  Json toJson() => {'counter': counter, 'sessionCoins': sessionCoins};
}

class ObjectiveProgress with JsonValue {
  const ObjectiveProgress({this.count = 0, this.seen = const {}});
  factory ObjectiveProgress.fromJson(Json j) => ObjectiveProgress(count: jInt(j['count']), seen: jStrSet(j['seen']));

  final int count;
  final Set<String> seen;

  @override
  Json toJson() => {'count': count, 'seen': sortedList(seen)};
}

class MissionProgress with JsonValue {
  const MissionProgress({this.completed = const {}, this.active, this.objectives = const []});
  factory MissionProgress.fromJson(Json j) => MissionProgress(
        completed: {for (final c in jList(j['completed'])) jInt(c)},
        active: j['active'] == null ? null : jInt(j['active']),
        objectives: [for (final o in jList(j['objectives'])) ObjectiveProgress.fromJson(jMap(o))],
      );

  final Set<int> completed;
  final int? active;
  final List<ObjectiveProgress> objectives;

  /// Highest completed mission (0 for a new game) — content gates use it.
  int get highestCompleted => completed.isEmpty ? 0 : completed.reduce((a, b) => a > b ? a : b);

  MissionProgress copyWith({Set<int>? completed, Object? active = _keep, List<ObjectiveProgress>? objectives}) => MissionProgress(
        completed: completed ?? this.completed,
        active: identical(active, _keep) ? this.active : active as int?,
        objectives: objectives ?? this.objectives,
      );

  @override
  Json toJson() => {'completed': completed.toList()..sort(), 'active': active, 'objectives': [for (final o in objectives) o.toJson()]};
}

class Wallet with JsonValue {
  const Wallet({this.coins = 0, this.stars = 0});
  factory Wallet.fromJson(Json j) => Wallet(coins: jInt(j['coins']).clamp(0, 1 << 30), stars: jInt(j['stars']).clamp(0, 1 << 30));

  final int coins;
  final int stars;

  Wallet copyWith({int? coins, int? stars}) => Wallet(coins: coins ?? this.coins, stars: stars ?? this.stars);

  @override
  Json toJson() => {'coins': coins, 'stars': stars};
}

class Settings with JsonValue {
  const Settings({this.music = true, this.sfx = true, this.animalSounds = true, this.voice = true, this.masterMute = false, this.haptics = true, this.musicVolume = 0.6, this.sfxVolume = 0.9, this.weeds = true});
  factory Settings.fromJson(Json j) => Settings(
        music: jBool(j['music'], true),
        sfx: jBool(j['sfx'], true),
        animalSounds: jBool(j['animalSounds'], true),
        voice: jBool(j['voice'], true),
        masterMute: jBool(j['masterMute']),
        haptics: jBool(j['haptics'], true),
        musicVolume: jDouble(j['musicVolume'], 0.6).clamp(0, 1),
        sfxVolume: jDouble(j['sfxVolume'], 0.9).clamp(0, 1),
        weeds: jBool(j['weeds'], true),
      );

  final bool music, sfx, animalSounds, voice, masterMute, haptics;
  final double musicVolume, sfxVolume;

  /// Free Farm "weeds off" option.
  final bool weeds;

  Settings copyWith({bool? music, bool? sfx, bool? animalSounds, bool? voice, bool? masterMute, bool? haptics, double? musicVolume, double? sfxVolume, bool? weeds}) => Settings(
        music: music ?? this.music,
        sfx: sfx ?? this.sfx,
        animalSounds: animalSounds ?? this.animalSounds,
        voice: voice ?? this.voice,
        masterMute: masterMute ?? this.masterMute,
        haptics: haptics ?? this.haptics,
        musicVolume: musicVolume ?? this.musicVolume,
        sfxVolume: sfxVolume ?? this.sfxVolume,
        weeds: weeds ?? this.weeds,
      );

  @override
  Json toJson() => {'music': music, 'sfx': sfx, 'animalSounds': animalSounds, 'voice': voice, 'masterMute': masterMute, 'haptics': haptics, 'musicVolume': musicVolume, 'sfxVolume': sfxVolume, 'weeds': weeds};
}

/// Avatar choices; values are option ids from `AvatarOptions` (art library).
class AvatarLook with JsonValue {
  const AvatarLook({this.skin = 'skin3', this.hair = 'short', this.hairColor = 'brown', this.hat = 'straw', this.shirt = 'check', this.shirtColor = 'red', this.overalls = 'blue', this.boots = 'brown', this.accessory = 'none'});
  factory AvatarLook.fromJson(Json j) {
    const d = AvatarLook();
    return AvatarLook(
      skin: jStr(j['skin'], d.skin),
      hair: jStr(j['hair'], d.hair),
      hairColor: jStr(j['hairColor'], d.hairColor),
      hat: jStr(j['hat'], d.hat),
      shirt: jStr(j['shirt'], d.shirt),
      shirtColor: jStr(j['shirtColor'], d.shirtColor),
      overalls: jStr(j['overalls'], d.overalls),
      boots: jStr(j['boots'], d.boots),
      accessory: jStr(j['accessory'], d.accessory),
    );
  }

  final String skin, hair, hairColor, hat, shirt, shirtColor, overalls, boots, accessory;

  @override
  Json toJson() => {'skin': skin, 'hair': hair, 'hairColor': hairColor, 'hat': hat, 'shirt': shirt, 'shirtColor': shirtColor, 'overalls': overalls, 'boots': boots, 'accessory': accessory};
}

class SessionState with JsonValue {
  const SessionState({this.mode = GameMode.story, this.lastLocation = 'farmhouse'});
  factory SessionState.fromJson(Json j) => SessionState(mode: jEnum(GameMode.values, j['mode'], GameMode.story), lastLocation: jStr(j['lastLocation'], 'farmhouse'));

  final GameMode mode;
  final String lastLocation;

  SessionState copyWith({GameMode? mode, String? lastLocation}) => SessionState(mode: mode ?? this.mode, lastLocation: lastLocation ?? this.lastLocation);

  @override
  Json toJson() => {'mode': mode.name, 'lastLocation': lastLocation};
}

/// The whole game: one immutable value.
class FarmState with JsonValue {
  const FarmState({
    this.schemaVersion = currentSchemaVersion,
    this.actionCounter = 0,
    this.playerName,
    this.look = const AvatarLook(),
    this.unlocks = const {},
    this.cropPlots = const {},
    this.fieldRows = const {},
    this.orchard = const {},
    this.flowerBeds = const {},
    this.cutBlooms = 0,
    this.animals = const {},
    this.shelterCleaning = const {},
    this.pond = const PondState(),
    this.hives = const {},
    this.inventory = const {},
    this.trailer = const {},
    this.vehicles = const {},
    this.vehicleSession,
    this.processing,
    this.orders = const {},
    this.orderCounter = 0,
    this.marketDay = const MarketDayState(),
    this.upgrades = const {},
    this.decorations = const {},
    this.ownedDecorations = const {},
    this.missions = const MissionProgress(),
    this.wallet = const Wallet(),
    this.rewardLedger = const {},
    this.stickers = const {},
    this.discovered = const {},
    this.tutorial = const {},
    this.settings = const Settings(),
    this.session = const SessionState(),
  });

  static const currentSchemaVersion = 1;

  factory FarmState.fromJson(Json j) => FarmState(
        schemaVersion: jInt(j['schemaVersion'], currentSchemaVersion),
        actionCounter: jInt(j['actionCounter']),
        playerName: jStrN(j['playerName']),
        look: AvatarLook.fromJson(jMap(j['look'])),
        unlocks: jStrSet(j['unlocks']),
        cropPlots: jObjMap(j['cropPlots'], CropPlot.fromJson),
        fieldRows: jObjMap(j['fieldRows'], FieldRow.fromJson),
        orchard: jObjMap(j['orchard'], OrchardPlant.fromJson),
        flowerBeds: jObjMap(j['flowerBeds'], FlowerBed.fromJson),
        cutBlooms: jInt(j['cutBlooms']),
        animals: jObjMap(j['animals'], FarmAnimal.fromJson),
        shelterCleaning: jIntMap(j['shelterCleaning']),
        pond: PondState.fromJson(jMap(j['pond'])),
        hives: jObjMap(j['hives'], BeeHive.fromJson),
        inventory: {for (final e in jIntMap(j['inventory']).entries) if (e.value > 0) e.key: e.value},
        trailer: {for (final e in jIntMap(j['trailer']).entries) if (e.value > 0) e.key: e.value},
        vehicles: jObjMap(j['vehicles'], VehicleState.fromJson),
        vehicleSession: j['vehicleSession'] is Map ? VehicleSession.fromJson(jMap(j['vehicleSession'])) : null,
        processing: j['processing'] is Map ? ProcessingSession.fromJson(jMap(j['processing'])) : null,
        orders: jObjMap(j['orders'], MarketOrder.fromJson),
        orderCounter: jInt(j['orderCounter']),
        marketDay: MarketDayState.fromJson(jMap(j['marketDay'])),
        upgrades: jStrSet(j['upgrades']),
        decorations: {for (final e in jMap(j['decorations']).entries) if (e.value is String) e.key: e.value as String},
        ownedDecorations: jStrSet(j['ownedDecorations']),
        missions: MissionProgress.fromJson(jMap(j['missions'])),
        wallet: Wallet.fromJson(jMap(j['wallet'])),
        rewardLedger: jStrSet(j['rewardLedger']),
        stickers: jStrSet(j['stickers']),
        discovered: jStrSet(j['discovered']),
        tutorial: jStrSet(j['tutorial']),
        settings: Settings.fromJson(jMap(j['settings'])),
        session: SessionState.fromJson(jMap(j['session'])),
      );

  final int schemaVersion;

  /// Monotonic count of successful actions (deterministic seeds, ordering).
  final int actionCounter;
  final String? playerName;
  final AvatarLook look;

  /// Unlocked content as `kind:id` keys, e.g. `crop:carrot`, `location:orchard`.
  final Set<String> unlocks;
  final Map<String, CropPlot> cropPlots;
  final Map<String, FieldRow> fieldRows;
  final Map<String, OrchardPlant> orchard;
  final Map<String, FlowerBed> flowerBeds;

  /// Cut blooms waiting to be tied into a bouquet (3 → 1 bouquet).
  final int cutBlooms;
  final Map<String, FarmAnimal> animals;

  /// Shelter id → broom sweeps done in the current clean.
  final Map<String, int> shelterCleaning;
  final PondState pond;
  final Map<String, BeeHive> hives;

  /// Item → quantity; invariant: every value ≥ 1.
  final Map<ItemId, int> inventory;

  /// Harvester trailer cargo, unloaded into inventory at the barn.
  final Map<ItemId, int> trailer;
  final Map<String, VehicleState> vehicles;
  final VehicleSession? vehicleSession;
  final ProcessingSession? processing;
  final Map<String, MarketOrder> orders;
  final int orderCounter;
  final MarketDayState marketDay;

  /// Built upgrade ids.
  final Set<String> upgrades;

  /// Slot id → decoration id.
  final Map<String, String> decorations;
  final Set<String> ownedDecorations;
  final MissionProgress missions;
  final Wallet wallet;

  /// Claimed reward keys — each granted at most once.
  final Set<String> rewardLedger;
  final Set<String> stickers;
  final Set<ItemId> discovered;
  final Set<String> tutorial;
  final Settings settings;
  final SessionState session;

  bool isUnlocked(UnlockKind kind, String id) => unlocks.contains('${kind.name}:$id');
  int qty(ItemId id) => inventory[id] ?? 0;

  FarmState copyWith({
    int? schemaVersion,
    int? actionCounter,
    Object? playerName = _keep,
    AvatarLook? look,
    Set<String>? unlocks,
    Map<String, CropPlot>? cropPlots,
    Map<String, FieldRow>? fieldRows,
    Map<String, OrchardPlant>? orchard,
    Map<String, FlowerBed>? flowerBeds,
    int? cutBlooms,
    Map<String, FarmAnimal>? animals,
    Map<String, int>? shelterCleaning,
    PondState? pond,
    Map<String, BeeHive>? hives,
    Map<ItemId, int>? inventory,
    Map<ItemId, int>? trailer,
    Map<String, VehicleState>? vehicles,
    Object? vehicleSession = _keep,
    Object? processing = _keep,
    Map<String, MarketOrder>? orders,
    int? orderCounter,
    MarketDayState? marketDay,
    Set<String>? upgrades,
    Map<String, String>? decorations,
    Set<String>? ownedDecorations,
    MissionProgress? missions,
    Wallet? wallet,
    Set<String>? rewardLedger,
    Set<String>? stickers,
    Set<ItemId>? discovered,
    Set<String>? tutorial,
    Settings? settings,
    SessionState? session,
  }) =>
      FarmState(
        schemaVersion: schemaVersion ?? this.schemaVersion,
        actionCounter: actionCounter ?? this.actionCounter,
        playerName: identical(playerName, _keep) ? this.playerName : playerName as String?,
        look: look ?? this.look,
        unlocks: unlocks ?? this.unlocks,
        cropPlots: cropPlots ?? this.cropPlots,
        fieldRows: fieldRows ?? this.fieldRows,
        orchard: orchard ?? this.orchard,
        flowerBeds: flowerBeds ?? this.flowerBeds,
        cutBlooms: cutBlooms ?? this.cutBlooms,
        animals: animals ?? this.animals,
        shelterCleaning: shelterCleaning ?? this.shelterCleaning,
        pond: pond ?? this.pond,
        hives: hives ?? this.hives,
        inventory: inventory ?? this.inventory,
        trailer: trailer ?? this.trailer,
        vehicles: vehicles ?? this.vehicles,
        vehicleSession: identical(vehicleSession, _keep) ? this.vehicleSession : vehicleSession as VehicleSession?,
        processing: identical(processing, _keep) ? this.processing : processing as ProcessingSession?,
        orders: orders ?? this.orders,
        orderCounter: orderCounter ?? this.orderCounter,
        marketDay: marketDay ?? this.marketDay,
        upgrades: upgrades ?? this.upgrades,
        decorations: decorations ?? this.decorations,
        ownedDecorations: ownedDecorations ?? this.ownedDecorations,
        missions: missions ?? this.missions,
        wallet: wallet ?? this.wallet,
        rewardLedger: rewardLedger ?? this.rewardLedger,
        stickers: stickers ?? this.stickers,
        discovered: discovered ?? this.discovered,
        tutorial: tutorial ?? this.tutorial,
        settings: settings ?? this.settings,
        session: session ?? this.session,
      );

  // Small copy-on-write helpers used by services.
  FarmState withPlot(CropPlot p) => copyWith(cropPlots: {...cropPlots, p.plotId: p});
  FarmState withRow(FieldRow r) => copyWith(fieldRows: {...fieldRows, r.rowId: r});
  FarmState withPlant(OrchardPlant p) => copyWith(orchard: {...orchard, p.plantId: p});
  FarmState withBed(FlowerBed b) => copyWith(flowerBeds: {...flowerBeds, b.bedId: b});
  FarmState withAnimal(FarmAnimal a) => copyWith(animals: {...animals, a.animalId: a});
  FarmState withHive(BeeHive h) => copyWith(hives: {...hives, h.hiveId: h});
  FarmState withOrder(MarketOrder o) => copyWith(orders: {...orders, o.orderId: o});
  FarmState withVehicle(VehicleState v) => copyWith(vehicles: {...vehicles, v.vehicleId: v});

  Map<String, Object?> _mapJson<T extends JsonValue>(Map<String, T> m) => {for (final k in sortedList(m.keys)) k: m[k]!.toJson()};

  @override
  Json toJson() => {
        'schemaVersion': schemaVersion,
        'actionCounter': actionCounter,
        'playerName': playerName,
        'look': look.toJson(),
        'unlocks': sortedList(unlocks),
        'cropPlots': _mapJson(cropPlots),
        'fieldRows': _mapJson(fieldRows),
        'orchard': _mapJson(orchard),
        'flowerBeds': _mapJson(flowerBeds),
        'cutBlooms': cutBlooms,
        'animals': _mapJson(animals),
        'shelterCleaning': shelterCleaning,
        'pond': pond.toJson(),
        'hives': _mapJson(hives),
        'inventory': inventory,
        'trailer': trailer,
        'vehicles': _mapJson(vehicles),
        'vehicleSession': vehicleSession?.toJson(),
        'processing': processing?.toJson(),
        'orders': _mapJson(orders),
        'orderCounter': orderCounter,
        'marketDay': marketDay.toJson(),
        'upgrades': sortedList(upgrades),
        'decorations': decorations,
        'ownedDecorations': sortedList(ownedDecorations),
        'missions': missions.toJson(),
        'wallet': wallet.toJson(),
        'rewardLedger': sortedList(rewardLedger),
        'stickers': sortedList(stickers),
        'discovered': sortedList(discovered),
        'tutorial': sortedList(tutorial),
        'settings': settings.toJson(),
        'session': session.toJson(),
      };
}
