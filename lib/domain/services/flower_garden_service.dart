import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Flower beds (flower garden `fg_*` and bee garden `bee_*`):
/// empty → planted → watered → budding → bloom → cut. Three cut blooms are
/// tied into one bouquet.
class FlowerGardenService {
  FlowerGardenService(this._f);
  final FarmServices _f;

  static const bloomsPerBouquet = 3;

  ActionResult? _guard(FarmState s, String bedId) {
    final b = s.flowerBeds[bedId];
    if (b == null) return _f.reject(s, Rejection.unknown);
    final loc = b.isBeeBed ? 'pond_bees' : 'flower_garden';
    if (!s.isUnlocked(UnlockKind.location, loc)) return ActionResult.rejected(s, Rejection.locked);
    return null;
  }

  ActionResult plant(FarmState s, String bedId, String flowerId) {
    final g = _guard(s, bedId);
    if (g != null) return g;
    if (!_f.catalog.flowers.containsKey(flowerId)) return _f.reject(s, Rejection.unknown);
    if (!s.isUnlocked(UnlockKind.flower, flowerId)) return ActionResult.rejected(s, Rejection.locked);
    final b = s.flowerBeds[bedId]!;
    if (b.stage != FlowerStage.empty && b.stage != FlowerStage.cut) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.withBed(b.copyWith(flowerId: flowerId, stage: FlowerStage.planted)), [FarmEvent(EventType.flowerPlanted, target: flowerId, id: bedId)]);
  }

  ActionResult water(FarmState s, String bedId) {
    final g = _guard(s, bedId);
    if (g != null) return g;
    final b = s.flowerBeds[bedId]!;
    if (b.stage == FlowerStage.empty || b.stage == FlowerStage.cut) return ActionResult.rejected(s, Rejection.notReady);
    if (b.stage != FlowerStage.planted) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.withBed(b.copyWith(stage: FlowerStage.watered)), [FarmEvent(EventType.flowerWatered, target: b.flowerId, id: bedId)]);
  }

  /// watered → budding → bloom (scene-driven).
  ActionResult advance(FarmState s, String bedId) {
    final g = _guard(s, bedId);
    if (g != null) return g;
    final b = s.flowerBeds[bedId]!;
    final next = switch (b.stage) {
      FlowerStage.watered => FlowerStage.budding,
      FlowerStage.budding => FlowerStage.bloom,
      _ => null,
    };
    if (next == null) return ActionResult.rejected(s, b.stage == FlowerStage.bloom ? Rejection.alreadyDone : Rejection.notReady);
    return ActionResult(s.withBed(b.copyWith(stage: next)), [
      FarmEvent(next == FlowerStage.bloom ? EventType.flowerBloomed : EventType.flowerGrew, target: b.flowerId, id: bedId),
    ]);
  }

  ActionResult cutBloom(FarmState s, String bedId) {
    final g = _guard(s, bedId);
    if (g != null) return g;
    final b = s.flowerBeds[bedId]!;
    if (b.stage != FlowerStage.bloom) return ActionResult.rejected(s, Rejection.notReady);
    return ActionResult(s.withBed(b.copyWith(stage: FlowerStage.cut)).copyWith(cutBlooms: s.cutBlooms + 1), [
      FarmEvent(EventType.bloomCut, target: b.flowerId, id: bedId, data: {'held': s.cutBlooms + 1}),
    ]);
  }

  /// Ties three cut blooms with a ribbon → bouquet ×1.
  ActionResult tieBouquet(FarmState s) {
    if (s.cutBlooms < bloomsPerBouquet) return ActionResult.rejected(s, Rejection.notReady);
    final tx = Tx(s.copyWith(cutBlooms: s.cutBlooms - bloomsPerBouquet));
    tx.apply(_f.inventory.add(tx.state, {'bouquet': 1}, source: 'flower_garden'));
    tx.emit(const FarmEvent(EventType.bouquetCollected, target: 'bouquet'));
    return tx.result(s);
  }

  bool anyBlooming(FarmState s) => s.flowerBeds.values.any((b) => b.stage == FlowerStage.bloom);

  FarmState resolveInterrupted(FarmState s) {
    if (!s.flowerBeds.values.any((b) => b.stage == FlowerStage.watered || b.stage == FlowerStage.budding)) return s;
    return s.copyWith(flowerBeds: {
      for (final b in s.flowerBeds.values)
        b.bedId: (b.stage == FlowerStage.watered || b.stage == FlowerStage.budding) ? b.copyWith(stage: FlowerStage.bloom) : b,
    });
  }
}
