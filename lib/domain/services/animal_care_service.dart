import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Data-driven animal care (ANIMAL_CARE_SPECIFICATION.md). Gentle by
/// design: no decay, no neglect; wrong tools only produce a head tilt.
class AnimalCareService {
  AnimalCareService(this._f);
  final FarmServices _f;

  static const shelterSweeps = 3;
  static const happinessPerStep = 20;
  static const honeyPerVisit = 20;
  static const _feeding = {CareAction.feed, CareAction.pourGrain, CareAction.prepareBowl};

  /// Mane decorations the horse accepts in its `decorate` step.
  static const decorateTools = {ToolId.ribbon, ToolId.flowerClip};

  AnimalSpeciesDef? species(FarmState s, String animalId) => _f.catalog.animals[s.animals[animalId]?.species];

  CareStepDef? currentStep(FarmState s, String animalId) {
    final a = s.animals[animalId];
    final sp = species(s, animalId);
    if (a == null || sp == null || a.mood == AnimalMood.productReady) return null;
    return a.step < sp.careSequence.length ? sp.careSequence[a.step] : null;
  }

  ActionResult? _guard(FarmState s, String animalId) {
    if (!s.isUnlocked(UnlockKind.location, 'barn')) return ActionResult.rejected(s, Rejection.locked);
    if (species(s, animalId) == null) return _f.reject(s, Rejection.unknown);
    return null;
  }

  /// One repetition of the current care step with [tool].
  ActionResult performCareGesture(FarmState s, String animalId, ToolId tool) {
    final g = _guard(s, animalId);
    if (g != null) return g;
    final a = s.animals[animalId]!;
    if (a.mood == AnimalMood.productReady) return ActionResult.rejected(s, Rejection.notReady);
    final step = currentStep(s, animalId);
    if (step == null) return ActionResult.rejected(s, Rejection.notReady);
    if (step.isAuto) return ActionResult.rejected(s, Rejection.notReady);
    final okTool = step.action == CareAction.decorate ? decorateTools.contains(tool) : step.tool == tool;
    if (!okTool) return ActionResult.rejected(s, Rejection.wrongTool);
    final reps = a.reps + 1;
    var next = a.copyWith(reps: reps, mood: _feeding.contains(step.action) ? AnimalMood.eating : AnimalMood.caring);
    if (step.action == CareAction.decorate) next = next.copyWith(decoration: tool.name);
    final tx = Tx(s.withAnimal(next));
    tx.emit(FarmEvent(EventType.careRep, target: a.species, id: animalId, amount: reps, data: {'action': step.action.name, 'of': step.reps}));
    if (reps >= step.reps) tx.apply(_completeStep(tx.state, animalId));
    return tx.result(s);
  }

  /// Completes an automatic step (eating animation) — called by the scene.
  ActionResult advanceAuto(FarmState s, String animalId) {
    final g = _guard(s, animalId);
    if (g != null) return g;
    final step = currentStep(s, animalId);
    if (step == null || !step.isAuto) return ActionResult.rejected(s, Rejection.notReady);
    return _completeStep(s, animalId);
  }

  ActionResult _completeStep(FarmState s, String animalId) {
    final a = s.animals[animalId]!;
    final sp = species(s, animalId)!;
    final step = sp.careSequence[a.step];
    final tx = Tx(s);
    tx.emit(FarmEvent(EventType.careAction, target: a.species, id: animalId, data: {'action': step.action.name}));
    final firstFeed = sp.careSequence.indexWhere((c) => _feeding.contains(c.action));
    if (a.step == firstFeed) tx.emit(FarmEvent(EventType.animalFed, target: a.species, id: animalId));
    final nextIndex = a.step + 1;
    var next = a.copyWith(happiness: a.happiness + happinessPerStep, reps: 0);
    if (nextIndex < sp.careSequence.length) {
      next = next.copyWith(step: nextIndex, mood: sp.careSequence[nextIndex].isAuto ? AnimalMood.eating : AnimalMood.caring);
      tx.state = tx.state.withAnimal(next);
    } else if (sp.productItem != null) {
      tx.state = tx.state.withAnimal(next.copyWith(step: nextIndex, mood: AnimalMood.productReady, productsWaiting: sp.productQuantity));
      tx.emit(FarmEvent(EventType.productReady, target: sp.productItem, id: animalId, amount: sp.productQuantity));
    } else {
      tx.state = tx.state.withAnimal(next);
      tx.apply(_finishCycle(tx.state, animalId));
    }
    return tx.result(s);
  }

  ActionResult _finishCycle(FarmState s, String animalId) {
    final a = s.animals[animalId]!;
    final sp = species(s, animalId)!;
    final tx = Tx(s.withAnimal(a.copyWith(step: 0, reps: 0, mood: AnimalMood.happy, productsWaiting: 0, cycles: a.cycles + 1)));
    tx.emit(FarmEvent(EventType.cycleCompleted, target: a.species, id: animalId, amount: a.cycles + 1));
    if (sp.stickerId != null || sp.firstCycleCoins > 0) {
      tx.apply(_f.rewards.grant(tx.state, 'care:$animalId:first', Reward(coins: sp.firstCycleCoins, stickerId: sp.stickerId)));
    }
    return tx.result(s);
  }

  /// Collects the waiting product, finishing the cycle.
  ActionResult collectProduct(FarmState s, String animalId) {
    final g = _guard(s, animalId);
    if (g != null) return g;
    final a = s.animals[animalId]!;
    final sp = species(s, animalId)!;
    if (a.mood != AnimalMood.productReady || sp.productItem == null) return ActionResult.rejected(s, Rejection.notReady);
    final tx = Tx(s);
    tx.apply(_f.inventory.add(s, {sp.productItem!: a.productsWaiting}, source: animalId));
    tx.emit(FarmEvent(EventType.productCollected, target: sp.productItem, id: animalId, amount: a.productsWaiting));
    tx.apply(_finishCycle(tx.state, animalId));
    return tx.result(s);
  }

