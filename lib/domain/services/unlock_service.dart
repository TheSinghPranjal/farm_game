import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../core/json.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Applies unlocks and upgrade effects, creating the entities they bring
/// (orchard plants, animals, vehicles, plots, beds, hives).
class UnlockService {
  UnlockService(this._f);
  final FarmServices _f;

  ActionResult apply(FarmState s, Unlock u) {
    final events = <FarmEvent>[];
    final fresh = !s.unlocks.contains(u.key);
    var next = fresh ? s.copyWith(unlocks: {...s.unlocks, u.key}) : s;
    if (fresh) events.add(FarmEvent(EventType.contentUnlocked, target: u.id, data: {'kind': u.kind.name}));
    switch (u.kind) {
      case UnlockKind.location:
        if (fresh) events.add(FarmEvent(EventType.locationUnlocked, target: u.id));
      case UnlockKind.fruit:
        if (!next.orchard.containsKey(u.id)) next = next.withPlant(OrchardPlant(plantId: u.id, fruitId: u.id));
      case UnlockKind.animal:
        final sp = _f.catalog.animals[u.id];
        if (sp != null && !next.animals.containsKey(u.id)) next = next.withAnimal(FarmAnimal(animalId: u.id, species: u.id, name: sp.name));
      case UnlockKind.vehicle:
        if (!next.vehicles.containsKey(u.id)) next = next.withVehicle(VehicleState(vehicleId: u.id));
      case UnlockKind.upgrade:
        final r = build(next, u.id);
        next = r.state;
        events.addAll(r.events);
      case UnlockKind.decoration:
        next = next.copyWith(ownedDecorations: {...next.ownedDecorations, u.id});
      case UnlockKind.sticker:
        if (!next.stickers.contains(u.id)) {
          next = next.copyWith(stickers: {...next.stickers, u.id});
          events.add(FarmEvent(EventType.stickerEarned, target: u.id));
        }
      case UnlockKind.crop || UnlockKind.flower || UnlockKind.recipe || UnlockKind.attachment || UnlockKind.mode:
        break;
    }
    return ActionResult(next, events);
  }

  /// Marks an upgrade built and applies its effects (no cost — see
  /// DecorationService.purchase for buying). Idempotent.
  ActionResult build(FarmState s, String upgradeId) {
    final def = _f.catalog.upgrades[upgradeId];
    if (def == null) return _f.reject(s, Rejection.unknown);
    if (s.upgrades.contains(upgradeId)) return ActionResult(s);
    var next = s.copyWith(upgrades: {...s.upgrades, upgradeId}, unlocks: {...s.unlocks, 'upgrade:$upgradeId'});
    final e = def.effects;
    next = ensurePlots(next,
        vegetablePlots: jInt(e['vegetablePlots']), fieldRows: jInt(e['fieldRows']), flowerBeds: jInt(e['flowerBeds']), beeBeds: jInt(e['beeBeds']), hives: jInt(e['hives']));
    for (final p in jMap(e['extraOrchardPlants']).entries) {
      if (!next.orchard.containsKey(p.key)) next = next.withPlant(OrchardPlant(plantId: p.key, fruitId: '${p.value}'));
    }
    return ActionResult(next, [FarmEvent(EventType.upgradeBuilt, target: upgradeId, data: {'visualState': def.visualState, 'location': def.location})]);
  }

  /// Ensures at least the given counts of plots/rows/beds/hives exist.
  FarmState ensurePlots(FarmState s, {int vegetablePlots = 0, int fieldRows = 0, int flowerBeds = 0, int beeBeds = 0, int hives = 0}) {
    final plots = {...s.cropPlots};
    for (var i = 0; i < vegetablePlots; i++) {
      plots.putIfAbsent('vf_$i', () => CropPlot(plotId: 'vf_$i'));
    }
    final rows = {...s.fieldRows};
    for (var i = 0; i < fieldRows; i++) {
      rows.putIfAbsent('tf_$i', () => FieldRow(rowId: 'tf_$i'));
    }
    final beds = {...s.flowerBeds};
    for (var i = 0; i < flowerBeds; i++) {
      beds.putIfAbsent('fg_$i', () => FlowerBed(bedId: 'fg_$i'));
    }
    for (var i = 0; i < beeBeds; i++) {
      beds.putIfAbsent('bee_$i', () => FlowerBed(bedId: 'bee_$i'));
    }
    final hv = {...s.hives};
    for (var i = 0; i < hives; i++) {
      hv.putIfAbsent('hive_$i', () => BeeHive(hiveId: 'hive_$i'));
    }
    return s.copyWith(cropPlots: plots, fieldRows: rows, flowerBeds: beds, hives: hv);
  }

  /// Sum of a numeric effect over built upgrades (yield bonuses).
  int effectSum(FarmState s, String key) =>
      s.upgrades.fold(0, (a, id) => a + jInt(_f.catalog.upgrades[id]?.effects[key]));

  /// Max of a numeric effect over built upgrades, or [base].
  int effectMax(FarmState s, String key, int base) =>
      s.upgrades.fold(base, (a, id) {
        final v = jInt(_f.catalog.upgrades[id]?.effects[key]);
        return v > a ? v : a;
      });
}
