import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Farm upgrades (renovations, expansions) and slot-based decorations.
class DecorationService {
  DecorationService(this._f);
  final FarmServices _f;

  /// Content gates use the mission the child is on (highest completed + 1).
  int _reached(FarmState s) => s.missions.highestCompleted + 1;

  bool canPurchase(FarmState s, String upgradeId) => _purchaseRejection(s, upgradeId) == null;

  Rejection? _purchaseRejection(FarmState s, String upgradeId) {
    final u = _f.catalog.upgrades[upgradeId];
    if (u == null) return Rejection.unknown;
    if (s.upgrades.contains(upgradeId)) return Rejection.alreadyDone;
    final missionWantsIt = _f.progression.active(s)?.objectives.any((o) => o.type == ObjectiveType.buildUpgrade && o.targetId == upgradeId) ?? false;
    if (u.grantOnly || (_reached(s) < u.availableFrom && !missionWantsIt)) return Rejection.locked;
    if (s.wallet.stars < u.starsRequired) return Rejection.needStars;
    if (s.wallet.coins < u.coinCost) return Rejection.needCoins;
    return null;
  }

  ActionResult purchase(FarmState s, String upgradeId) {
    final why = _purchaseRejection(s, upgradeId);
    if (why == Rejection.unknown) return _f.reject(s, why!);
    if (why != null) return ActionResult.rejected(s, why);
    final u = _f.catalog.upgrades[upgradeId]!;
    return _f.unlocks.build(s.copyWith(wallet: s.wallet.copyWith(coins: s.wallet.coins - u.coinCost)), upgradeId);
  }

  bool canPlace(FarmState s, String slotId, String decorationId) {
    final r = place(s, slotId, decorationId);
    return r.ok;
  }

  /// Buys (first time) and places [decorationId] in [slotId]. An owned
  /// decoration placed elsewhere moves; a slot's previous decoration stays owned.
  ActionResult place(FarmState s, String slotId, String decorationId) {
    final slot = _f.catalog.slots[slotId];
    final d = _f.catalog.decorations[decorationId];
    if (slot == null || d == null) return _f.reject(s, Rejection.unknown);
    if (!d.tags.contains(slot.tag)) return ActionResult.rejected(s, Rejection.wrongItem);
    if (s.decorations[slotId] == decorationId) return ActionResult.rejected(s, Rejection.alreadyDone);
    final owned = s.ownedDecorations.contains(decorationId);
    if (!owned) {
      if (d.coinCost == 0 || _reached(s) < d.unlockLevel) return ActionResult.rejected(s, Rejection.locked);
      if (s.wallet.coins < d.coinCost) return ActionResult.rejected(s, Rejection.needCoins);
    }
    final placed = {...s.decorations}..removeWhere((k, v) => v == decorationId);
    placed[slotId] = decorationId;
    return ActionResult(
      s.copyWith(
        decorations: placed,
        ownedDecorations: {...s.ownedDecorations, decorationId},
        wallet: owned ? s.wallet : s.wallet.copyWith(coins: s.wallet.coins - d.coinCost),
      ),
      [FarmEvent(EventType.decorationPlaced, target: decorationId, id: slotId, data: {'bought': !owned})],
    );
  }

  ActionResult remove(FarmState s, String slotId) {
    final d = s.decorations[slotId];
    if (d == null) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.copyWith(decorations: {...s.decorations}..remove(slotId)), [FarmEvent(EventType.decorationRemoved, target: d, id: slotId)]);
  }
}
