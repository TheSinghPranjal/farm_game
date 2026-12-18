import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/core/farm_event.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final f = services();
  final base = everythingUnlocked(f);

  /// Runs a whole recipe and returns the final state.
  FarmState make(FarmState s, String recipe) {
    s = ok(f.processing.start(s, recipe));
    while (s.processing != null) {
      s = ok(f.processing.performStepGesture(s));
    }
    return s;
  }

  final cases = {
    'apple_juice': {'apple': 3},
    'strawberry_jam': {'strawberry': 3},
    'cheese': {'milk': 2},
    'bread': {'flour': 1},
    'milk_bottle': {'milk': 1},
    'honey_jar': {'honey': 1},
    'flour': {'wheat': 3},
    'butter': {'milk': 1},
    'orange_juice': {'orange': 3},
    'yarn': {'wool': 1},
  };

  for (final e in cases.entries) {
    test('${e.key} consumes exactly its inputs and makes one product', () {
      final s0 = ok(f.inventory.add(base, {...e.value, 'carrot': 1}));
      final s = make(s0, e.key);
      expect(s.qty(e.key), 1);
      for (final i in e.value.keys) {
        expect(s.qty(i), 0, reason: i);
      }
      expect(s.qty('carrot'), 1, reason: 'unrelated items untouched');
      expect(s.processing, isNull);
    });
  }

  test('steps need their repetitions; events mark step completion', () {
    var s = ok(f.processing.start(ok(f.inventory.add(base, {'apple': 3})), 'apple_juice'));
    final r1 = f.processing.performStepGesture(s);
    expect(hasEvent(r1, EventType.processingStepDone), isFalse);
    s = ok(f.processing.performStepGesture(ok(r1)));
    final r3 = f.processing.performStepGesture(s);
    expect(hasEvent(r3, EventType.processingStepDone), isTrue);
    expect(ok(r3).processing!.stepIndex, 1);
  });

  test('start is rejected when ingredients are short', () {
    final s = ok(f.inventory.add(base, {'apple': 2}));
    rejected(f.processing.start(s, 'apple_juice'), Rejection.missingItems, s);
    expect(f.processing.missingFor(s, 'apple_juice'), {'apple': 1});
  });

  test('cancel refunds the reservation exactly', () {
    final s0 = ok(f.inventory.add(base, {'milk': 2}));
    var s = ok(f.processing.start(s0, 'cheese'));
    expect(s.qty('milk'), 0);
    s = ok(f.processing.performStepGesture(s));
    s = ok(f.processing.cancel(s));
    expect(s.inventory, s0.inventory);
    expect(s.processing, isNull);
  });

  test('session survives save/restore and resumes at its step', () {
    var s = ok(f.processing.start(ok(f.inventory.add(base, {'strawberry': 3})), 'strawberry_jam'));
    for (var i = 0; i < 4; i++) {
      s = ok(f.processing.performStepGesture(s));
    }
    final restored = FarmState.fromJson(s.toJson());
    expect(restored.processing, s.processing);
    expect(restored.processing!.stepIndex, 1);
    var cont = restored;
    while (cont.processing != null) {
      cont = ok(f.processing.performStepGesture(cont));
    }
    expect(cont.qty('strawberry_jam'), 1);
  });

  test('only one session at a time; mill needs the windmill', () {
    final s = ok(f.processing.start(ok(f.inventory.add(base, {'milk': 3})), 'butter'));
    rejected(f.processing.start(s, 'milk_bottle'), Rejection.notReady, s);
    final noMill = base.copyWith(upgrades: {});
    final st = ok(f.inventory.add(noMill, {'wheat': 3}));
    rejected(f.processing.start(st, 'flour'), Rejection.locked, st);
  });
}

