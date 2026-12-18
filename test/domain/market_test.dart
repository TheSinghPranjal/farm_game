import 'dart:math';

import 'package:farm_game/domain/catalog/definitions.dart';
import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/core/farm_event.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

final _levels = [
  {
    'levelId': 1, 'title': 'First Customer', 'chapter': 4, 'location': 'market',
    'objectives': [{'type': 'completeOrder', 'count': 1}],
    'orders': [{'customer': 'little_panda', 'lines': [{'want': 'carrot', 'qty': 2}, {'want': 'milk_bottle', 'qty': 1}]}],
    'reward': {'coins': 40, 'stars': 1},
  },
  {
    'levelId': 2, 'title': 'Truck', 'chapter': 5, 'location': 'tractor_field', 'unlockConditions': {'afterLevel': 1},
    'objectives': [{'type': 'loadCargo', 'count': 3}, {'type': 'deliver', 'count': 1}],
    'orders': [{'customer': 'mr_fox', 'delivery': true, 'lines': [{'want': 'potato', 'qty': 3}]}],
    'reward': {'coins': 45, 'stars': 1},
  },
  {
    'levelId': 3, 'title': 'Sort', 'chapter': 6, 'location': 'market', 'unlockConditions': {'afterLevel': 2},
    'objectives': [{'type': 'sortCrates', 'count': 4}],
    'orders': [{'customer': 'grandpa', 'sorting': true, 'lines': [{'want': 'category:fruit', 'qty': 2}, {'want': 'category:veg', 'qty': 2}]}],
    'reward': {'coins': 40, 'stars': 1},
  },
];

