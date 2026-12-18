import 'dart:convert';

import '../core/json.dart';
import 'definitions.dart';

/// All read-only content. Built from the JSON files in
/// `assets/data/catalog/` (and level files) by [GameCatalog.fromSources].
class GameCatalog {
  GameCatalog({
    required List<ItemDef> items,
    required List<CropDef> crops,
    required List<FruitDef> fruits,
    required List<FlowerDef> flowers,
    required List<AnimalSpeciesDef> animals,
    required List<RecipeDef> recipes,
    required List<VehicleDef> vehicles,
    required List<LocationDef> locations,
    required List<UpgradeDef> upgrades,
    required List<DecorationDef> decorations,
    required List<DecorationSlotDef> slots,
    required List<CustomerDef> customers,
    required this.shelters,
    required this.newGame,
    List<FarmLevel> levels = const [],
  })  : items = {for (final e in items) e.id: e},
        crops = {for (final e in crops) e.id: e},
        fruits = {for (final e in fruits) e.id: e},
        flowers = {for (final e in flowers) e.id: e},
        animals = {for (final e in animals) e.id: e},
        recipes = {for (final e in recipes) e.id: e},
        vehicles = {for (final e in vehicles) e.id: e},
        locations = {for (final e in locations) e.id: e},
        upgrades = {for (final e in upgrades) e.id: e},
        decorations = {for (final e in decorations) e.id: e},
        slots = {for (final e in slots) e.id: e},
        customers = {for (final e in customers) e.id: e},
        levels = {for (final l in levels) l.levelId: l};

  /// The catalog files, keyed by file stem (`items`, `crops`, …).
  static const sections = [
    'items', 'crops', 'fruits', 'flowers', 'animals', 'recipes', 'vehicles',
    'locations', 'upgrades', 'decorations', 'customers', 'farm',
  ];

  /// [sources] maps a section name to its JSON text. [levelSources] are the
  /// level files' JSON texts (each `{"levels": [...]}`).
  factory GameCatalog.fromSources(Map<String, String> sources, {List<String> levelSources = const []}) {
    Json sec(String name) => jMap(sources[name] == null ? null : jsonDecode(sources[name]!));
    List<T> list<T>(String name, String key, T Function(Json) f) => [for (final e in jList(sec(name)[key])) f(jMap(e))];
    final farm = sec('farm');
    return GameCatalog(
      items: list('items', 'items', ItemDef.fromJson),
      crops: list('crops', 'crops', CropDef.fromJson),
      fruits: list('fruits', 'fruits', FruitDef.fromJson),
      flowers: list('flowers', 'flowers', FlowerDef.fromJson),
      animals: list('animals', 'animals', AnimalSpeciesDef.fromJson),
      recipes: list('recipes', 'recipes', RecipeDef.fromJson),
      vehicles: list('vehicles', 'vehicles', VehicleDef.fromJson),
      locations: list('locations', 'locations', LocationDef.fromJson),
      upgrades: list('upgrades', 'upgrades', UpgradeDef.fromJson),
      decorations: list('decorations', 'decorations', DecorationDef.fromJson),
      slots: list('decorations', 'slots', DecorationSlotDef.fromJson),
      customers: list('customers', 'customers', CustomerDef.fromJson),
      shelters: jStrList(farm['shelters']),
      newGame: NewGameDef.fromJson(jMap(farm['newGame'])),
      levels: [
        for (final src in levelSources)
          for (final l in jList(jMap(jsonDecode(src))['levels'])) FarmLevel.fromJson(jMap(l)),
      ],
    );
  }

  final Map<String, ItemDef> items;
  final Map<String, CropDef> crops;
  final Map<String, FruitDef> fruits;
  final Map<String, FlowerDef> flowers;
  final Map<String, AnimalSpeciesDef> animals;
  final Map<String, RecipeDef> recipes;
  final Map<String, VehicleDef> vehicles;
  final Map<String, LocationDef> locations;
  final Map<String, UpgradeDef> upgrades;
  final Map<String, DecorationDef> decorations;
  final Map<String, DecorationSlotDef> slots;
  final Map<String, CustomerDef> customers;
  final List<String> shelters;
  final NewGameDef newGame;
  final Map<int, FarmLevel> levels;

  /// Item ids that count as "harvested by a crop".
  late final Map<ItemId, String> cropByItem = {for (final c in crops.values) c.harvestItem: c.id};

  int sellPrice(ItemId id) => items[id]?.sellPrice ?? 2;

  /// Does [item] satisfy an order line's [want]?
  bool matches(String want, ItemId item) {
    final i = items[item];
    if (i == null) return false;
    final colon = want.indexOf(':');
    if (colon < 0) return want == item;
    final kind = want.substring(0, colon);
    final value = want.substring(colon + 1);
    return switch (kind) {
      'colour' || 'color' => i.colors.contains(value),
      'category' => i.category.name == value || (value == 'veg' && i.category == ItemCategory.crop),
      'size' => i.size.name == value,
      _ => false,
    };
  }

