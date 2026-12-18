import 'dart:io';

import 'package:farm_game/domain/state/farm_state.dart';
import 'package:farm_game/infrastructure/save/save_game_manager.dart';
import 'package:farm_game/infrastructure/save/save_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import '../domain/helpers.dart';

void main() {
  test('Hive store persists a save across reopen', () async {
    final dir = await Directory.systemTemp.createTemp('little_farm_hive');
    addTearDown(() => dir.delete(recursive: true));
    final f = services();
    final s = everythingUnlocked(f).copyWith(wallet: const Wallet(coins: 42));
    final store = await HiveSaveStore.open(dir.path);
    await SaveGameManager(store).flush(s);
    await Hive.close();
    final reopened = await HiveSaveStore.open(dir.path);
    final loaded = SaveGameManager(reopened).load(f);
    expect(loaded.source, LoadSource.primary);
    expect(loaded.state, s);
    await Hive.close();
  });
}
