import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Workshop recipe sessions (PRODUCT_PROCESSING_SPECIFICATION.md).
/// Ingredients are reserved (removed) at start and refunded on cancel.
class ProcessingService {
  ProcessingService(this._f);
  final FarmServices _f;

  /// Stations that need an upgrade before they work.
  static const stationUpgrade = {'mill': 'U11'};

  Rejection? _gate(FarmState s, String recipeId) {
    final r = _f.catalog.recipes[recipeId];
    if (r == null) return Rejection.unknown;
    if (!s.isUnlocked(UnlockKind.location, 'workshop') || !s.isUnlocked(UnlockKind.recipe, recipeId)) return Rejection.locked;
    final up = stationUpgrade[r.station];
    if (up != null && !s.upgrades.contains(up)) return Rejection.locked;
    return null;
  }

  bool canMake(FarmState s, String recipeId) =>
      _gate(s, recipeId) == null && _f.inventory.has(s, _f.catalog.recipes[recipeId]!.inputs);

  Map<ItemId, int> missingFor(FarmState s, String recipeId) {
    final r = _f.catalog.recipes[recipeId];
    return r == null ? const {} : _f.inventory.missing(s, r.inputs);
  }

  ProcessStepDef? currentStep(FarmState s) {
    final p = s.processing;
    final r = _f.catalog.recipes[p?.recipeId];
    if (p == null || r == null || p.stepIndex >= r.steps.length) return null;
    return r.steps[p.stepIndex];
  }

  ActionResult start(FarmState s, String recipeId) {
    final gate = _gate(s, recipeId);
    if (gate != null) return gate == Rejection.unknown ? _f.reject(s, gate) : ActionResult.rejected(s, gate);
    if (s.processing != null) return ActionResult.rejected(s, s.processing!.recipeId == recipeId ? Rejection.alreadyDone : Rejection.notReady);
    final r = _f.catalog.recipes[recipeId]!;
    final tx = Tx(s);
    if (!tx.apply(_f.inventory.remove(s, r.inputs))) return tx.result(s);
    tx.state = tx.state.copyWith(processing: ProcessingSession(recipeId: recipeId, reserved: r.inputs));
    tx.emit(FarmEvent(EventType.processingStarted, target: recipeId));
    return tx.result(s);
  }

  /// One repetition of the current step; finishing the last step makes the product.
  ActionResult performStepGesture(FarmState s) {
    final p = s.processing;
    if (p == null) return ActionResult.rejected(s, Rejection.notReady);
    final r = _f.catalog.recipes[p.recipeId];
    if (r == null) return _f.reject(s, Rejection.unknown);
    final step = r.steps[p.stepIndex];
    final reps = p.reps + 1;
    final events = [FarmEvent(EventType.processingRep, target: r.id, amount: reps, data: {'step': p.stepIndex, 'action': step.action, 'of': step.reps})];
    if (reps < step.reps) return ActionResult(s.copyWith(processing: p.copyWith(reps: reps)), events);
    events.add(FarmEvent(EventType.processingStepDone, target: r.id, amount: p.stepIndex + 1, data: {'action': step.action, 'of': r.steps.length}));
    if (p.stepIndex + 1 < r.steps.length) {
      return ActionResult(s.copyWith(processing: p.copyWith(stepIndex: p.stepIndex + 1, reps: 0)), events);
    }
    final tx = Tx(s.copyWith(processing: null));
    tx.events.addAll(events);
    tx.apply(_f.inventory.add(tx.state, {r.output: r.outputQuantity}, source: 'workshop'));
    tx.emit(FarmEvent(EventType.productMade, target: r.output, amount: r.outputQuantity, data: {'recipe': r.id}));
    return tx.result(s);
  }

  /// Back button: reserved ingredients return to inventory exactly.
  ActionResult cancel(FarmState s) {
    final p = s.processing;
    if (p == null) return ActionResult.rejected(s, Rejection.alreadyDone);
    final tx = Tx(s.copyWith(processing: null));
    tx.apply(_f.inventory.add(tx.state, {for (final e in p.reserved.entries) if (_f.catalog.items.containsKey(e.key)) e.key: e.value}, source: 'refund'));
    tx.emit(FarmEvent(EventType.processingCancelled, target: p.recipeId));
    return tx.result(s);
  }
}
