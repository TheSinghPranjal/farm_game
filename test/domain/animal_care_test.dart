import 'package:farm_game/domain/catalog/definitions.dart';
import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/core/farm_event.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final f = services();
  final base = everythingUnlocked(f);

  /// Performs [reps] gestures with [tool].
  FarmState care(FarmState s, String animal, ToolId tool, [int reps = 1]) {
    for (var i = 0; i < reps; i++) {
      s = ok(f.animals.performCareGesture(s, animal, tool));
    }
    return s;
  }

  test('feed cow → step advances; milk 4 pulls → milk ×2', () {
    final r = f.animals.performCareGesture(base, 'cow', ToolId.grassBundle);
    var s = ok(r);
    expect(hasEvent(r, EventType.animalFed, target: 'cow'), isTrue);
    expect(s.animals['cow']!.step, 1);
    s = care(s, 'cow', ToolId.milkPail, 3);
    expect(s.animals['cow']!.mood, AnimalMood.caring);
    s = care(s, 'cow', ToolId.milkPail);
    expect(s.animals['cow']!.mood, AnimalMood.productReady);
    final c = f.animals.collectProduct(s, 'cow');
    s = ok(c);
    expect(s.qty('milk'), 2);
    expect(hasEvent(c, EventType.productCollected, target: 'milk'), isTrue);
    expect(hasEvent(c, EventType.cycleCompleted, target: 'cow'), isTrue);
    expect(s.animals['cow']!.cycles, 1);
    expect(s.animals['cow']!.step, 0);
  });

  test('chicken: pour grain, auto peck, collect eggs ×3', () {
    var s = care(base, 'chicken', ToolId.feedBucket);
    expect(s.animals['chicken']!.mood, AnimalMood.eating);
    rejected(f.animals.performCareGesture(s, 'chicken', ToolId.feedBucket), Rejection.notReady, s);
    s = ok(f.animals.advanceAuto(s, 'chicken'));
    s = ok(f.animals.collectProduct(s, 'chicken'));
    expect(s.qty('egg'), 3);
  });

  test('sheep: feed → brush ×4 → shear ×3 → wool ×2', () {
    var s = care(base, 'sheep', ToolId.feedBucket);
    s = care(s, 'sheep', ToolId.brush, 4);
    s = care(s, 'sheep', ToolId.shears, 3);
    s = ok(f.animals.collectProduct(s, 'sheep'));
    expect(s.qty('wool'), 2);
  });

  test('wrong tool is rejected without any state change', () {
    rejected(f.animals.performCareGesture(base, 'cow', ToolId.shears), Rejection.wrongTool, base);
  });

  test('care state persists mid-cycle through JSON', () {
    final s = care(care(base, 'sheep', ToolId.feedBucket), 'sheep', ToolId.brush, 2);
    final restored = FarmState.fromJson(s.toJson());
    expect(restored.animals['sheep'], s.animals['sheep']);
    expect(restored.animals['sheep']!.reps, 2);
    final cont = care(restored, 'sheep', ToolId.brush, 2);
    expect(cont.animals['sheep']!.step, 2);
  });

  test('happiness stays within 40..100', () {
    var s = base;
    for (var i = 0; i < 5; i++) {
      s = care(s, 'cow', ToolId.grassBundle);
      s = care(s, 'cow', ToolId.milkPail, 4);
      s = ok(f.animals.collectProduct(s, 'cow'));
    }
    expect(s.animals['cow']!.happiness, 100);
    expect(FarmAnimal.fromJson({...s.animals['cow']!.toJson(), 'happiness': 5}).happiness, 40);
  });

  test('rabbit / pig / horse award their sticker and coins only once', () {
    var s = base;
    for (var cycle = 0; cycle < 2; cycle++) {
      s = care(s, 'rabbit', ToolId.carrotFeed, 2);
      s = care(s, 'rabbit', ToolId.broom, 3);
    }
    expect(s.stickers, contains('coco'));
    expect(s.wallet.coins, 5);
    expect(s.animals['rabbit']!.cycles, 2);

    s = care(s, 'pig', ToolId.veggieScraps);
    s = ok(f.animals.advanceAuto(s, 'pig'));
    s = care(s, 'pig', ToolId.sponge, 4);
    final r = f.animals.performCareGesture(care(s, 'pig', ToolId.bubbleWand, 2), 'pig', ToolId.bubbleWand);
    expect(hasEvent(r, EventType.stickerEarned, target: 'pinky'), isTrue);
    s = ok(r);

    s = care(s, 'horse', ToolId.hayBale);
    s = care(s, 'horse', ToolId.brush, 4);
    s = care(s, 'horse', ToolId.broom, 3);
    s = care(s, 'horse', ToolId.flowerClip);
    expect(s.stickers, contains('ruby'));
    expect(s.animals['horse']!.decoration, 'flowerClip');
  });

  test('care actions emit their action names (for careAction objectives)', () {
    var s = care(base, 'pig', ToolId.veggieScraps);
    s = ok(f.animals.advanceAuto(s, 'pig'));
    s = care(s, 'pig', ToolId.sponge, 3);
    final r = f.animals.performCareGesture(s, 'pig', ToolId.sponge);
    expect(r.events.any((e) => e.type == EventType.careAction && e.data['action'] == 'wash' && e.target == 'pig'), isTrue);
  });

  test('shelter cleaning takes three sweeps and needs the animal', () {
    final fresh = f.unlocks.apply(f.newGame(), const Unlock(UnlockKind.location, 'barn')).state;
    rejected(f.animals.cleanShelter(fresh, 'coop', ToolId.broom), Rejection.locked, fresh);
    rejected(f.animals.cleanShelter(base, 'coop', ToolId.sponge), Rejection.wrongTool, base);
    var s = base;
    s = ok(f.animals.cleanShelter(s, 'coop', ToolId.broom));
    s = ok(f.animals.cleanShelter(s, 'coop', ToolId.broom));
    final r = f.animals.cleanShelter(s, 'coop', ToolId.broom);
    expect(r.events.any((e) => e.type == EventType.careAction && e.target == 'coop' && e.data['action'] == 'cleanHome'), isTrue);
    expect(ok(r).shelterCleaning, isEmpty);
  });

  test('interrupted eating resolves to the next step', () {
    final s = care(base, 'chicken', ToolId.feedBucket);
    final resolved = f.resolveInterrupted(s);
    expect(resolved.animals['chicken']!.mood, AnimalMood.productReady);
  });

  test('fish feeding: scoop up to 3, feed uses one', () {
    var s = base;
    rejected(f.animals.feedFish(s), Rejection.notReady, s);
    for (var i = 0; i < 3; i++) {
      s = ok(f.animals.scoopFishFeed(s));
    }
    rejected(f.animals.scoopFishFeed(s), Rejection.full, s);
    final r = f.animals.feedFish(s);
    expect(hasEvent(r, EventType.fishFed), isTrue);
    expect(ok(r).pond.fishFeedHeld, 2);
  });

  test('bees fill a hive from blooming flowers; honey ×1', () {
    var s = base;
    rejected(f.animals.tickHive(s, 'hive_0', 'bee_0'), Rejection.notReady, s);
    s = ok(f.flowers.plant(s, 'bee_0', 'tulip'));
    s = ok(f.flowers.water(s, 'bee_0'));
    s = ok(f.flowers.advance(ok(f.flowers.advance(s, 'bee_0')), 'bee_0'));
    for (var i = 0; i < 5; i++) {
      s = ok(f.animals.tickHive(s, 'hive_0', 'bee_0'));
    }
    expect(s.hives['hive_0']!.ready, isTrue);
    rejected(f.animals.tickHive(s, 'hive_0', 'bee_0'), Rejection.full, s);
    s = ok(f.animals.collectHoney(s, 'hive_0'));
    expect(s.qty('honey'), 1);
    expect(s.hives['hive_0']!.fill, 0);
  });
}