  /// Happy celebration finished → animal waits for its next cycle.
  ActionResult settle(FarmState s, String animalId) {
    final a = s.animals[animalId];
    if (a == null) return _f.reject(s, Rejection.unknown);
    if (a.mood != AnimalMood.happy) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.withAnimal(a.copyWith(mood: AnimalMood.hungry)));
  }

  /// Ordered care tasks for UI and tutorials.
  List<({CareAction action, ToolId? tool, bool done})> tasksFor(FarmState s, String animalId) {
    final a = s.animals[animalId];
    final sp = species(s, animalId);
    if (a == null || sp == null) return const [];
    return [
      for (var i = 0; i < sp.careSequence.length; i++)
        (action: sp.careSequence[i].action, tool: sp.careSequence[i].tool, done: i < a.step || a.mood == AnimalMood.productReady),
    ];
  }

  /// One broom sweep in a shelter (coop, sheep_shelter, stable).
  ActionResult cleanShelter(FarmState s, String shelterId, ToolId tool) {
    if (!_f.catalog.shelters.contains(shelterId)) return _f.reject(s, Rejection.unknown);
    final owner = _f.catalog.animals.values.where((a) => a.shelterId == shelterId).map((a) => a.id);
    if (!s.isUnlocked(UnlockKind.location, 'barn') || !owner.any(s.animals.containsKey)) return ActionResult.rejected(s, Rejection.locked);
    if (tool != ToolId.broom) return ActionResult.rejected(s, Rejection.wrongTool);
    final sweeps = (s.shelterCleaning[shelterId] ?? 0) + 1;
    if (sweeps < shelterSweeps) {
      return ActionResult(s.copyWith(shelterCleaning: {...s.shelterCleaning, shelterId: sweeps}), [
        FarmEvent(EventType.careRep, target: shelterId, amount: sweeps, data: const {'action': 'cleanHome', 'of': shelterSweeps}),
      ]);
    }
    return ActionResult(s.copyWith(shelterCleaning: {...s.shelterCleaning}..remove(shelterId)), [
      FarmEvent(EventType.shelterCleaned, target: shelterId),
      FarmEvent(EventType.careAction, target: shelterId, id: shelterId, data: const {'action': 'cleanHome'}),
    ]);
  }

  // ------------------------------------------------------------ pond & bees

  bool _pondOpen(FarmState s) => s.isUnlocked(UnlockKind.location, 'pond_bees');

  ActionResult scoopFishFeed(FarmState s) {
    if (!_pondOpen(s)) return ActionResult.rejected(s, Rejection.locked);
    if (s.pond.fishFeedHeld >= PondState.maxFeed) return ActionResult.rejected(s, Rejection.full);
    return ActionResult(s.copyWith(pond: s.pond.copyWith(fishFeedHeld: s.pond.fishFeedHeld + 1)), [
      FarmEvent(EventType.fishFeedScooped, amount: s.pond.fishFeedHeld + 1),
    ]);
  }

  ActionResult feedFish(FarmState s) {
    if (!_pondOpen(s)) return ActionResult.rejected(s, Rejection.locked);
    if (s.pond.fishFeedHeld <= 0) return ActionResult.rejected(s, Rejection.notReady);
    final p = s.pond;
    return ActionResult(
      s.copyWith(pond: p.copyWith(fishFeedHeld: p.fishFeedHeld - 1, fishHappiness: (p.fishHappiness + 10).clamp(40, 100), timesFed: p.timesFed + 1)),
      [const FarmEvent(EventType.fishFed, target: 'koi')],
    );
  }

  /// A bee visits a blooming flower in [bedId] and brings nectar to the hive.
  ActionResult tickHive(FarmState s, String hiveId, String bedId) {
    if (!_pondOpen(s)) return ActionResult.rejected(s, Rejection.locked);
    final h = s.hives[hiveId];
    final bed = s.flowerBeds[bedId];
    if (h == null || bed == null) return _f.reject(s, Rejection.unknown);
    if (bed.stage != FlowerStage.bloom) return ActionResult.rejected(s, Rejection.notReady);
    if (h.ready) return ActionResult.rejected(s, Rejection.full);
    final next = h.copyWith(fill: h.fill + honeyPerVisit);
    return ActionResult(s.withHive(next), [
      FarmEvent(EventType.hiveTicked, id: hiveId, amount: next.fill),
      if (next.ready) FarmEvent(EventType.hiveFilled, id: hiveId),
    ]);
  }

  ActionResult collectHoney(FarmState s, String hiveId) {
    if (!_pondOpen(s)) return ActionResult.rejected(s, Rejection.locked);
    final h = s.hives[hiveId];
    if (h == null) return _f.reject(s, Rejection.unknown);
    if (!h.ready) return ActionResult.rejected(s, Rejection.notReady);
    final tx = Tx(s.withHive(h.copyWith(fill: 0)));
    tx.apply(_f.inventory.add(tx.state, {'honey': 1}, source: hiveId));
    tx.emit(FarmEvent(EventType.honeyCollected, target: 'honey', id: hiveId));
    return tx.result(s);
  }

  /// Animals mid-`eating` (automatic step) move on to their next step.
  FarmState resolveInterrupted(FarmState s) {
    var next = s;
    for (final id in s.animals.keys) {
      final step = currentStep(next, id);
      if (step != null && step.isAuto) {
        final r = _completeStep(next, id);
        if (r.ok) next = r.state;
      }
    }
    return next;
  }
}
