import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final f = services();
  FarmState at(int mission, {int coins = 500, int stars = 100}) =>
      f.newGame().copyWith(missions: MissionProgress(completed: {for (var i = 1; i < mission; i++) i}), wallet: Wallet(coins: coins, stars: stars));

  test('upgrade purchase: gates, cost and effects', () {
    rejected(f.decor.purchase(at(5), 'U02'), Rejection.locked, at(5));
    rejected(f.decor.purchase(at(8, coins: 10), 'U02'), Rejection.needCoins, at(8, coins: 10));
    rejected(f.decor.purchase(at(8, stars: 2), 'U02'), Rejection.needStars, at(8, stars: 2));
    final s = ok(f.decor.purchase(at(8), 'U02'));
    expect(s.wallet.coins, 460);
    expect(s.cropPlots.keys, containsAll(['vf_4', 'vf_5']));
    rejected(f.decor.purchase(s, 'U02'), Rejection.alreadyDone, s);
  });

  test('free upgrades can only be granted by missions', () {
    rejected(f.decor.purchase(at(41), 'U11'), Rejection.locked, at(41));
  });

  test('field, flower bed and hive expansions', () {
    expect(ok(f.decor.purchase(at(60), 'U13')).fieldRows.length, 4);
    expect(ok(f.decor.purchase(at(18), 'U07')).flowerBeds.length, 6);
    final bees = ok(f.unlocks.build(at(40), 'U10'));
    expect(bees.hives.length, 2);
    expect(bees.flowerBeds.keys.where((k) => k.startsWith('bee_')), hasLength(3));
  });

  test('decorations: buy once, move freely, slot tags enforced', () {
    var s = at(30);
    rejected(f.decor.place(s, 'pond_1', 'pine_tree'), Rejection.wrongItem, s);
    rejected(f.decor.place(s, 'garden_1', 'swing'), Rejection.locked, s);
    s = ok(f.decor.place(s, 'garden_1', 'pine_tree'));
    expect(s.wallet.coins, 480);
    s = ok(f.decor.place(s, 'garden_2', 'pine_tree'));
    expect(s.wallet.coins, 480, reason: 'owned decorations move for free');
    expect(s.decorations, {'garden_2': 'pine_tree'});
    s = ok(f.decor.remove(s, 'garden_2'));
    expect(s.ownedDecorations, contains('pine_tree'));
  });

  test('golden tractor must be earned', () {
    final s = at(100);
    rejected(f.decor.place(s, 'garden_1', 'golden_tractor'), Rejection.locked, s);
    final owned = s.copyWith(ownedDecorations: {'golden_tractor'});
    expect(ok(f.decor.place(owned, 'garden_1', 'golden_tractor')).wallet.coins, 500);
  });
}
