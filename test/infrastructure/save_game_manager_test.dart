import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:farm_game/domain/state/farm_state.dart';
import 'package:farm_game/infrastructure/save/migrations.dart';
import 'package:farm_game/infrastructure/save/sanitizer.dart';
import 'package:farm_game/infrastructure/save/save_game_manager.dart';
import 'package:farm_game/infrastructure/save/save_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/helpers.dart';

void main() {
  final f = services();

  test('fresh store starts a new game', () {
    final r = SaveGameManager(MemorySaveStore()).load(f);
    expect(r.source, LoadSource.newGame);
    expect(r.state.cropPlots.length, 4);
  });

  test('save → load restores the exact state', () async {
    final store = MemorySaveStore();
    final m = SaveGameManager(store);
    var s = everythingUnlocked(f);
    s = ok(f.inventory.add(s, {'apple': 4, 'milk': 2}));
    s = s.copyWith(wallet: const Wallet(coins: 77, stars: 9), rewardLedger: {'mission:1'});
    await m.flush(s);
    final loaded = SaveGameManager(store).load(f);
    expect(loaded.source, LoadSource.primary);
    expect(loaded.state, s);
  });

  test('kill mid-growth → restore → ready', () async {
    final store = MemorySaveStore();
    var s = everythingUnlocked(f);
    for (var i = 0; i < 3; i++) {
      s = ok(f.crops.prepareSoil(s, 'vf_0'));
    }
    s = ok(f.crops.water(ok(f.crops.plantSeed(s, 'vf_0', 'carrot')), 'vf_0'));
    s = ok(f.crops.advanceGrowth(s, 'vf_0'));
    await SaveGameManager(store).flush(s);
    final loaded = SaveGameManager(store).load(f).state;
    expect(loaded.cropPlots['vf_0']!.stage, PlotStage.ready);
  });

  test('corrupt primary falls back to the backup and keeps the corrupt copy', () async {
    final store = MemorySaveStore();
    final m = SaveGameManager(store);
    final a = everythingUnlocked(f).copyWith(wallet: const Wallet(coins: 1));
    final b = a.copyWith(wallet: const Wallet(coins: 2));
    await m.flush(a);
    await m.flush(b);
    expect(jsonDecode(store.data[SaveGameManager.backupKey]!)['wallet']['coins'], 1);
    store.data[SaveGameManager.stateKey] = '{not json';
    final r = SaveGameManager(store).load(f);
    expect(r.source, LoadSource.backup);
    expect(r.state.wallet.coins, 1);
    expect(store.data.keys.where((k) => k.startsWith(SaveGameManager.corruptPrefix)), hasLength(1));
  });

  test('both slots corrupt → new game, never a crash; at most 2 corrupt copies', () {
    final store = MemorySaveStore()
      ..data[SaveGameManager.stateKey] = '[]'
      ..data[SaveGameManager.backupKey] = 'garbage';
    final r = SaveGameManager(store).load(f);
    expect(r.source, LoadSource.newGame);
    SaveGameManager(store).load(f);
    expect(store.data.keys.where((k) => k.startsWith(SaveGameManager.corruptPrefix)).length, lessThanOrEqualTo(2));
  });

  test('ordinary saves are debounced to one write per 300 ms', () {
    fakeAsync((async) {
      final store = MemorySaveStore();
      final m = SaveGameManager(store);
      var s = f.newGame();
      for (var i = 0; i < 20; i++) {
        s = s.copyWith(wallet: Wallet(coins: i));
        m.schedule(s);
        async.elapse(const Duration(milliseconds: 50));
      }
      expect(store.data.containsKey(SaveGameManager.stateKey), isFalse);
      async.elapse(const Duration(milliseconds: 400));
      async.flushMicrotasks();
      expect(jsonDecode(store.data[SaveGameManager.stateKey]!)['wallet']['coins'], 19);
    });
  });

  test('flush writes immediately and skips unchanged states', () async {
    final store = MemorySaveStore();
    final m = SaveGameManager(store);
    final s = f.newGame();
    await m.flush(s);
    final writes = store.writes;
    await m.flush(s);
    expect(store.writes, writes);
  });

  test('reset clears saves but keeps settings', () async {
    final store = MemorySaveStore();
    final m = SaveGameManager(store);
    final s = everythingUnlocked(f).copyWith(settings: const Settings(music: false));
    await m.flush(s);
    final fresh = await m.reset(f, s.settings);
    expect(store.data.containsKey(SaveGameManager.stateKey), isFalse);
    expect(fresh.settings.music, isFalse);
    expect(fresh.unlocks, isNot(contains('location:market')));
  });

  test('sanitiser drops unknown ids and refunds invalid sessions', () {
    final s = everythingUnlocked(f).copyWith(
      inventory: {'carrot': 2, 'dragonfruit': 5, 'milk': -3},
      unlocks: {'crop:carrot', 'crop:moonbean', 'mode:marketDay'},
      processing: const ProcessingSession(recipeId: 'old_recipe', reserved: {'carrot': 3}),
      decorations: {'garden_1': 'pine_tree', 'nowhere': 'pine_tree', 'garden_2': 'ufo'},
      upgrades: {'U02', 'U99'},
    );
    final clean = sanitize(s, f.catalog);
    expect(clean.inventory, {'carrot': 5});
    expect(clean.unlocks, {'crop:carrot', 'mode:marketDay'});
    expect(clean.processing, isNull);
    expect(clean.decorations, {'garden_1': 'pine_tree'});
    expect(clean.upgrades, {'U02'});
  });

  test('lenient decoding: wrong types and unknown enum values use defaults', () {
    final json = f.newGame().toJson()
      ..['wallet'] = {'coins': 'many', 'stars': 3}
      ..['session'] = {'mode': 'spaceMode'}
      ..['futureField'] = 1;
    final s = SaveGameManager.decode(jsonEncode(json), f.catalog);
    expect(s.wallet, const Wallet(coins: 0, stars: 3));
    expect(s.session.mode, GameMode.story);
  });

  test('migration runs to the current schema', () {
    expect(migrate({'schemaVersion': 1})['schemaVersion'], 1);
    expect(FarmState.currentSchemaVersion, 1);
  });
}