  /// Every reference problem, empty if consistent. Run by tests and by the
  /// loader in debug builds.
  List<String> validate() {
    final issues = <String>[];
    void need(bool ok, String msg) {
      if (!ok) issues.add(msg);
    }

    for (final c in crops.values) {
      need(items.containsKey(c.harvestItem), 'crop ${c.id}: unknown item ${c.harvestItem}');
      need(c.growsInField || c.growsInRows, 'crop ${c.id}: grows nowhere');
    }
    for (final f in fruits.values) {
      need(items.containsKey(f.id), 'fruit ${f.id}: no item');
    }
    need(items.containsKey('bouquet'), 'items: bouquet missing');
    for (final a in animals.values) {
      need(a.careSequence.isNotEmpty, 'animal ${a.id}: empty care sequence');
      need(a.productItem == null || items.containsKey(a.productItem), 'animal ${a.id}: unknown product ${a.productItem}');
      need(a.shelterId == null || shelters.contains(a.shelterId), 'animal ${a.id}: unknown shelter ${a.shelterId}');
      for (final s in a.careSequence) {
        need(s.isAuto || s.tool != null, 'animal ${a.id}: step ${s.action.name} has no tool');
      }
    }
    for (final r in recipes.values) {
      need(items.containsKey(r.output), 'recipe ${r.id}: unknown output ${r.output}');
      need(r.steps.length >= 2 && r.steps.length <= 4, 'recipe ${r.id}: needs 2–4 steps');
      for (final i in r.inputs.keys) {
        need(items.containsKey(i), 'recipe ${r.id}: unknown input $i');
      }
    }
    for (final c in customers.values) {
      for (final f in c.favourites) {
        need(items.containsKey(f), 'customer ${c.id}: unknown favourite $f');
      }
    }
    final slotTags = slots.values.map((s) => s.tag).toSet();
    for (final d in decorations.values) {
      need(d.tags.any(slotTags.contains), 'decoration ${d.id}: no slot accepts it');
    }
    for (final l in levels.values) {
      issues.addAll(validateLevel(l).map((e) => 'level ${l.levelId}: $e'));
    }
    return issues;
  }

  /// Reference checks for one level.
  List<String> validateLevel(FarmLevel l) {
    final issues = <String>[];
    bool known(UnlockKind k, String id) => switch (k) {
          UnlockKind.location => locations.containsKey(id),
          UnlockKind.crop => crops.containsKey(id),
          UnlockKind.fruit => fruits.containsKey(id),
          UnlockKind.flower => flowers.containsKey(id),
          UnlockKind.animal => animals.containsKey(id),
          UnlockKind.recipe => recipes.containsKey(id),
          UnlockKind.vehicle => vehicles.containsKey(id),
          UnlockKind.attachment => const {'plough', 'seeder', 'trailer'}.contains(id),
          UnlockKind.upgrade => upgrades.containsKey(id),
          UnlockKind.decoration => decorations.containsKey(id),
          UnlockKind.mode || UnlockKind.sticker => id.isNotEmpty,
        };
    for (final u in [...l.unlocksOnStart, ...l.reward.unlocks]) {
      if (!known(u.kind, u.id)) issues.add('unknown unlock $u');
    }
    for (final i in l.grantOnStart.keys) {
      if (!items.containsKey(i)) issues.add('unknown grant item $i');
    }
    if (!locations.containsKey(l.location) && l.location != 'map') issues.add('unknown location ${l.location}');
    for (final o in l.orders) {
      if (!customers.containsKey(o.customerId)) issues.add('unknown customer ${o.customerId}');
      for (final line in o.lines) {
        if (!items.values.any((i) => matches(line.want, i.id))) issues.add('order line ${line.want} matches nothing');
      }
    }
    if (l.objectives.isEmpty) issues.add('no objectives');
    return issues;
  }
}

/// Starting farm (farm.json `newGame`).
class NewGameDef {
  const NewGameDef({required this.vegetablePlots, required this.fieldRows, required this.flowerBeds, required this.coins, required this.unlocks});
  factory NewGameDef.fromJson(Json j) => NewGameDef(
        vegetablePlots: jInt(j['vegetablePlots'], 4),
        fieldRows: jInt(j['fieldRows'], 2),
        flowerBeds: jInt(j['flowerBeds'], 3),
        coins: jInt(j['coins']),
        unlocks: [for (final u in jList(j['unlocks'])) Unlock.fromJson(jMap(u))],
      );

  final int vegetablePlots;
  final int fieldRows;
  final int flowerBeds;
  final int coins;
  final List<Unlock> unlocks;
}
