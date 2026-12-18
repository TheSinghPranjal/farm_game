import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../core/json.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Orchard tree/bush/vine cycle (CROP_GROWTH_SPECIFICATION.md §7):
/// thirsty → watered → (dry leaves cleared) → blossom → fruiting → picked.
class OrchardService {
  OrchardService(this._f);
  final FarmServices _f;

  static const location = 'orchard';

  ActionResult? _guard(FarmState s, String plantId) {
    if (!s.isUnlocked(UnlockKind.location, location)) return ActionResult.rejected(s, Rejection.locked);
    final p = s.orchard[plantId];
    if (p == null || !_f.catalog.fruits.containsKey(p.fruitId)) return _f.reject(s, Rejection.unknown);
    if (!s.isUnlocked(UnlockKind.fruit, p.fruitId)) return ActionResult.rejected(s, Rejection.locked);
    return null;
  }

  ActionResult water(FarmState s, String plantId) {
    final g = _guard(s, plantId);
    if (g != null) return g;
    final p = s.orchard[plantId]!;
    if (p.stage == TreeStage.picked) return ActionResult.rejected(s, Rejection.notReady);
    if (p.stage != TreeStage.thirsty) return ActionResult.rejected(s, Rejection.alreadyDone);
    final fruit = _f.catalog.fruits[p.fruitId]!;
    final leaves = fruit.dryLeaves ? 1 + stableHash('$plantId:${p.cycles}') % 3 : 0;
    return ActionResult(s.withPlant(p.copyWith(stage: TreeStage.watered, dryLeaves: leaves)), [
      FarmEvent(EventType.treeWatered, target: p.fruitId, id: plantId, data: {'dryLeaves': leaves}),
    ]);
  }

  ActionResult removeDryLeaf(FarmState s, String plantId) {
    final g = _guard(s, plantId);
    if (g != null) return g;
    final p = s.orchard[plantId]!;
    if (p.dryLeaves <= 0) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.withPlant(p.copyWith(dryLeaves: p.dryLeaves - 1)), [FarmEvent(EventType.dryLeafRemoved, target: p.fruitId, id: plantId)]);
  }

  /// watered → blossom → fruiting (scene-driven, after each animation).
  ActionResult advance(FarmState s, String plantId) {
    final g = _guard(s, plantId);
    if (g != null) return g;
    final p = s.orchard[plantId]!;
    switch (p.stage) {
      case TreeStage.watered when p.dryLeaves == 0:
        return ActionResult(s.withPlant(p.copyWith(stage: TreeStage.blossom)), [FarmEvent(EventType.treeBlossomed, target: p.fruitId, id: plantId)]);
      case TreeStage.blossom:
        final n = fruitsPerCycle(s, p.fruitId);
        return ActionResult(s.withPlant(p.copyWith(stage: TreeStage.fruiting, ripeSlots: {for (var i = 0; i < n; i++) i})), [
          FarmEvent(EventType.fruitRipened, target: p.fruitId, id: plantId, amount: n),
        ]);
      case TreeStage.fruiting:
        return ActionResult.rejected(s, Rejection.alreadyDone);
      default:
        return ActionResult.rejected(s, Rejection.notReady);
    }
  }

  int fruitsPerCycle(FarmState s, String fruitId) =>
      (_f.catalog.fruits[fruitId]?.fruitsPerCycle ?? 0) + _f.unlocks.effectSum(s, 'fruitBonus');

  /// Picks the fruit in [slot]; one fruit goes straight into inventory.
  ActionResult pickFruit(FarmState s, String plantId, int slot) {
    final g = _guard(s, plantId);
    if (g != null) return g;
    final p = s.orchard[plantId]!;
    if (p.stage != TreeStage.fruiting) return ActionResult.rejected(s, Rejection.notReady);
    if (!p.ripeSlots.contains(slot)) return ActionResult.rejected(s, Rejection.alreadyDone);
    final left = {...p.ripeSlots}..remove(slot);
    final tx = Tx(s.withPlant(p.copyWith(ripeSlots: left, stage: left.isEmpty ? TreeStage.picked : TreeStage.fruiting)));
    tx.apply(_f.inventory.add(tx.state, {p.fruitId: 1}, source: plantId));
    tx.emit(FarmEvent(EventType.fruitPicked, target: p.fruitId, id: plantId, data: {'slot': slot, 'last': left.isEmpty}));
    return tx.result(s);
  }

  /// Picked → thirsty once the basket animation finishes.
  ActionResult reset(FarmState s, String plantId) {
    final g = _guard(s, plantId);
    if (g != null) return g;
    final p = s.orchard[plantId]!;
    if (p.stage != TreeStage.picked) return ActionResult.rejected(s, Rejection.notReady);
    return ActionResult(s.withPlant(p.copyWith(stage: TreeStage.thirsty, cycles: p.cycles + 1, dryLeaves: 0)), [
      FarmEvent(EventType.treeReset, target: p.fruitId, id: plantId),
    ]);
  }

  FarmState resolveInterrupted(FarmState s) {
    var changed = false;
    final plants = <String, OrchardPlant>{};
    for (final p in s.orchard.values) {
      var q = p;
      if (p.stage == TreeStage.watered || p.stage == TreeStage.blossom) {
        q = p.copyWith(stage: TreeStage.fruiting, dryLeaves: 0, ripeSlots: {for (var i = 0; i < fruitsPerCycle(s, p.fruitId); i++) i});
      } else if (p.stage == TreeStage.picked) {
        q = p.copyWith(stage: TreeStage.thirsty, cycles: p.cycles + 1);
      }
      changed |= !identical(q, p);
      plants[p.plantId] = q;
    }
    return changed ? s.copyWith(orchard: plants) : s;
  }
}
