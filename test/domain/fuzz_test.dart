import 'dart:convert';
import 'dart:math';

import 'package:farm_game/domain/catalog/definitions.dart';
import 'package:farm_game/domain/services/farm_services.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// 10,000 random valid/invalid actions: nothing throws, invariants hold and
/// saves round-trip (TESTING_STRATEGY.md §4.3).
void main() {
  final f = services();

  test('random actions keep every invariant', () {
    final rnd = Random(42);
    final c = f.catalog;
    T pick<T>(Iterable<T> xs) => xs.elementAt(rnd.nextInt(xs.length));
    final plots = ['vf_0', 'vf_1', 'vf_2', 'vf_3'];
    final items = c.items.keys.toList();

    final commands = <FarmCommand Function()>[
      () => (f, s) => f.crops.prepareSoil(s, pick(plots)),
      () => (f, s) => f.crops.plantSeed(s, pick(plots), pick(c.crops.keys)),
      () => (f, s) => f.crops.water(s, pick(plots)),
      () => (f, s) => f.crops.advanceGrowth(s, pick(plots)),
      () => (f, s) => f.crops.removeWeed(s, pick(plots)),
      () => (f, s) => f.crops.harvest(s, pick(plots)),
      () => (f, s) => f.crops.clear(s, pick(plots)),
      () => (f, s) => f.orchard.water(s, pick(c.fruits.keys)),
      () => (f, s) => f.orchard.removeDryLeaf(s, pick(c.fruits.keys)),
      () => (f, s) => f.orchard.advance(s, pick(c.fruits.keys)),
      () => (f, s) => f.orchard.pickFruit(s, pick(c.fruits.keys), rnd.nextInt(7)),
      () => (f, s) => f.orchard.reset(s, pick(c.fruits.keys)),
      () => (f, s) => f.flowers.plant(s, pick(['fg_0', 'fg_1', 'bee_0']), pick(c.flowers.keys)),
      () => (f, s) => f.flowers.water(s, pick(['fg_0', 'fg_1', 'bee_0'])),
      () => (f, s) => f.flowers.advance(s, pick(['fg_0', 'fg_1', 'bee_0'])),
      () => (f, s) => f.flowers.cutBloom(s, pick(['fg_0', 'fg_1', 'bee_0'])),
      () => (f, s) => f.flowers.tieBouquet(s),
      () => (f, s) => f.animals.performCareGesture(s, pick(c.animals.keys), pick(ToolId.values)),
      () => (f, s) => f.animals.advanceAuto(s, pick(c.animals.keys)),
      () => (f, s) => f.animals.collectProduct(s, pick(c.animals.keys)),
      () => (f, s) => f.animals.scoopFishFeed(s),
      () => (f, s) => f.animals.feedFish(s),
      () => (f, s) => f.animals.tickHive(s, 'hive_0', 'bee_0'),
      () => (f, s) => f.animals.collectHoney(s, 'hive_0'),
      () => (f, s) => f.processing.start(s, pick(c.recipes.keys)),
      () => (f, s) => f.processing.performStepGesture(s),
      () => (f, s) => f.processing.cancel(s),
      () => (f, s) => f.vehicles.select(s, pick(c.vehicles.keys)),
      () => (f, s) => f.vehicles.attach(s, pick(['plough', 'seeder', 'trailer'])),
      () => (f, s) => f.vehicles.startTask(s, pick(VehicleTask.values), rowId: pick(['tf_0', 'tf_1']), cropId: pick(c.crops.keys)),
      () => (f, s) => f.vehicles.reportProgress(s, rnd.nextDouble() * 1.2),
      () => (f, s) => f.vehicles.completeRow(s),
      () => (f, s) => f.vehicles.advanceRowGrowth(s, pick(['tf_0', 'tf_1'])),
      () => (f, s) => f.vehicles.endSession(s),
      () => (f, s) => f.market.generate(s),
      () => (f, s) => s.orders.isEmpty ? f.market.generate(s) : f.market.placeItem(s, pick(s.orders.keys), pick(items)),
      () => (f, s) => s.orders.isEmpty ? f.market.generate(s) : f.market.removeItem(s, pick(s.orders.keys), pick(items)),
      () => (f, s) => s.orders.isEmpty ? f.market.generate(s) : f.market.handOver(s, pick(s.orders.keys)),
      () => (f, s) => s.orders.isEmpty ? f.market.generate(s) : f.market.abandon(s, pick(s.orders.keys)),
      () => (f, s) => f.decor.purchase(s, pick(c.upgrades.keys)),
      () => (f, s) => f.decor.place(s, pick(c.slots.keys), pick(c.decorations.keys)),
      () => (f, s) => f.inventory.add(s, {pick(items): 1 + rnd.nextInt(3)}),
      () => (f, s) => f.inventory.remove(s, {pick(items): 1 + rnd.nextInt(3)}),
    ];

    var s = everythingUnlocked(f).copyWith(wallet: const Wallet(coins: 300, stars: 40));
    var rejections = 0;
    for (var i = 0; i < 10000; i++) {
      final r = f.run(s, pick(commands)());
      if (!r.ok) {
        rejections++;
        expect(r.state, same(s), reason: 'rejections never change state');
      }
      s = r.state;
      if (i % 500 == 0) {
        expectInvariants(s, f);
        final json = jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;
        expect(FarmState.fromJson(json), s, reason: 'save round-trip at step $i');
        final resolved = f.resolveInterrupted(s);
        expect(f.resolveInterrupted(resolved), resolved, reason: 'resolve is idempotent');
        expectInvariants(resolved, f);
      }
    }
    expectInvariants(s, f);
    expect(rejections, lessThan(10000));
    expect(s.actionCounter, greaterThan(500), reason: 'a healthy share of actions succeed');
  });
}
