import 'package:farm_game/application/boot.dart';
import 'package:farm_game/application/farm_game_controller.dart';
import 'package:farm_game/application/selectors.dart';
import 'package:farm_game/domain/catalog/definitions.dart';
import 'package:farm_game/domain/core/action_result.dart';
import 'package:farm_game/domain/core/farm_event.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:farm_game/infrastructure/catalog/catalog_loader.dart';
import 'package:farm_game/infrastructure/save/save_game_manager.dart';
import 'package:farm_game/infrastructure/save/save_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer containerFor(BootData boot) => ProviderContainer(overrides: [
        bootProvider.overrideWith((ref) async => boot),
        lifecycleListeningProvider.overrideWithValue(false),
      ]);

  Future<(ProviderContainer, MemorySaveStore)> setup({FarmState Function(BootData b)? initial}) async {
    final store = MemorySaveStore();
    final f = services();
    final saves = SaveGameManager(store);
    var boot = BootData(services: f, saves: saves, initial: f.newGame(), source: LoadSource.newGame);
    if (initial != null) boot = BootData(services: f, saves: saves, initial: initial(boot), source: LoadSource.newGame);
    final c = containerFor(boot);
    addTearDown(c.dispose);
    await c.read(bootProvider.future);
    return (c, store);
  }

  test('catalog loads from the asset bundle', () async {
    final catalog = await const CatalogLoader().load();
    expect(catalog.crops, hasLength(12));
    expect(catalog.validate(), isEmpty);
  });

  test('dispatch applies actions, publishes events and schedules a save', () async {
    final (c, store) = await setup(initial: (b) => everythingUnlocked(b.services));
    final events = <FarmEvent>[];
    c.read(farmEventBusProvider).stream.listen(events.add);
    final ctl = c.read(farmGameControllerProvider.notifier);
    for (var i = 0; i < 3; i++) {
      expect(ctl.dispatch((f, s) => f.crops.prepareSoil(s, 'vf_0')), isNull);
    }
    expect(c.read(plotProvider('vf_0'))!.stage, PlotStage.prepared);
    expect(events.map((e) => e.type), contains(EventType.soilPrepared));
    await ctl.flush();
    expect(store.data.containsKey(SaveGameManager.stateKey), isTrue);
  });

  test('rejections return a reason, publish a hint event, keep state', () async {
    final (c, _) = await setup(initial: (b) => everythingUnlocked(b.services));
    final events = <FarmEvent>[];
    c.read(farmEventBusProvider).stream.listen(events.add);
    final before = c.read(farmGameControllerProvider);
    final why = c.read(farmGameControllerProvider.notifier).dispatch((f, s) => f.crops.harvest(s, 'vf_0'));
    expect(why, Rejection.notReady);
    expect(events.single.type, EventType.rejected);
    expect(identical(c.read(farmGameControllerProvider), before), isTrue);
  });

  test('selectors only notify for their own slice', () async {
    final (c, _) = await setup(initial: (b) => everythingUnlocked(b.services));
    var plot1Changes = 0;
    c.listen(plotProvider('vf_1'), (_, _) => plot1Changes++);
    var carrots = 0;
    c.listen(itemQuantityProvider('carrot'), (_, n) => carrots = n);
    final ctl = c.read(farmGameControllerProvider.notifier);
    ctl.dispatch((f, s) => f.crops.prepareSoil(s, 'vf_0'));
    ctl.dispatch((f, s) => f.inventory.add(s, {'carrot': 2}));
    await c.pump();
    expect(plot1Changes, 0);
    expect(carrots, 2);
  });

  test('reward events flush immediately', () async {
    final (c, store) = await setup(initial: (b) => everythingUnlocked(b.services));
    final ctl = c.read(farmGameControllerProvider.notifier);
    ctl.dispatch((f, s) => f.rewards.grant(s, 'test', const Reward(coins: 5)));
    await Future<void>.delayed(Duration.zero);
    expect(store.data.containsKey(SaveGameManager.stateKey), isTrue);
  });

  test('resume resolves interrupted growth', () async {
    final (c, _) = await setup(initial: (b) {
      var s = everythingUnlocked(b.services);
      for (var i = 0; i < 3; i++) {
        s = b.services.crops.prepareSoil(s, 'vf_0').state;
      }
      return b.services.crops.water(b.services.crops.plantSeed(s, 'vf_0', 'carrot').state, 'vf_0').state;
    });
    c.read(farmGameControllerProvider.notifier).onResume();
    expect(c.read(plotProvider('vf_0'))!.stage, PlotStage.ready);
  });

  test('map badges and location unlocks are exposed', () async {
    final (c, _) = await setup();
    expect(c.read(locationUnlockedProvider('vegetable_field')), isFalse);
    c.read(farmGameControllerProvider.notifier).dispatch((f, s) => f.unlocks.apply(s, const Unlock(UnlockKind.location, 'vegetable_field')));
    expect(c.read(locationUnlockedProvider('vegetable_field')), isTrue);
  });

  test('reset farm keeps settings', () async {
    final (c, _) = await setup(initial: (b) => everythingUnlocked(b.services).copyWith(settings: const Settings(voice: false)));
    await c.read(farmGameControllerProvider.notifier).resetFarm();
    final s = c.read(farmGameControllerProvider);
    expect(s.settings.voice, isFalse);
    expect(s.isUnlocked(UnlockKind.location, 'market'), isFalse);
  });
}
