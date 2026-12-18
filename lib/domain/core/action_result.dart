import '../state/farm_state.dart';
import 'farm_event.dart';

/// Gentle reasons an action did not happen. The UI turns each into a hint
/// animation and voice line — never an error dialog (ARCHITECTURE.md §12).
enum Rejection {
  notReady,
  wrongTool,
  wrongItem,
  missingItems,
  locked,
  alreadyDone,
  full,
  needCoins,
  needStars,

  /// Programming error (unknown id). Asserted in debug, harmless in release.
  unknown,
}

/// Outcome of a domain action: either a new state plus events, or a
/// [Rejection] with the state unchanged.
class ActionResult {
  const ActionResult(this.state, [this.events = const []]) : rejection = null;
  const ActionResult.rejected(this.state, Rejection this.rejection) : events = const [];

  final FarmState state;
  final List<FarmEvent> events;
  final Rejection? rejection;

  bool get ok => rejection == null;

  /// Chains another action on success, concatenating events.
  ActionResult then(ActionResult Function(FarmState s) next) {
    if (!ok) return this;
    final r = next(state);
    if (!r.ok) return ActionResult.rejected(r.state, r.rejection!);
    return ActionResult(r.state, [...events, ...r.events]);
  }

  ActionResult withEvents(List<FarmEvent> more) => ok ? ActionResult(state, [...events, ...more]) : this;
}

/// Accumulates state + events across several sub-steps inside one service
/// call; any rejection aborts the whole action atomically.
class Tx {
  Tx(this.state);

  FarmState state;
  final List<FarmEvent> events = [];

  /// Applies [r]; returns false (and keeps the rejection) if it was rejected.
  Rejection? rejection;

  bool apply(ActionResult r) {
    if (!r.ok) {
      rejection = r.rejection;
      return false;
    }
    state = r.state;
    events.addAll(r.events);
    return true;
  }

  void emit(FarmEvent e) => events.add(e);

  ActionResult result(FarmState original) =>
      rejection != null ? ActionResult.rejected(original, rejection!) : ActionResult(state, events);
}
