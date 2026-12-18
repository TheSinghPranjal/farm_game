import 'package:farm_game/domain/catalog/definitions.dart';
import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/core/farm_event.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final f = services();
  final base = everythingUnlocked(f);

  test('prepare soil needs three rubs', () {
    var s = ok(f.crops.prepareSoil(base, 'vf_0'));
    s = ok(f.crops.prepareSoil(s, 'vf_0'));
    expect(s.cropPlots['vf_0']!.stage, PlotStage.empty);
    final r = f.crops.prepareSoil(s, 'vf_0');
    expect(ok(r).cropPlots['vf_0']!.stage, PlotStage.prepared);
    expect(hasEvent(r, EventType.soilPrepared), isTrue);
    rejected(f.crops.prepareSoil(r.state, 'vf_0'), Rejection.alreadyDone, r.state);
  });

  test('plant only on prepared soil', () {
    rejected(f.crops.plantSeed(base, 'vf_0', 'carrot'), Rejection.notReady, base);
  });

  test('water only after planting; watering twice is a happy no-op', () {
    rejected(f.crops.water(base, 'vf_0'), Rejection.notReady, base);
    var s = base;
    for (var i = 0; i < 3; i++) {
      s = ok(f.crops.prepareSoil(s, 'vf_0'));
    }
    s = ok(f.crops.plantSeed(s, 'vf_0', 'carrot'));
    s = ok(f.crops.water(s, 'vf_0'));
    rejected(f.crops.water(s, 'vf_0'), Rejection.alreadyDone, s);
  });

  test('carrot grows through every stage then harvests 3', () {
    var s = base;
    for (var i = 0; i < 3; i++) {
      s = ok(f.crops.prepareSoil(s, 'vf_0'));
    }
    s = ok(f.crops.plantSeed(s, 'vf_0', 'carrot'));
    s = ok(f.crops.water(s, 'vf_0'));
    final stages = <PlotStage>[];
    while (s.cropPlots['vf_0']!.stage != PlotStage.ready) {
      s = ok(f.crops.advanceGrowth(s, 'vf_0'));
      stages.add(s.cropPlots['vf_0']!.stage);
    }
    expect(stages, [PlotStage.sprout, PlotStage.growing, PlotStage.mature, PlotStage.ready]);
    final r = f.crops.harvest(s, 'vf_0');
    s = ok(r);
    expect(s.qty('carrot'), 3);
    expect(hasEvent(r, EventType.cropHarvested, target: 'carrot'), isTrue);
    expect(s.cropPlots['vf_0']!.stage, PlotStage.harvested);
    s = ok(f.crops.clear(s, 'vf_0'));
    expect(s.cropPlots['vf_0']!.stage, PlotStage.empty);
  });

  test('two-step crops skip the growing stage', () {
    var s = base;
    for (var i = 0; i < 3; i++) {
      s = ok(f.crops.prepareSoil(s, 'vf_1'));
    }
    s = ok(f.crops.water(ok(f.crops.plantSeed(s, 'vf_1', 'radish')), 'vf_1'));
    s = ok(f.crops.advanceGrowth(s, 'vf_1'));
    s = ok(f.crops.advanceGrowth(s, 'vf_1'));
    expect(s.cropPlots['vf_1']!.stage, PlotStage.mature);
  });

  test('immature harvest is rejected and inventory unchanged', () {
    var s = base;
    for (var i = 0; i < 3; i++) {
      s = ok(f.crops.prepareSoil(s, 'vf_0'));
    }
    s = ok(f.crops.plantSeed(s, 'vf_0', 'carrot'));
    rejected(f.crops.harvest(s, 'vf_0'), Rejection.notReady, s);
  });

  test('weeds pause growth until pulled', () {
    var s = base;
    for (var i = 0; i < 3; i++) {
      s = ok(f.crops.prepareSoil(s, 'vf_0'));
    }
    s = ok(f.crops.water(ok(f.crops.plantSeed(s, 'vf_0', 'tomato')), 'vf_0'));
    s = ok(f.crops.advanceGrowth(s, 'vf_0'));
    final r = f.crops.advanceGrowth(s, 'vf_0');
    s = ok(r);
    expect(s.cropPlots['vf_0']!.stage, PlotStage.growing);
    expect(s.cropPlots['vf_0']!.weeds, inInclusiveRange(1, 2));
    expect(hasEvent(r, EventType.weedAppeared), isTrue);
    rejected(f.crops.advanceGrowth(s, 'vf_0'), Rejection.notReady, s);
    while (s.cropPlots['vf_0']!.weeds > 0) {
      s = ok(f.crops.removeWeed(s, 'vf_0'));
    }
    s = ok(f.crops.advanceGrowth(s, 'vf_0'));
    expect(s.cropPlots['vf_0']!.stage, PlotStage.mature);
  });

  test('weeds can be switched off in Free Farm settings', () {
    var s = base.copyWith(settings: base.settings.copyWith(weeds: false));
    s = growPlot(f, s, 'vf_0', 'tomato');
    expect(s.cropPlots['vf_0']!.stage, PlotStage.ready);
  });

  test('locked crops and locked field are rejected', () {
    final fresh = f.newGame();
    rejected(f.crops.prepareSoil(fresh, 'vf_0'), Rejection.locked, fresh);
    var s = f.unlocks.apply(fresh, const Unlock(UnlockKind.location, 'vegetable_field')).state;
    for (var i = 0; i < 3; i++) {
      s = ok(f.crops.prepareSoil(s, 'vf_0'));
    }
    rejected(f.crops.plantSeed(s, 'vf_0', 'carrot'), Rejection.locked, s);
    rejected(f.crops.plantSeed(base, 'vf_0', 'sunflower'), Rejection.locked, base);
  });

  test('Rich Soil adds one per plot', () {
    var s = ok(f.unlocks.build(base, 'U04'));
    s = growPlot(f, s, 'vf_0', 'carrot');
    expect(ok(f.crops.harvest(s, 'vf_0')).qty('carrot'), 4);
  });

  test('resolveInterrupted moves growing plots to ready, never backward', () {
    var s = base;
    for (var i = 0; i < 3; i++) {
      s = ok(f.crops.prepareSoil(s, 'vf_0'));
    }
    s = ok(f.crops.water(ok(f.crops.plantSeed(s, 'vf_0', 'tomato')), 'vf_0'));
    s = ok(f.crops.advanceGrowth(s, 'vf_0'));
    s = ok(f.crops.advanceGrowth(s, 'vf_0')); // growing with weeds
    final resolved = f.crops.resolveInterrupted(s);
    expect(resolved.cropPlots['vf_0']!.stage, PlotStage.ready);
    expect(resolved.cropPlots['vf_0']!.weeds, 0);
    expect(f.crops.resolveInterrupted(resolved), resolved, reason: 'idempotent');
    // Seeded (not yet watered) plots are left alone.
    var t = base;
    for (var i = 0; i < 3; i++) {
      t = ok(f.crops.prepareSoil(t, 'vf_1'));
    }
    t = ok(f.crops.plantSeed(t, 'vf_1', 'carrot'));
    expect(f.crops.resolveInterrupted(t).cropPlots['vf_1']!.stage, PlotStage.seeded);
  });

  test('plot state round-trips through JSON exactly', () {
    var s = base;
    for (var i = 0; i < 3; i++) {
      s = ok(f.crops.prepareSoil(s, 'vf_2'));
    }
    s = ok(f.crops.water(ok(f.crops.plantSeed(s, 'vf_2', 'cabbage')), 'vf_2'));
    expect(FarmState.fromJson(s.toJson()), s);
  });
}
