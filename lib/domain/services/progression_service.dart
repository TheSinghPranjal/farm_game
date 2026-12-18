import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Mission state machine and objective tracking
/// (LEVEL_PROGRESSION_SPECIFICATION.md §2).
class ProgressionService {
  ProgressionService(this._f);
  final FarmServices _f;

  /// Which events advance each objective type.
  static const objectiveEvents = <ObjectiveType, Set<EventType>>{
    ObjectiveType.prepareSoil: {EventType.soilPrepared},
    ObjectiveType.plantCrop: {EventType.seedPlanted},
    ObjectiveType.waterPlot: {EventType.plotWatered},
    ObjectiveType.removeWeeds: {EventType.weedRemoved},
    ObjectiveType.harvestCrop: {EventType.cropHarvested},
    ObjectiveType.waterTree: {EventType.treeWatered},
    ObjectiveType.removeDryLeaves: {EventType.dryLeafRemoved},
    ObjectiveType.pickFruit: {EventType.fruitPicked},
    ObjectiveType.plantFlower: {EventType.flowerPlanted},
    ObjectiveType.collectBouquet: {EventType.bouquetCollected},
    ObjectiveType.feedAnimal: {EventType.animalFed},
    ObjectiveType.careAction: {EventType.careAction, EventType.cycleCompleted},
    ObjectiveType.collectProduct: {EventType.productCollected},
    ObjectiveType.feedFish: {EventType.fishFed},
    ObjectiveType.collectHoney: {EventType.honeyCollected},
    ObjectiveType.makeProduct: {EventType.productMade},
    ObjectiveType.ploughRows: {EventType.rowCompleted},
    ObjectiveType.seedRows: {EventType.rowCompleted},
    ObjectiveType.waterRows: {EventType.rowCompleted},
    ObjectiveType.harvestRows: {EventType.rowCompleted},
    ObjectiveType.loadCargo: {EventType.cargoLoaded, EventType.trailerUnloaded},
    ObjectiveType.deliver: {EventType.orderDelivered},
    ObjectiveType.completeOrder: {EventType.orderCompleted},
    ObjectiveType.sortCrates: {EventType.itemSorted},
    ObjectiveType.placeDecoration: {EventType.decorationPlaced},
    ObjectiveType.buildUpgrade: {},
    ObjectiveType.haveItems: {},
  };

  static const _rowTask = {
    ObjectiveType.ploughRows: 'plough',
    ObjectiveType.seedRows: 'seed',
    ObjectiveType.waterRows: 'water',
    ObjectiveType.harvestRows: 'harvest',
  };

  FarmLevel? active(FarmState s) => _f.catalog.levels[s.missions.active];

  bool isAvailable(FarmState s, int levelId) {
    final l = _f.catalog.levels[levelId];
    if (l == null) return false;
    return l.afterLevel == null || s.missions.completed.contains(l.afterLevel);
  }

  /// The next mission to play: the lowest available, not completed one.
  int? nextMission(FarmState s) {
    final ids = _f.catalog.levels.keys.toList()..sort();
    for (final id in ids) {
      if (!s.missions.completed.contains(id) && isAvailable(s, id)) return id;
    }
    return null;
  }

  ActionResult start(FarmState s, int levelId) {
    final level = _f.catalog.levels[levelId];
    if (level == null) return _f.reject(s, Rejection.unknown);
    if (!isAvailable(s, levelId)) return ActionResult.rejected(s, Rejection.locked);
    if (s.missions.active == levelId) return ActionResult.rejected(s, Rejection.alreadyDone);
    final tx = Tx(s);
    // Switching missions: the previous mission's open scripted orders are
    // put away (baskets refunded) so nothing is lost.
    for (final o in s.orders.values.where((o) => o.levelId != null && o.levelId != levelId).toList()) {
      tx.apply(_f.market.abandon(tx.state, o.orderId));
    }
    tx.state = tx.state.copyWith(
      missions: tx.state.missions.copyWith(active: levelId, objectives: [for (final _ in level.objectives) const ObjectiveProgress()]),
    );
    for (final u in level.unlocksOnStart) {
      tx.apply(_f.unlocks.apply(tx.state, u));
    }
    if (level.grantOnStart.isNotEmpty) tx.apply(_f.inventory.topUp(tx.state, level.grantOnStart));
    // Grandpa helps if an upgrade mission is unaffordable.
    for (final o in level.objectives.where((o) => o.type == ObjectiveType.buildUpgrade)) {
      final up = _f.catalog.upgrades[o.targetId];
      if (up != null && !tx.state.upgrades.contains(up.id) && tx.state.wallet.coins < up.coinCost) {
        tx.apply(_f.rewards.addCoins(tx.state, up.coinCost - tx.state.wallet.coins, reason: 'upgrade:${up.id}'));
      }
      if (up != null && tx.state.wallet.stars < up.starsRequired) {
        tx.state = tx.state.copyWith(wallet: tx.state.wallet.copyWith(stars: up.starsRequired));
      }
    }
    if (level.orders.isNotEmpty) tx.apply(_f.market.createScripted(tx.state, levelId));
    tx.emit(FarmEvent(EventType.missionStarted, target: '$levelId', data: {'location': level.location}));
    final r = tx.result(s);
    return r.ok ? r.then((st) => _evaluate(st, const [])) : r;
  }

