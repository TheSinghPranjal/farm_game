import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Vehicle rules (VEHICLE_GAMEPLAY_SPECIFICATION.md §6). The drive scene
/// turns finger movement into [reportProgress]; progress is monotonic and
/// there is no fail state.
class VehicleService {
  VehicleService(this._f);
  final FarmServices _f;

  static const completeAt = 0.97;
  static const rowYieldMultiplier = 2;

  ActionResult select(FarmState s, String vehicleId) {
    if (!_f.catalog.vehicles.containsKey(vehicleId)) return _f.reject(s, Rejection.unknown);
    if (!s.isUnlocked(UnlockKind.location, 'tractor_field') || !s.vehicles.containsKey(vehicleId)) return ActionResult.rejected(s, Rejection.locked);
    final cur = s.vehicleSession;
    if (cur != null && cur.driving) return ActionResult.rejected(s, Rejection.notReady);
    if (cur?.vehicleId == vehicleId) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.copyWith(vehicleSession: VehicleSession(vehicleId: vehicleId)), [FarmEvent(EventType.vehicleSelected, target: vehicleId)]);
  }

  ActionResult attach(FarmState s, String attachmentId) {
    final ses = s.vehicleSession;
    if (ses == null || ses.driving) return ActionResult.rejected(s, Rejection.notReady);
    final def = _f.catalog.vehicles[ses.vehicleId]!;
    if (!def.attachments.contains(attachmentId)) return ActionResult.rejected(s, Rejection.wrongTool);
    if (!s.isUnlocked(UnlockKind.attachment, attachmentId)) return ActionResult.rejected(s, Rejection.locked);
    final v = s.vehicles[ses.vehicleId]!;
    if (v.attachment == attachmentId) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.withVehicle(v.copyWith(attachment: attachmentId)), [FarmEvent(EventType.attachmentFitted, target: attachmentId, id: ses.vehicleId)]);
  }

  ActionResult startTask(FarmState s, VehicleTask task, {String? rowId, String? cropId, String? orderId, String? routeId}) {
    final ses = s.vehicleSession;
    if (ses == null || ses.driving) return ActionResult.rejected(s, Rejection.notReady);
    final def = _f.catalog.vehicles[ses.vehicleId]!;
    if (!def.tasks.contains(task)) return ActionResult.rejected(s, Rejection.wrongTool);
    final need = taskAttachment[task];
    if (need != null && s.vehicles[ses.vehicleId]?.attachment != need) return ActionResult.rejected(s, Rejection.wrongTool);
    final tx = Tx(s);
    switch (task) {
      case VehicleTask.plough || VehicleTask.seed || VehicleTask.water || VehicleTask.harvest:
        final row = s.fieldRows[rowId];
        if (row == null) return _f.reject(s, Rejection.unknown);
        final want = switch (task) {
          VehicleTask.plough => RowStage.grass,
          VehicleTask.seed => RowStage.ploughed,
          VehicleTask.water => RowStage.seeded,
          _ => RowStage.ready,
        };
        if (row.stage != want) return ActionResult.rejected(s, Rejection.notReady);
        if (task == VehicleTask.seed) {
          final crop = _f.catalog.crops[cropId];
          if (crop == null || !crop.growsInRows) return ActionResult.rejected(s, Rejection.wrongItem);
          if (!s.isUnlocked(UnlockKind.crop, crop.id)) return ActionResult.rejected(s, Rejection.locked);
        }
      case VehicleTask.transport:
        if (s.trailer.isEmpty) return ActionResult.rejected(s, Rejection.notReady);
      case VehicleTask.deliver:
        final o = s.orders[orderId];
        if (o == null || !o.delivery) return ActionResult.rejected(s, Rejection.wrongItem);
        if (!tx.apply(_f.market.markLoaded(s, o.orderId))) return tx.result(s);
    }
    tx.state = tx.state.copyWith(
      vehicleSession: ses.copyWith(task: task, rowId: rowId, cropId: task == VehicleTask.seed ? cropId : s.fieldRows[rowId]?.cropId, orderId: orderId, routeId: routeId, progress: 0),
    );
    tx.emit(FarmEvent(EventType.taskStarted, target: task.name, id: rowId ?? orderId ?? routeId));
    return tx.result(s);
  }

  /// Monotonic, clamped progress along the current path.
  ActionResult reportProgress(FarmState s, double progress) {
    final ses = s.vehicleSession;
    if (ses == null || !ses.driving) return ActionResult.rejected(s, Rejection.notReady);
    final p = progress.isNaN ? ses.progress : progress.clamp(0.0, 1.0);
    if (p <= ses.progress) return ActionResult.rejected(s, Rejection.alreadyDone);
    return ActionResult(s.copyWith(vehicleSession: ses.copyWith(progress: p)));
  }

  /// The path is done: apply the task's effect.
  ActionResult completeRow(FarmState s) {
    final ses = s.vehicleSession;
    if (ses == null || !ses.driving) return ActionResult.rejected(s, Rejection.notReady);
    if (ses.progress < completeAt) return ActionResult.rejected(s, Rejection.notReady);
    final tx = Tx(s.copyWith(vehicleSession: VehicleSession(vehicleId: ses.vehicleId)));
    final task = ses.task!;
    final row = s.fieldRows[ses.rowId];
    void rowDone(FieldRow r) {
      tx.state = tx.state.withRow(r);
      tx.emit(FarmEvent(EventType.rowCompleted, target: r.cropId, id: r.rowId, data: {'task': task.name}));
    }

    switch (task) {
      case VehicleTask.plough:
        rowDone(row!.copyWith(stage: RowStage.ploughed, cropId: null));
      case VehicleTask.seed:
        rowDone(row!.copyWith(stage: RowStage.seeded, cropId: ses.cropId));
      case VehicleTask.water:
        rowDone(row!.copyWith(stage: RowStage.watered));
      case VehicleTask.harvest:
        final crop = _f.catalog.crops[row!.cropId]!;
        final qty = crop.harvestQuantity * rowYieldMultiplier;
        tx.state = tx.state.copyWith(trailer: {...tx.state.trailer, crop.harvestItem: (tx.state.trailer[crop.harvestItem] ?? 0) + qty});
        rowDone(row.copyWith(stage: RowStage.harvested));
        tx.emit(FarmEvent(EventType.cargoLoaded, target: crop.harvestItem, id: 'trailer', amount: qty, data: const {'source': 'harvest'}));
      case VehicleTask.transport:
        tx.apply(unloadTrailer(tx.state));
      case VehicleTask.deliver:
        tx.emit(FarmEvent(EventType.deliveryArrived, target: ses.orderId, id: ses.vehicleId));
        tx.apply(_f.market.markDelivered(tx.state, ses.orderId!));
        tx.apply(_f.market.complete(tx.state, ses.orderId!));
    }
    return tx.result(s);
  }

  /// Watered → growing → ready (3 s time-lapse in the scene).
  ActionResult advanceRowGrowth(FarmState s, String rowId) {
    final r = s.fieldRows[rowId];
    if (r == null) return _f.reject(s, Rejection.unknown);
    final next = switch (r.stage) {
      RowStage.watered => RowStage.growing,
      RowStage.growing => RowStage.ready,
      _ => null,
    };
    if (next == null) return ActionResult.rejected(s, Rejection.notReady);
    return ActionResult(s.withRow(r.copyWith(stage: next)), [FarmEvent(EventType.rowGrew, target: r.cropId, id: rowId, data: {'stage': next.name})]);
  }

  /// Truck crates: moves one item from inventory into a delivery order.
  ActionResult loadCargo(FarmState s, String orderId, ItemId item) {
    final ses = s.vehicleSession;
    if (ses == null || ses.driving || !(_f.catalog.vehicles[ses.vehicleId]?.tasks.contains(VehicleTask.deliver) ?? false)) {
      return ActionResult.rejected(s, Rejection.notReady);
    }
    final o = s.orders[orderId];
    if (o == null || !o.delivery) return ActionResult.rejected(s, Rejection.wrongItem);
    return _f.market.placeItem(s, orderId, item).withEvents([FarmEvent(EventType.cargoLoaded, target: item, id: orderId)]);
  }

  /// Trailer → barn storage. Harvested rows go back to grass.
  ActionResult unloadTrailer(FarmState s) {
    if (s.trailer.isEmpty) return ActionResult.rejected(s, Rejection.notReady);
    final total = s.trailer.values.fold(0, (a, b) => a + b);
    final tx = Tx(s.copyWith(trailer: const {}, fieldRows: {
      for (final r in s.fieldRows.values) r.rowId: r.stage == RowStage.harvested ? r.copyWith(stage: RowStage.grass, cropId: null) : r,
    }));
    tx.apply(_f.inventory.add(tx.state, s.trailer, source: 'trailer'));
    tx.emit(FarmEvent(EventType.trailerUnloaded, amount: total));
    return tx.result(s);
  }

  /// Leaving the vehicle: nothing is lost — trailer cargo goes to storage
  /// and a loaded delivery order returns to `filled`.
  ActionResult endSession(FarmState s) {
    final ses = s.vehicleSession;
    if (ses == null) return ActionResult.rejected(s, Rejection.alreadyDone);
    final tx = Tx(s.copyWith(vehicleSession: null));
    if (ses.task == VehicleTask.deliver && ses.orderId != null) {
      final o = tx.state.orders[ses.orderId];
      if (o != null && o.status == OrderStatus.loaded) tx.state = tx.state.withOrder(o.copyWith(status: OrderStatus.filled));
    }
    if (tx.state.trailer.isNotEmpty) tx.apply(unloadTrailer(tx.state));
    tx.emit(FarmEvent(EventType.sessionEnded, target: ses.vehicleId));
    return tx.result(s);
  }

  FarmState resolveInterrupted(FarmState s) {
    var next = s;
    if (next.vehicleSession != null) next = endSession(next).state;
    if (next.fieldRows.values.any((r) => r.stage == RowStage.watered || r.stage == RowStage.growing)) {
      next = next.copyWith(fieldRows: {
        for (final r in next.fieldRows.values) r.rowId: (r.stage == RowStage.watered || r.stage == RowStage.growing) ? r.copyWith(stage: RowStage.ready) : r,
      });
    }
    return next;
  }
}
