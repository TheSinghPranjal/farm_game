import 'dart:convert';
import 'dart:io';

import 'package:farm_game/domain/catalog/definitions.dart';
import 'package:farm_game/domain/catalog/game_catalog.dart';
import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/core/farm_event.dart';
import 'package:farm_game/domain/services/farm_services.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real catalog from assets/data, plus optional extra level JSON.
GameCatalog loadCatalog({List<Map<String, dynamic>> levels = const [], bool realLevels = false}) {
  final sources = {
    for (final name in GameCatalog.sections) name: File('assets/data/catalog/$name.json').readAsStringSync(),
  };
  final levelDir = Directory('assets/data/levels');
  return GameCatalog.fromSources(sources, levelSources: [
    if (realLevels && levelDir.existsSync())
      for (final f in (levelDir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()..sort((a, b) => a.path.compareTo(b.path))))
        f.readAsStringSync(),
    if (levels.isNotEmpty) jsonEncode({'levels': levels}),
  ]);
}

FarmServices services({List<Map<String, dynamic>> levels = const []}) => FarmServices(loadCatalog(levels: levels));

/// A farm where every location and piece of content is unlocked.
FarmState everythingUnlocked(FarmServices f) {
  var s = f.newGame();
  final c = f.catalog;
  final all = [
    for (final id in c.locations.keys) Unlock(UnlockKind.location, id),
    for (final id in c.crops.keys) Unlock(UnlockKind.crop, id),
    for (final id in c.fruits.keys) Unlock(UnlockKind.fruit, id),
    for (final id in c.flowers.keys) Unlock(UnlockKind.flower, id),
    for (final id in c.animals.keys) Unlock(UnlockKind.animal, id),
    for (final id in c.recipes.keys) Unlock(UnlockKind.recipe, id),
    for (final id in c.vehicles.keys) Unlock(UnlockKind.vehicle, id),
    for (final id in const ['plough', 'seeder', 'trailer']) Unlock(UnlockKind.attachment, id),
    const Unlock(UnlockKind.mode, 'marketDay'),
    const Unlock(UnlockKind.upgrade, 'U10'),
    const Unlock(UnlockKind.upgrade, 'U11'),
  ];
  for (final u in all) {
    s = f.unlocks.apply(s, u).state;
  }
  return s;
}

/// Unwraps a successful result (fails the test otherwise).
FarmState ok(ActionResult r) {
  expect(r.rejection, isNull, reason: 'expected success');
  return r.state;
}

/// Asserts a rejection with an unchanged state.
void rejected(ActionResult r, Rejection why, FarmState before) {
  expect(r.rejection, why);
  expect(identical(r.state, before) || r.state == before, isTrue, reason: 'state must be unchanged on rejection');
}

bool hasEvent(ActionResult r, EventType t, {String? target}) => r.events.any((e) => e.type == t && (target == null || e.target == target));

/// Grows a vegetable plot from empty to ready.
FarmState growPlot(FarmServices f, FarmState s, String plot, String crop) {
  for (var i = 0; i < 3; i++) {
    s = ok(f.crops.prepareSoil(s, plot));
  }
  s = ok(f.crops.plantSeed(s, plot, crop));
  s = ok(f.crops.water(s, plot));
  while (s.cropPlots[plot]!.stage != PlotStage.ready) {
    while (s.cropPlots[plot]!.weeds > 0) {
      s = ok(f.crops.removeWeed(s, plot));
    }
    s = ok(f.crops.advanceGrowth(s, plot));
  }
  return s;
}

/// Invariants from ENTITY_MODELS.md §4.
void expectInvariants(FarmState s, FarmServices f) {
  expect(s.inventory.values.every((v) => v >= 1), isTrue, reason: 'inventory values ≥ 1: ${s.inventory}');
  expect(s.animals.values.every((a) => a.happiness >= 40 && a.happiness <= 100), isTrue);
  for (final o in s.orders.values) {
    for (var i = 0; i < o.lines.length; i++) {
      expect(o.filledOf(i) <= o.lines[i].quantity, isTrue, reason: 'basket overfilled ${o.orderId}');
      for (final item in o.basket[i].keys) {
        expect(f.catalog.matches(o.lines[i].want, item), isTrue, reason: 'basket holds unrequested $item');
      }
    }
  }
  expect(s.wallet.coins >= 0 && s.wallet.stars >= 0, isTrue);
  for (final id in s.missions.completed) {
    expect(f.catalog.levels.containsKey(id), isTrue);
  }
}