void main() {
  final f = services(levels: _levels);
  final base = f.inventory.add(everythingUnlocked(f), {'carrot': 5, 'milk_bottle': 2, 'apple': 4, 'potato': 4, 'tomato': 1, 'strawberry': 1}).state;

  FarmState startOrder(int level) => ok(f.progression.start(base, level));

  test('scripted order is created with its mission', () {
    final s = startOrder(1);
    final o = s.orders['L1_0']!;
    expect(o.customerId, 'little_panda');
    expect(o.status, OrderStatus.waiting);
  });

  test('correct items fill, wrong and overfill are rejected with inventory unchanged', () {
    var s = startOrder(1);
    rejected(f.market.placeItem(s, 'L1_0', 'apple'), Rejection.wrongItem, s);
    s = ok(f.market.placeItem(s, 'L1_0', 'carrot'));
    expect(s.qty('carrot'), 4);
    expect(s.orders['L1_0']!.status, OrderStatus.filling);
    s = ok(f.market.placeItem(s, 'L1_0', 'carrot'));
    rejected(f.market.placeItem(s, 'L1_0', 'carrot'), Rejection.full, s);
    final r = f.market.placeItem(s, 'L1_0', 'milk_bottle');
    expect(hasEvent(r, EventType.orderFilled), isTrue);
    expect(ok(r).orders['L1_0']!.status, OrderStatus.filled);
  });

  test('handing over completes the order and the mission, reward once', () {
    var s = startOrder(1);
    for (final i in ['carrot', 'carrot', 'milk_bottle']) {
      s = ok(f.market.placeItem(s, 'L1_0', i));
    }
    final coins = s.wallet.coins;
    final r = f.run(s, (f, s) => f.market.handOver(s, 'L1_0'));
    s = ok(r);
    expect(hasEvent(r, EventType.missionCompleted, target: '1'), isTrue);
    expect(s.wallet.coins, coins + 40, reason: 'scripted orders are paid by the mission reward only');
    expect(s.rewardLedger, contains('mission:1'));
    // Completing again is a no-op, also after a save/restore.
    final restored = FarmState.fromJson(s.toJson());
    rejected(f.market.complete(restored, 'L1_0'), Rejection.alreadyDone, restored);
    expect(ok(f.rewards.grant(restored, 'mission:1', const Reward(coins: 40))).wallet.coins, restored.wallet.coins);
  });

  test('removing an item returns it to inventory', () {
    var s = ok(f.market.placeItem(startOrder(1), 'L1_0', 'carrot'));
    s = ok(f.market.removeItem(s, 'L1_0', 'carrot'));
    expect(s.qty('carrot'), 5);
    expect(s.orders['L1_0']!.status, OrderStatus.waiting);
  });

  test('delivery: load crates, drive, arrive, complete', () {
    var s = ok(f.progression.start(base.copyWith(missions: const MissionProgress(completed: {1})), 2));
    s = ok(f.vehicles.select(s, 'farm_truck'));
    for (var i = 0; i < 3; i++) {
      s = ok(f.run(s, (f, s) => f.vehicles.loadCargo(s, 'L2_0', 'potato')));
    }
    expect(s.orders['L2_0']!.status, OrderStatus.filled);
    s = ok(f.vehicles.startTask(s, VehicleTask.deliver, orderId: 'L2_0', routeId: 'market'));
    expect(s.orders['L2_0']!.status, OrderStatus.loaded);
    s = ok(f.vehicles.reportProgress(s, 1));
    final r = f.run(s, (f, s) => f.vehicles.completeRow(s));
    expect(hasEvent(r, EventType.orderDelivered), isTrue);
    expect(hasEvent(r, EventType.missionCompleted, target: '2'), isTrue);
    expect(ok(r).orders.containsKey('L2_0'), isFalse);
  });

  test('leaving mid-delivery keeps the loaded crates', () {
    var s = ok(f.progression.start(base.copyWith(missions: const MissionProgress(completed: {1})), 2));
    s = ok(f.vehicles.select(s, 'farm_truck'));
    for (var i = 0; i < 3; i++) {
      s = ok(f.vehicles.loadCargo(s, 'L2_0', 'potato'));
    }
    s = ok(f.vehicles.startTask(s, VehicleTask.deliver, orderId: 'L2_0'));
    s = ok(f.vehicles.endSession(s));
    expect(s.orders['L2_0']!.status, OrderStatus.filled);
    expect(s.orders['L2_0']!.basketTotals, {'potato': 3});
  });

  test('sorting crates: items must go in the right crate', () {
    var s = ok(f.progression.start(base.copyWith(missions: const MissionProgress(completed: {1, 2})), 3));
    rejected(f.market.placeItem(s, 'L3_0', 'carrot', line: 0), Rejection.wrongItem, s);
    final r = f.run(s, (f, s) => f.market.placeItem(s, 'L3_0', 'apple', line: 0));
    expect(hasEvent(r, EventType.itemSorted), isTrue);
    s = ok(r);
    for (final (item, line) in [('apple', 0), ('carrot', 1), ('potato', 1)]) {
      s = ok(f.run(s, (f, s) => f.market.placeItem(s, 'L3_0', item, line: line)));
    }
    expect(s.missions.completed, contains(3));
  });

  test('generated orders only use items in stock and pay sell prices + bonus', () {
    final rnd = Random(3);
    final items = base.inventory.keys.toList();
    for (var trial = 0; trial < 200; trial++) {
      final inv = {for (final i in items) if (rnd.nextBool()) i: 1 + rnd.nextInt(5)};
      var s = base.copyWith(inventory: inv, marketDay: MarketDayState(counter: trial));
      final r = f.market.generate(s);
      s = ok(r);
      final o = s.orders.values.single;
      for (final l in o.lines) {
        expect(s.qty(l.want), greaterThanOrEqualTo(l.quantity), reason: 'trial $trial: ${l.want}');
      }
      final expected = o.lines.fold(0, (a, l) => a + f.catalog.sellPrice(l.want) * l.quantity) + 5;
      expect(o.reward.coins, expected);
    }
  });

  test('generation is deterministic for the same counter', () {
    final a = ok(f.market.generate(base)).orders.values.single;
    final b = ok(f.market.generate(base)).orders.values.single;
    expect(a, b);
  });

  test('empty shelves: Grandpa brings a gift crate first', () {
    final s = base.copyWith(inventory: const {});
    final r = f.market.generate(s);
    expect(hasEvent(r, EventType.giftCrate), isTrue);
    expect(ok(r).orders, hasLength(1));
  });

  test('generated order reward is granted once; market spots limit open orders', () {
    var s = ok(f.market.generate(base));
    rejected(f.market.generate(s), Rejection.full, s);
    final o = s.orders.values.single;
    for (var i = 0; i < o.lines.length; i++) {
      for (var n = 0; n < o.lines[i].quantity; n++) {
        s = ok(f.market.placeItem(s, o.orderId, o.lines[i].want));
      }
    }
    final coins = s.wallet.coins;
    s = ok(f.market.handOver(s, o.orderId));
    expect(s.wallet.coins, coins + o.reward.coins);
    expect(s.rewardLedger, contains('order:${o.orderId}'));
    rejected(f.market.complete(s, o.orderId), Rejection.alreadyDone, s);
  });

  test('Market Day coins are capped at 200 per session', () {
    var s = base.copyWith(marketDay: const MarketDayState(sessionCoins: 195));
    s = ok(f.market.generate(s));
    final o = s.orders.values.single;
    for (var i = 0; i < o.lines.length; i++) {
      for (var n = 0; n < o.lines[i].quantity; n++) {
        s = ok(f.market.placeItem(s, o.orderId, o.lines[i].want));
      }
    }
    final coins = s.wallet.coins;
    s = ok(f.market.handOver(s, o.orderId));
    expect(s.wallet.coins, coins + 5);
    expect(s.marketDay.sessionCoins, 200);
  });

  test('abandon refunds the basket', () {
    var s = ok(f.market.generate(base));
    final o = s.orders.values.single;
    s = ok(f.market.placeItem(s, o.orderId, o.lines.first.want));
    s = ok(f.market.abandon(s, o.orderId));
    expect(s.inventory, base.inventory);
    expect(s.orders, isEmpty);
  });

  test('colour orders accept any matching item', () {
    final c = f.catalog;
    expect(['tomato', 'apple', 'strawberry'].every((i) => c.matches('colour:red', i)), isTrue);
  });
}
