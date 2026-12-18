import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Grants coins, stars, stickers and unlocks exactly once per reward key
/// (`mission:<id>`, `order:<id>`, `care:<animal>:first`).
class RewardService {
  RewardService(this._f);
  final FarmServices _f;

  bool claimed(FarmState s, String key) => s.rewardLedger.contains(key);

  /// Granting an already-claimed key is a successful no-op.
  ActionResult grant(FarmState s, String key, Reward reward) {
    if (claimed(s, key)) return ActionResult(s);
    final tx = Tx(s.copyWith(
      rewardLedger: {...s.rewardLedger, key},
      wallet: s.wallet.copyWith(coins: s.wallet.coins + reward.coins, stars: s.wallet.stars + reward.stars),
    ));
    tx.emit(FarmEvent(EventType.rewardGranted, target: key, amount: reward.coins, data: {'stars': reward.stars}));
    if (reward.stickerId != null && !tx.state.stickers.contains(reward.stickerId)) {
      tx.state = tx.state.copyWith(stickers: {...tx.state.stickers, reward.stickerId!});
      tx.emit(FarmEvent(EventType.stickerEarned, target: reward.stickerId));
    }
    for (final u in reward.unlocks) {
      if (!tx.apply(_f.unlocks.apply(tx.state, u))) break;
    }
    return tx.result(s);
  }

  /// Plain coin gift (Grandpa helps) — not ledger-keyed.
  ActionResult addCoins(FarmState s, int coins, {String reason = 'gift'}) {
    if (coins <= 0) return ActionResult(s);
    return ActionResult(s.copyWith(wallet: s.wallet.copyWith(coins: s.wallet.coins + coins)), [
      FarmEvent(EventType.grandpaHelped, target: reason, amount: coins),
    ]);
  }
}
