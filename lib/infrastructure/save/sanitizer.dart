import '../../domain/catalog/definitions.dart';
import '../../domain/catalog/game_catalog.dart';
import '../../domain/state/farm_state.dart';

/// Cleans a decoded save against the current catalog: unknown ids are
/// dropped, invalid sessions are cleared with refunds, counters clamped
/// (SAVE_GAME_SPECIFICATION.md §4.5). Never throws, never loses held items
/// that still exist.
FarmState sanitize(FarmState s, GameCatalog c) {
  final refund = <ItemId, int>{};
  void give(Map<ItemId, int> items) => items.forEach((k, v) {
        if (v > 0 && c.items.containsKey(k)) refund[k] = (refund[k] ?? 0) + v;
      });

  bool knownUnlock(String key) {
    final i = key.indexOf(':');
    if (i < 0) return false;
    final id = key.substring(i + 1);
    return switch (key.substring(0, i)) {
      'location' => c.locations.containsKey(id),
      'crop' => c.crops.containsKey(id),
      'fruit' => c.fruits.containsKey(id),
      'flower' => c.flowers.containsKey(id),
      'animal' => c.animals.containsKey(id),
      'recipe' => c.recipes.containsKey(id),
      'vehicle' => c.vehicles.containsKey(id),
      'upgrade' => c.upgrades.containsKey(id),
      'decoration' => c.decorations.containsKey(id),
      'attachment' => const {'plough', 'seeder', 'trailer'}.contains(id),
      'mode' || 'sticker' => id.isNotEmpty,
      _ => false,
    };
  }

  final plots = {
    for (final p in s.cropPlots.values)
      p.plotId: p.cropId != null && !c.crops.containsKey(p.cropId) ? CropPlot(plotId: p.plotId, harvestedTotal: p.harvestedTotal) : p,
  };
  final rows = {
    for (final r in s.fieldRows.values) r.rowId: r.cropId != null && !c.crops.containsKey(r.cropId) ? FieldRow(rowId: r.rowId) : r,
  };
  final orchard = {
    for (final p in s.orchard.values)
      if (c.fruits.containsKey(p.fruitId)) p.plantId: p,
  };
  final beds = {
    for (final b in s.flowerBeds.values) b.bedId: b.flowerId != null && !c.flowers.containsKey(b.flowerId) ? FlowerBed(bedId: b.bedId) : b,
  };
  final animals = <String, FarmAnimal>{};
  for (final a in s.animals.values) {
    final sp = c.animals[a.species];
    if (sp == null) continue;
    final tooFar = a.step >= sp.careSequence.length && a.mood != AnimalMood.productReady;
    animals[a.animalId] = tooFar ? a.copyWith(step: 0, reps: 0, mood: AnimalMood.hungry) : a;
  }
  final vehicles = {
    for (final v in s.vehicles.values)
      if (c.vehicles.containsKey(v.vehicleId))
        v.vehicleId: v.attachment != null && !c.vehicles[v.vehicleId]!.attachments.contains(v.attachment) ? v.copyWith(attachment: null) : v,
  };
  final session = s.vehicleSession != null && vehicles.containsKey(s.vehicleSession!.vehicleId) ? s.vehicleSession : null;

  var processing = s.processing;
  if (processing != null) {
    final r = c.recipes[processing.recipeId];
    if (r == null) {
      give(processing.reserved);
      processing = null;
    } else if (processing.stepIndex >= r.steps.length) {
      processing = processing.copyWith(stepIndex: r.steps.length - 1, reps: 0);
    }
  }

  final orders = <String, MarketOrder>{};
  for (final o in s.orders.values) {
    final validLevel = o.levelId == null || c.levels.isEmpty || c.levels.containsKey(o.levelId);
    if (!c.customers.containsKey(o.customerId) || !validLevel) {
      give(o.basketTotals);
      continue;
    }
    final basket = [
      for (var i = 0; i < o.lines.length; i++) {
        for (final e in o.basket[i].entries)
          if (c.items.containsKey(e.key) && c.matches(o.lines[i].want, e.key) && e.value > 0) e.key: e.value,
      },
    ];
    orders[o.orderId] = o.copyWith(basket: basket);
  }

  final inventory = <ItemId, int>{
    for (final e in s.inventory.entries)
      if (e.value > 0 && c.items.containsKey(e.key)) e.key: e.value,
  };
  refund.forEach((k, v) => inventory[k] = (inventory[k] ?? 0) + v);

  final completed = c.levels.isEmpty ? s.missions.completed : s.missions.completed.where(c.levels.containsKey).toSet();
  final active = s.missions.active != null && (c.levels.isEmpty || c.levels.containsKey(s.missions.active)) ? s.missions.active : null;
  final objectives = active == null ? const <ObjectiveProgress>[] : s.missions.objectives;

  return s.copyWith(
    unlocks: s.unlocks.where(knownUnlock).toSet(),
    cropPlots: plots,
    fieldRows: rows,
    orchard: orchard,
    flowerBeds: beds,
    animals: animals,
    shelterCleaning: {for (final e in s.shelterCleaning.entries) if (c.shelters.contains(e.key)) e.key: e.value.clamp(0, 2)},
    inventory: inventory,
    trailer: {for (final e in s.trailer.entries) if (e.value > 0 && c.items.containsKey(e.key)) e.key: e.value},
    vehicles: vehicles,
    vehicleSession: session,
    processing: processing,
    orders: orders,
    upgrades: s.upgrades.where(c.upgrades.containsKey).toSet(),
    decorations: {for (final e in s.decorations.entries) if (c.slots.containsKey(e.key) && c.decorations.containsKey(e.value)) e.key: e.value},
    ownedDecorations: s.ownedDecorations.where(c.decorations.containsKey).toSet(),
    missions: MissionProgress(completed: completed, active: active, objectives: objectives),
    discovered: s.discovered.where(c.items.containsKey).toSet(),
    schemaVersion: FarmState.currentSchemaVersion,
  );
}
