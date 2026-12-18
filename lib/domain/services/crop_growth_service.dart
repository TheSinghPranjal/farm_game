import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../core/json.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

enum CropAction { prepare, plant, water, grow, weed, harvest, clear }

/// Vegetable field plot state machine (CROP_GROWTH_SPECIFICATION.md §1).
/// Growth is driven by the scene calling [advanceGrowth] after each growth
/// animation — never by wall-clock time.
class CropGrowthService {
  CropGrowthService(this._f);
  final FarmServices _f;

  static const rubsToPrepare = 3;
  static const location = 'vegetable_field';

  ActionResult? _guard(FarmState s, String plotId) {
    if (!s.isUnlocked(UnlockKind.location, location)) return ActionResult.rejected(s, Rejection.locked);
    if (!s.cropPlots.containsKey(plotId)) return _f.reject(s, Rejection.unknown);
    return null;
  }

  Set<CropAction> availableActions(FarmState s, String plotId) {
    final p = s.cropPlots[plotId];
    if (p == null) return const {};
    return switch (p.stage) {
      PlotStage.empty => {CropAction.prepare},
      PlotStage.prepared => {CropAction.plant},
      PlotStage.seeded => {CropAction.water},
      PlotStage.watered || PlotStage.sprout || PlotStage.mature => {CropAction.grow},
      PlotStage.growing => p.weeds > 0 ? {CropAction.weed} : {CropAction.grow},
      PlotStage.ready => {CropAction.harvest},
      PlotStage.harvested => {CropAction.clear},
    };
  }

  /// One hoe rub; the plot becomes `prepared` after [rubsToPrepare].
  ActionResult prepareSoil(FarmState s, String plotId) {
    final g = _guard(s, plotId);
    if (g != null) return g;
    final p = s.cropPlots[plotId]!;
    if (p.stage != PlotStage.empty) return ActionResult.rejected(s, p.stage == PlotStage.harvested ? Rejection.notReady : Rejection.alreadyDone);
    final rubs = p.prepareRubs + 1;
    if (rubs < rubsToPrepare) {
      return ActionResult(s.withPlot(p.copyWith(prepareRubs: rubs)), [FarmEvent(EventType.soilRubbed, id: plotId, amount: rubs)]);
    }
    return ActionResult(s.withPlot(p.copyWith(stage: PlotStage.prepared, prepareRubs: 0)), [FarmEvent(EventType.soilPrepared, id: plotId)]);
  }

  ActionResult plantSeed(FarmState s, String plotId, String cropId) {
    final g = _guard(s, plotId);
    if (g != null) return g;
    final crop = _f.catalog.crops[cropId];
    if (crop == null) return _f.reject(s, Rejection.unknown);
    if (!crop.growsInField || !s.isUnlocked(UnlockKind.crop, cropId)) return ActionResult.rejected(s, Rejection.locked);
    final p = s.cropPlots[plotId]!;
    if (p.stage == PlotStage.empty || p.stage == PlotStage.harvested) return ActionResult.rejected(s, Rejection.notReady);
    if (p.stage != PlotStage.prepared) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(
      s.withPlot(p.copyWith(stage: PlotStage.seeded, cropId: cropId, growthStep: 0, weeds: 0, plantedAt: s.actionCounter)),
      [FarmEvent(EventType.seedPlanted, target: cropId, id: plotId)],
    );
  }

