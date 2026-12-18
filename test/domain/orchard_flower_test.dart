import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/core/farm_event.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final f = services();
  final base = everythingUnlocked(f);

  FarmState toFruiting(FarmState s, String plant) {
    s = ok(f.orchard.water(s, plant));
    while (s.orchard[plant]!.dryLeaves > 0) {
      s = ok(f.orchard.removeDryLeaf(s, plant));
    }
    s = ok(f.orchard.advance(s, plant));
    return ok(f.orchard.advance(s, plant));
  }

  test('apple tree: water, dry leaves block blossom, then 5 pickable apples', () {
    var s = ok(f.orchard.water(base, 'apple'));
    expect(s.orchard['apple']!.dryLeaves, inInclusiveRange(1, 3));
    rejected(f.orchard.advance(s, 'apple'), Rejection.notReady, s);
    s = toFruiting(base, 'apple');
    expect(s.orchard['apple']!.ripeSlots, {0, 1, 2, 3, 4});
    for (var i = 0; i < 5; i++) {
      final r = f.orchard.pickFruit(s, 'apple', i);
      expect(hasEvent(r, EventType.fruitPicked, target: 'apple'), isTrue);
      s = ok(r);
    }
    expect(s.qty('apple'), 5);
    expect(s.orchard['apple']!.stage, TreeStage.picked);
    s = ok(f.orchard.reset(s, 'apple'));
    expect(s.orchard['apple']!.stage, TreeStage.thirsty);
    expect(s.orchard['apple']!.cycles, 1);
  });

  test('picking an empty slot or an unripe tree is rejected', () {
    rejected(f.orchard.pickFruit(base, 'apple', 0), Rejection.notReady, base);
    var s = toFruiting(base, 'strawberry');
    s = ok(f.orchard.pickFruit(s, 'strawberry', 2));
    rejected(f.orchard.pickFruit(s, 'strawberry', 2), Rejection.alreadyDone, s);
  });

  test('Big Baskets gives one extra fruit per cycle', () {
    final s = toFruiting(ok(f.unlocks.build(base, 'U06')), 'orange');
    expect(s.orchard['orange']!.ripeSlots.length, 6);
  });

  test('orchard expansion adds a second apple tree', () {
    final s = ok(f.unlocks.build(base, 'U05'));
    expect(s.orchard['apple_2']!.fruitId, 'apple');
  });

  test('orchard resolves forward', () {
    final s = ok(f.orchard.water(base, 'apple'));
    expect(f.orchard.resolveInterrupted(s).orchard['apple']!.stage, TreeStage.fruiting);
  });

  test('flowers bloom, three cut blooms tie one bouquet', () {
    var s = base;
    for (final bed in ['fg_0', 'fg_1', 'fg_2']) {
      s = ok(f.flowers.plant(s, bed, 'tulip'));
      s = ok(f.flowers.water(s, bed));
      s = ok(f.flowers.advance(s, bed));
      s = ok(f.flowers.advance(s, bed));
      expect(s.flowerBeds[bed]!.stage, FlowerStage.bloom);
      s = ok(f.flowers.cutBloom(s, bed));
    }
    final r = f.flowers.tieBouquet(s);
    s = ok(r);
    expect(s.qty('bouquet'), 1);
    expect(s.cutBlooms, 0);
    expect(hasEvent(r, EventType.bouquetCollected), isTrue);
    rejected(f.flowers.tieBouquet(s), Rejection.notReady, s);
    // A cut bed can be replanted.
    expect(ok(f.flowers.plant(s, 'fg_0', 'rose')).flowerBeds['fg_0']!.stage, FlowerStage.planted);
  });

  test('flower bed rejections', () {
    rejected(f.flowers.water(base, 'fg_0'), Rejection.notReady, base);
    rejected(f.flowers.cutBloom(base, 'fg_0'), Rejection.notReady, base);
    final s = ok(f.flowers.plant(base, 'fg_0', 'daisy'));
    rejected(f.flowers.plant(s, 'fg_0', 'daisy'), Rejection.alreadyDone, s);
  });
}
