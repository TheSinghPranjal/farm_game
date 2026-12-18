import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/core/action_result.dart';
import '../domain/core/farm_event.dart';
import '../domain/services/farm_services.dart';
import '../domain/state/farm_state.dart';
import '../infrastructure/save/save_game_manager.dart';
import 'boot.dart';
import 'farm_event_bus.dart';

/// Resolved once at startup; the boot screen waits on it.
final bootProvider = FutureProvider<BootData>((ref) => bootGame());

final farmServicesProvider = Provider<FarmServices>((ref) => ref.watch(bootProvider).requireValue.services);

final saveManagerProvider = Provider<SaveGameManager>((ref) {
  final saves = ref.watch(bootProvider).requireValue.saves;
  ref.onDispose(saves.dispose);
  return saves;
});

final farmEventBusProvider = Provider<FarmEventBus>((ref) {
  final bus = FarmEventBus();
  ref.onDispose(bus.dispose);
  return bus;
});

final farmEventsProvider = StreamProvider<FarmEvent>((ref) => ref.watch(farmEventBusProvider).stream);

/// Whether the controller listens to app lifecycle (off in pure tests).
final lifecycleListeningProvider = Provider<bool>((ref) => true);

final farmGameControllerProvider = NotifierProvider<FarmGameController, FarmState>(FarmGameController.new);

/// The only mutator of [FarmState] (ARCHITECTURE.md §5).
class FarmGameController extends Notifier<FarmState> {
  /// Events whose rewards must hit disk immediately.
  static const flushEvents = {
    EventType.missionCompleted,
    EventType.rewardGranted,
    EventType.upgradeBuilt,
    EventType.productMade,
    EventType.orderCompleted,
  };

  late FarmServices _services;
  late SaveGameManager _saves;
  late FarmEventBus _bus;
  AppLifecycleListener? _lifecycle;

  @override
  FarmState build() {
    final boot = ref.watch(bootProvider).requireValue;
    _services = boot.services;
    _saves = ref.watch(saveManagerProvider);
    _bus = ref.watch(farmEventBusProvider);
    if (ref.watch(lifecycleListeningProvider)) {
      _lifecycle = AppLifecycleListener(
        onPause: flush,
        onInactive: flush,
        onDetach: flush,
        onHide: flush,
        onResume: onResume,
      );
      ref.onDispose(() => _lifecycle?.dispose());
    }
    return boot.initial;
  }

  FarmServices get services => _services;

  /// Runs [command]; returns the rejection (if any) so the UI can show a
  /// gentle hint. Rejections are also published as `rejected` events.
  Rejection? dispatch(FarmCommand command) {
    final r = _services.run(state, command);
    if (!r.ok) {
      _bus.publishAll([FarmServices.rejected(r.rejection!)]);
      return r.rejection;
    }
    state = r.state;
    _bus.publishAll(r.events);
    if (r.events.any((e) => flushEvents.contains(e.type))) {
      _saves.flush(state);
    } else {
      _saves.schedule(state);
    }
    return null;
  }

  /// Lifecycle pause: write immediately.
  Future<void> flush() => _saves.flush(state);

  /// Resume: interrupted animations resolve forward (idempotent).
  void onResume() {
    final next = _services.resolveInterrupted(state);
    if (next != state) {
      state = next;
      _saves.schedule(state);
    }
  }

  /// Parent-gated "Start a new farm". Settings are kept.
  Future<void> resetFarm() async {
    state = await _saves.reset(_services, state.settings);
    await _saves.flush(state);
  }
}