  ActionResult water(FarmState s, String plotId) {
    final g = _guard(s, plotId);
    if (g != null) return g;
    final p = s.cropPlots[plotId]!;
    if (p.stage.index < PlotStage.seeded.index || p.stage == PlotStage.harvested) return ActionResult.rejected(s, Rejection.notReady);
    if (p.stage != PlotStage.seeded) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.withPlot(p.copyWith(stage: PlotStage.watered)), [FarmEvent(EventType.plotWatered, target: p.cropId, id: plotId)]);
  }

  /// Next visual growth step (called after each growth animation).
  ActionResult advanceGrowth(FarmState s, String plotId) {
    final g = _guard(s, plotId);
    if (g != null) return g;
    final p = s.cropPlots[plotId]!;
    final crop = _f.catalog.crops[p.cropId];
    if (crop == null) return ActionResult.rejected(s, Rejection.notReady);
    PlotStage? next;
    var weeds = p.weeds;
    switch (p.stage) {
      case PlotStage.watered:
        next = PlotStage.sprout;
      case PlotStage.sprout:
        next = crop.growthSteps >= 3 ? PlotStage.growing : PlotStage.mature;
        if (next == PlotStage.growing && crop.weeds && s.settings.weeds) {
          weeds = 1 + stableHash('$plotId:${p.plantedAt}') % 2;
        }
      case PlotStage.growing:
        if (p.weeds > 0) return ActionResult.rejected(s, Rejection.notReady);
        next = PlotStage.mature;
      case PlotStage.mature:
        next = PlotStage.ready;
      default:
        return ActionResult.rejected(s, p.stage == PlotStage.ready ? Rejection.alreadyDone : Rejection.notReady);
    }
    final events = [FarmEvent(EventType.cropGrew, target: p.cropId, id: plotId, data: {'stage': next.name})];
    if (weeds > p.weeds) events.add(FarmEvent(EventType.weedAppeared, id: plotId, amount: weeds));
    if (next == PlotStage.ready) events.add(FarmEvent(EventType.cropReady, target: p.cropId, id: plotId));
    return ActionResult(s.withPlot(p.copyWith(stage: next, growthStep: p.growthStep + 1, weeds: weeds)), events);
  }

  ActionResult removeWeed(FarmState s, String plotId) {
    final g = _guard(s, plotId);
    if (g != null) return g;
    final p = s.cropPlots[plotId]!;
    if (p.weeds <= 0) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.withPlot(p.copyWith(weeds: p.weeds - 1)), [FarmEvent(EventType.weedRemoved, id: plotId, amount: 1)]);
  }

  /// Ready → harvested; adds `harvestQuantity` (+ Rich Soil bonus).
  ActionResult harvest(FarmState s, String plotId) {
    final g = _guard(s, plotId);
    if (g != null) return g;
    final p = s.cropPlots[plotId]!;
    if (p.stage == PlotStage.harvested) return ActionResult.rejected(s, Rejection.alreadyDone);
    if (p.stage != PlotStage.ready) return ActionResult.rejected(s, Rejection.notReady);
    final crop = _f.catalog.crops[p.cropId]!;
    final qty = crop.harvestQuantity + _f.unlocks.effectSum(s, 'plotYieldBonus');
    final tx = Tx(s.withPlot(p.copyWith(stage: PlotStage.harvested, harvestedTotal: p.harvestedTotal + qty)));
    tx.apply(_f.inventory.add(tx.state, {crop.harvestItem: qty}, source: plotId));
    tx.emit(FarmEvent(EventType.cropHarvested, target: crop.id, id: plotId, amount: qty, data: {'item': crop.harvestItem}));
    return tx.result(s);
  }

  /// Harvested → empty (auto after the harvest animation).
  ActionResult clear(FarmState s, String plotId) {
    final g = _guard(s, plotId);
    if (g != null) return g;
    final p = s.cropPlots[plotId]!;
    if (p.stage != PlotStage.harvested) return ActionResult.rejected(s, Rejection.notReady);
    return ActionResult(s.withPlot(CropPlot(plotId: plotId, harvestedTotal: p.harvestedTotal)), [FarmEvent(EventType.plotCleared, id: plotId)]);
  }

  /// Growing plots become ready; harvested plots clear. Never backwards.
  FarmState resolveInterrupted(FarmState s) {
    var changed = false;
    final plots = {
      for (final p in s.cropPlots.values)
        p.plotId: switch (p.stage) {
          PlotStage.watered || PlotStage.sprout || PlotStage.growing || PlotStage.mature when _f.catalog.crops.containsKey(p.cropId) => () {
              changed = true;
              return p.copyWith(stage: PlotStage.ready, weeds: 0);
            }(),
          PlotStage.harvested => () {
              changed = true;
              return CropPlot(plotId: p.plotId, harvestedTotal: p.harvestedTotal);
            }(),
          _ => p,
        },
    };
    return changed ? s.copyWith(cropPlots: plots) : s;
  }
}
