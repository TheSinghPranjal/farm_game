import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// The only code that changes `FarmState.inventory`. Invariant: every held
/// quantity is ≥ 1; removals are atomic (all or nothing).
class InventoryService {
  InventoryService(this._f);
  final FarmServices _f;

  bool has(FarmState s, Map<ItemId, int> items) => items.entries.every((e) => s.qty(e.key) >= e.value);

  Map<ItemId, int> missing(FarmState s, Map<ItemId, int> items) => {
        for (final e in items.entries)
          if (s.qty(e.key) < e.value) e.key: e.value - s.qty(e.key),
      };

  ActionResult add(FarmState s, Map<ItemId, int> items, {String? source}) {
    final inv = {...s.inventory};
    final discovered = {...s.discovered};
    final events = <FarmEvent>[];
    for (final e in items.entries) {
      if (e.value <= 0) continue;
      if (!_f.catalog.items.containsKey(e.key)) return _f.reject(s, Rejection.unknown);
      inv[e.key] = (inv[e.key] ?? 0) + e.value;
      events.add(FarmEvent(EventType.itemsAdded, target: e.key, id: source, amount: e.value));
      if (discovered.add(e.key)) events.add(FarmEvent(EventType.itemDiscovered, target: e.key));
    }
    return ActionResult(s.copyWith(inventory: inv, discovered: discovered), events);
  }

  ActionResult remove(FarmState s, Map<ItemId, int> items) {
    if (items.values.any((v) => v < 0)) return _f.reject(s, Rejection.unknown);
    if (!has(s, items)) return ActionResult.rejected(s, Rejection.missingItems);
    final inv = {...s.inventory};
    final events = <FarmEvent>[];
    for (final e in items.entries) {
      if (e.value == 0) continue;
      final left = inv[e.key]! - e.value;
      if (left <= 0) {
        inv.remove(e.key);
      } else {
        inv[e.key] = left;
      }
      events.add(FarmEvent(EventType.itemsRemoved, target: e.key, amount: e.value));
    }
    return ActionResult(s.copyWith(inventory: inv), events);
  }

  /// Tops inventory up so each item is at least the given quantity
  /// (mission `grantOnStart` safety net).
  ActionResult topUp(FarmState s, Map<ItemId, int> atLeast) =>
      add(s, {for (final e in atLeast.entries) if (s.qty(e.key) < e.value) e.key: e.value - s.qty(e.key)}, source: 'grant');
}