  /// Leaves the active mission (counters are kept only while active).
  ActionResult stop(FarmState s) {
    if (s.missions.active == null) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.copyWith(missions: s.missions.copyWith(active: null, objectives: const [])));
  }

  /// Feeds events to the active mission. Returns only *new* follow-up events.
  ActionResult onEvents(FarmState s, List<FarmEvent> events) => _evaluate(s, events);

  ActionResult _evaluate(FarmState s, List<FarmEvent> events) {
    final level = active(s);
    if (level == null) return ActionResult(s);
    final progress = [...s.missions.objectives];
    while (progress.length < level.objectives.length) {
      progress.add(const ObjectiveProgress());
    }
    final out = <FarmEvent>[];
    var changed = false;
    for (var i = 0; i < level.objectives.length; i++) {
      final o = level.objectives[i];
      var p = progress[i];
      switch (o.type) {
        case ObjectiveType.haveItems:
          final n = o.targetId == null ? 0 : s.qty(o.targetId!).clamp(0, o.count);
          if (n != p.count) p = ObjectiveProgress(count: n);
        case ObjectiveType.buildUpgrade:
          final n = s.upgrades.contains(o.targetId) ? 1 : 0;
          if (n != p.count) p = ObjectiveProgress(count: n);
        default:
          for (final e in events) {
            if (p.count >= o.count || !matches(o, e)) continue;
            if (o.distinct) {
              final key = e.target ?? e.id ?? '';
              if (p.seen.contains(key)) continue;
              final seen = {...p.seen, key};
              p = ObjectiveProgress(count: seen.length, seen: seen);
            } else {
              p = ObjectiveProgress(count: (p.count + e.amount).clamp(0, o.count));
            }
          }
      }
      if (!identical(p, progress[i])) {
        changed = true;
        progress[i] = p;
        out.add(FarmEvent(EventType.objectiveProgressed, target: '${level.levelId}', id: '$i', amount: p.count, data: {'of': o.count, 'type': o.type.name}));
      }
    }
    var next = changed ? s.copyWith(missions: s.missions.copyWith(objectives: progress)) : s;
    final done = [for (var i = 0; i < level.objectives.length; i++) progress[i].count >= level.objectives[i].count].every((x) => x);
    if (!done) return ActionResult(next, out);
    final tx = Tx(next.copyWith(missions: next.missions.copyWith(completed: {...next.missions.completed, level.levelId}, active: null, objectives: const [])));
    tx.events.addAll(out);
    tx.emit(FarmEvent(EventType.missionCompleted, target: '${level.levelId}', amount: level.reward.coins, data: {'stars': level.reward.stars}));
    tx.apply(_f.rewards.grant(tx.state, 'mission:${level.levelId}', level.reward));
    return tx.result(next);
  }

  /// Does event [e] count toward objective [o]?
  bool matches(ObjectiveDef o, FarmEvent e) {
    if (!objectiveEvents[o.type]!.contains(e.type)) return false;
    final t = o.targetId;
    switch (o.type) {
      case ObjectiveType.careAction:
        if (t == 'fullCycle') return e.type == EventType.cycleCompleted;
        if (e.type != EventType.careAction || t == null) return e.type == EventType.careAction;
        final parts = t.split('@');
        if (e.data['action'] != parts[0]) return false;
        return parts.length < 2 || parts[1] == e.target;
      case ObjectiveType.ploughRows || ObjectiveType.seedRows || ObjectiveType.waterRows || ObjectiveType.harvestRows:
        if (e.data['task'] != _rowTask[o.type]) return false;
      case ObjectiveType.placeDecoration:
        return t == null || t == 'any' || t == e.target || (e.id?.startsWith('${t}_') ?? false);
      default:
        break;
    }
    return t == null || t == 'any' || t == e.target;
  }
}
