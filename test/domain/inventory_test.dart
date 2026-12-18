import 'dart:math';

import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/core/farm_event.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final f = services();

  test('add stores quantities and discovers new items once', () {
    var s = f.newGame();
    final r = f.inventory.add(s, {'carrot': 3});
    s = ok(r);
    expect(s.qty('carrot'), 3);
    expect(hasEvent(r, EventType.itemDiscovered, target: 'carrot'), isTrue);
    final r2 = f.inventory.add(s, {'carrot': 2});
    expect(ok(r2).qty('carrot'), 5);
    expect(hasEvent(r2, EventType.itemDiscovered), isFalse);
  });

  test('remove is atomic across several items', () {
    final s = ok(f.inventory.add(f.newGame(), {'milk': 2, 'egg': 1}));
    rejected(f.inventory.remove(s, {'milk': 1, 'egg': 2}), Rejection.missingItems, s);
    final after = ok(f.inventory.remove(s, {'milk': 2, 'egg': 1}));
    expect(after.inventory, isEmpty, reason: 'zero quantities are removed, never stored');
  });

  test('topUp only adds what is missing', () {
    final s = ok(f.inventory.add(f.newGame(), {'apple': 2}));
    final t = ok(f.inventory.topUp(s, {'apple': 3, 'orange': 3}));
    expect(t.qty('apple'), 3);
    expect(t.qty('orange'), 3);
  });

  test('random add/remove sequences never go negative', () {
    final rnd = Random(7);
    final items = ['carrot', 'apple', 'milk', 'bread'];
    var s = f.newGame();
    for (var i = 0; i < 2000; i++) {
      final item = items[rnd.nextInt(items.length)];
      final n = 1 + rnd.nextInt(4);
      final r = rnd.nextBool() ? f.inventory.add(s, {item: n}) : f.inventory.remove(s, {item: n});
      s = r.state;
      expect(s.inventory.values.every((v) => v >= 1), isTrue);
    }
  });
}
