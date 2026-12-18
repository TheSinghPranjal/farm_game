import 'package:farm_game/domain/catalog/definitions.dart';
import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/core/farm_event.dart';
import 'package:farm_game/domain/services/farm_services.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Map<String, dynamic> lvl(int id, List<Map<String, dynamic>> objectives, {Map<String, dynamic> extra = const {}}) => {
      'levelId': id,
      'title': 'L$id',
      'chapter': 1,
      'location': 'vegetable_field',
      'objectives': objectives,
      if (id > 1) 'unlockConditions': {'afterLevel': id - 1},
      'reward': {'coins': 10, 'stars': 1},
      ...extra,
    };

final levels = [
  lvl(1, [{'type': 'prepareSoil', 'count': 1}], extra: {
    'unlocksOnStart': [{'kind': 'location', 'id': 'vegetable_field'}, {'kind': 'crop', 'id': 'carrot'}],
    'reward': {'coins': 10, 'stars': 1, 'stickerId': 'first_dig', 'unlocks': [{'kind': 'location', 'id': 'orchard'}]},
  }),
  lvl(2, [{'type': 'harvestCrop', 'targetId': 'carrot', 'count': 6}]),
  lvl(3, [{'type': 'haveItems', 'targetId': 'carrot', 'count': 3}, {'type': 'haveItems', 'targetId': 'apple', 'count': 2}], extra: {'grantOnStart': {'apple': 2}}),
  lvl(4, [{'type': 'feedAnimal', 'targetId': 'any', 'count': 2, 'distinct': true}], extra: {
    'location': 'barn',
    'unlocksOnStart': [{'kind': 'location', 'id': 'barn'}, {'kind': 'animal', 'id': 'cow'}, {'kind': 'animal', 'id': 'sheep'}],
  }),
  lvl(5, [{'type': 'careAction', 'targetId': 'brush@sheep', 'count': 1}], extra: {'location': 'barn'}),
  lvl(6, [{'type': 'buildUpgrade', 'targetId': 'U02', 'count': 1}], extra: {'location': 'map'}),
  lvl(7, [{'type': 'placeDecoration', 'targetId': 'pond', 'count': 1}], extra: {'location': 'map'}),
];

