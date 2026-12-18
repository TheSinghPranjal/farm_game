import 'package:farm_game/domain/catalog/definitions.dart';
import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/core/farm_event.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final f = services();
  final base = everythingUnlocked(f);

  FarmState drive(FarmState s) {
    for (final p in [0.3, 0.6, 1.0]) {
      s = ok(f.vehicles.reportProgress(s, p));
    }
    return ok(f.vehicles.completeRow(s));
  }

  FarmState tractor(FarmState s, String attachment) {
    if (s.vehicleSession?.vehicleId != 'small_tractor') s = ok(f.vehicles.select(s, 'small_tractor'));
    if (s.vehicles['small_tractor']!.attachment != attachment) s = ok(f.vehicles.attach(s, attachment));
    return s;
  }

  test('select tractor; wrong attachment rejected', () {
    final s = ok(f.vehicles.select(base, 'small_tractor'));
    rejected(f.vehicles.attach(s, 'header'), Rejection.wrongTool, s);
    rejected(f.vehicles.startTask(s, VehicleTask.plough, rowId: 'tf_0'), Rejection.wrongTool, s);
    rejected(f.vehicles.startTask(s, VehicleTask.water, rowId: 'tf_0'), Rejection.wrongTool, s);
  });

  test('progress is monotonic and clamped', () {
    var s = ok(f.vehicles.startTask(tractor(base, 'plough'), VehicleTask.plough, rowId: 'tf_0'));
    s = ok(f.vehicles.reportProgress(s, 0.5));
    rejected(f.vehicles.reportProgress(s, 0.2), Rejection.alreadyDone, s);
    s = ok(f.vehicles.reportProgress(s, 7));
    expect(s.vehicleSession!.progress, 1.0);
  });

  test('row cannot complete early', () {
    var s = ok(f.vehicles.startTask(tractor(base, 'plough'), VehicleTask.plough, rowId: 'tf_0'));
    s = ok(f.vehicles.reportProgress(s, 0.5));
    rejected(f.vehicles.completeRow(s), Rejection.notReady, s);
  });

  test('full row cycle: plough → seed → water → grow → harvest → unload', () {
    var s = ok(f.vehicles.startTask(tractor(base, 'plough'), VehicleTask.plough, rowId: 'tf_0'));
    final ploughed = drive(s);
    expect(ploughed.fieldRows['tf_0']!.stage, RowStage.ploughed);
    s = ok(f.vehicles.startTask(tractor(ploughed, 'seeder'), VehicleTask.seed, rowId: 'tf_0', cropId: 'wheat'));
    s = drive(s);
    expect(s.fieldRows['tf_0']!.cropId, 'wheat');
    s = ok(f.vehicles.endSession(s));
    s = ok(f.vehicles.select(s, 'water_tanker'));
    s = drive(ok(f.vehicles.startTask(s, VehicleTask.water, rowId: 'tf_0')));
    s = ok(f.vehicles.advanceRowGrowth(s, 'tf_0'));
    s = ok(f.vehicles.advanceRowGrowth(s, 'tf_0'));
    expect(s.fieldRows['tf_0']!.stage, RowStage.ready);
    s = ok(f.vehicles.endSession(s));
    s = ok(f.vehicles.select(s, 'harvester'));
    final h = ok(f.vehicles.startTask(s, VehicleTask.harvest, rowId: 'tf_0'));
    s = drive(h);
    expect(s.trailer, {'wheat': 8}, reason: 'row harvest = plot qty × 2');
    expect(s.fieldRows['tf_0']!.stage, RowStage.harvested);
    s = ok(f.vehicles.endSession(s));
    s = tractor(s, 'trailer');
    // trailer was already unloaded by endSession — nothing is ever lost
    expect(s.qty('wheat'), 8);
    expect(s.fieldRows['tf_0']!.stage, RowStage.grass);
  });

  test('transport task unloads the trailer into inventory', () {
    var s = base.copyWith(trailer: {'corn': 6});
    s = ok(f.vehicles.startTask(tractor(s, 'trailer'), VehicleTask.transport, routeId: 'barn'));
    final r = f.vehicles.completeRow(ok(f.vehicles.reportProgress(s, 1)));
    expect(hasEvent(r, EventType.trailerUnloaded), isTrue);
    expect(ok(r).qty('corn'), 6);
    expect(ok(r).trailer, isEmpty);
  });

  test('seeding a crop that does not grow in rows is rejected', () {
    final s = tractor(drive(ok(f.vehicles.startTask(tractor(base, 'plough'), VehicleTask.plough, rowId: 'tf_1'))), 'seeder');
    rejected(f.vehicles.startTask(s, VehicleTask.seed, rowId: 'tf_1', cropId: 'carrot'), Rejection.wrongItem, s);
  });

  test('locked vehicles cannot be selected', () {
    final s = f.unlocks.apply(f.newGame(), const Unlock(UnlockKind.location, 'tractor_field')).state;
    rejected(f.vehicles.select(s, 'harvester'), Rejection.locked, s);
  });

  test('interrupted drive ends the session and keeps rows', () {
    var s = ok(f.vehicles.startTask(tractor(base, 'plough'), VehicleTask.plough, rowId: 'tf_0'));
    s = ok(f.vehicles.reportProgress(s, 0.4));
    final r = f.resolveInterrupted(s);
    expect(r.vehicleSession, isNull);
    expect(r.fieldRows['tf_0']!.stage, RowStage.grass);
  });
}