void main() {
  final f = services(levels: levels);

  ActionResult act(FarmState s, FarmCommand c) => f.run(s, c);

  test('only mission 1 is available on a new farm', () {
    final s = f.newGame();
    expect(f.progression.nextMission(s), 1);
    expect(f.progression.isAvailable(s, 2), isFalse);
    rejected(f.progression.start(s, 2), Rejection.locked, s);
  });

  test('mission 1: unlocks on start, objective, reward, sticker and unlock once', () {
    var s = ok(f.progression.start(f.newGame(), 1));
    expect(s.isUnlocked(UnlockKind.location, 'vegetable_field'), isTrue);
    s = ok(act(s, (f, s) => f.crops.prepareSoil(s, 'vf_0')));
    s = ok(act(s, (f, s) => f.crops.prepareSoil(s, 'vf_0')));
    expect(s.missions.objectives.single.count, 0);
    final r = act(s, (f, s) => f.crops.prepareSoil(s, 'vf_0'));
    s = ok(r);
    expect(hasEvent(r, EventType.missionCompleted, target: '1'), isTrue);
    expect(s.missions.completed, {1});
    expect(s.missions.active, isNull);
    expect(s.wallet, const Wallet(coins: 10, stars: 1));
    expect(s.stickers, contains('first_dig'));
    expect(s.isUnlocked(UnlockKind.location, 'orchard'), isTrue);
    expect(f.progression.nextMission(s), 2);
    // Replaying mission 1 does not pay twice.
    s = ok(f.progression.start(s, 1));
    s = ok(act(s, (f, s) => f.crops.prepareSoil(s, 'vf_1')));
    s = ok(act(s, (f, s) => f.crops.prepareSoil(s, 'vf_1')));
    s = ok(act(s, (f, s) => f.crops.prepareSoil(s, 'vf_1')));
    expect(s.wallet.coins, 10);
  });

  test('harvest objectives count quantities; events only count while active', () {
    var s = everythingUnlocked(f).copyWith(missions: const MissionProgress(completed: {1}));
    s = growPlot(f, s, 'vf_0', 'carrot');
    s = ok(act(s, (f, s) => f.crops.harvest(s, 'vf_0'))); // no mission active → not counted
    s = ok(f.progression.start(s, 2));
    s = growPlot(f, s, 'vf_1', 'carrot');
    s = ok(act(s, (f, s) => f.crops.harvest(s, 'vf_1')));
    expect(s.missions.objectives.single.count, 3);
    s = growPlot(f, s, 'vf_2', 'carrot');
    s = ok(act(s, (f, s) => f.crops.harvest(s, 'vf_2')));
    expect(s.missions.completed, contains(2));
  });

  test('haveItems is checked continuously and grantOnStart tops up', () {
    var s = everythingUnlocked(f).copyWith(missions: const MissionProgress(completed: {1, 2}));
    s = ok(f.progression.start(s, 3));
    expect(s.qty('apple'), 2);
    expect(s.missions.objectives[1].count, 2);
    expect(s.missions.active, 3);
    final r = act(s, (f, s) => f.inventory.add(s, {'carrot': 3}));
    expect(hasEvent(r, EventType.missionCompleted, target: '3'), isTrue);
  });

  test('distinct objectives need different animals', () {
    var s = f.newGame().copyWith(missions: const MissionProgress(completed: {1, 2, 3}));
    s = ok(f.progression.start(s, 4));
    s = ok(act(s, (f, s) => f.animals.performCareGesture(s, 'cow', ToolId.grassBundle)));
    s = ok(act(s, (f, s) => f.animals.performCareGesture(s, 'cow', ToolId.milkPail)));
    expect(s.missions.objectives.single.count, 1);
    s = ok(act(s, (f, s) => f.animals.performCareGesture(s, 'sheep', ToolId.feedBucket)));
    expect(s.missions.completed, contains(4));
  });

  test('careAction objectives match action and animal', () {
    var s = everythingUnlocked(f).copyWith(missions: const MissionProgress(completed: {1, 2, 3, 4}));
    s = ok(f.progression.start(s, 5));
    s = ok(act(s, (f, s) => f.animals.performCareGesture(s, 'goat', ToolId.leafyBranch)));
    for (var i = 0; i < 3; i++) {
      s = ok(act(s, (f, s) => f.animals.performCareGesture(s, 'goat', ToolId.brush)));
    }
    expect(s.missions.active, 5, reason: 'goat brushing does not count for sheep');
    s = ok(act(s, (f, s) => f.animals.performCareGesture(s, 'sheep', ToolId.feedBucket)));
    for (var i = 0; i < 4; i++) {
      s = ok(act(s, (f, s) => f.animals.performCareGesture(s, 'sheep', ToolId.brush)));
    }
    expect(s.missions.completed, contains(5));
  });

  test('upgrade missions top up coins and stars (Grandpa helps)', () {
    var s = f.newGame().copyWith(missions: const MissionProgress(completed: {1, 2, 3, 4, 5}));
    final r = f.progression.start(s, 6);
    s = ok(r);
    expect(hasEvent(r, EventType.grandpaHelped), isTrue);
    expect(s.wallet.coins, 40);
    final b = act(s, (f, s) => f.decor.purchase(s, 'U02'));
    s = ok(b);
    expect(s.cropPlots.length, 6);
    expect(s.missions.completed, contains(6));
  });

  test('decoration objectives match slot groups', () {
    var s = f.newGame().copyWith(missions: const MissionProgress(completed: {1, 2, 3, 4, 5, 6}), wallet: const Wallet(coins: 100), ownedDecorations: {'duck_statue'});
    s = ok(f.progression.start(s, 7));
    s = ok(act(s, (f, s) => f.decor.place(s, 'pond_1', 'duck_statue')));
    expect(s.missions.completed, contains(7));
  });

  test('switching missions refunds the previous mission order baskets', () {
    final g = services(levels: [
      {'levelId': 1, 'title': 'a', 'chapter': 1, 'location': 'market', 'objectives': [{'type': 'completeOrder'}],
        'orders': [{'customer': 'little_panda', 'lines': [{'want': 'carrot', 'qty': 3}]}]},
      {'levelId': 2, 'title': 'b', 'chapter': 1, 'location': 'market', 'objectives': [{'type': 'prepareSoil'}]},
    ]);
    var s = ok(g.inventory.add(g.newGame(), {'carrot': 3}));
    s = ok(g.progression.start(s, 1));
    s = ok(g.market.placeItem(s, 'L1_0', 'carrot'));
    s = ok(g.progression.start(s, 2));
    expect(s.qty('carrot'), 3);
    expect(s.orders, isEmpty);
  });
}
