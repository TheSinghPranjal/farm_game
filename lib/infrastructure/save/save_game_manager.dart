import 'dart:async';
import 'dart:convert';

import '../../domain/catalog/game_catalog.dart';
import '../../domain/core/json.dart';
import '../../domain/services/farm_services.dart';
import '../../domain/state/farm_state.dart';
import 'migrations.dart';
import 'sanitizer.dart';
import 'save_store.dart';

/// How a save was loaded (diagnostics and tests).
enum LoadSource { primary, backup, newGame }

class LoadResult {
  const LoadResult(this.state, this.source);
  final FarmState state;
  final LoadSource source;
}

/// Debounced write-through persistence with a backup slot and corruption
/// recovery (SAVE_GAME_SPECIFICATION.md).
class SaveGameManager {
  SaveGameManager(this.store, {this.debounce = const Duration(milliseconds: 300), this.appVersion = '1.0.0', void Function(String)? log})
      : _log = log ?? ((_) {});

  static const stateKey = 'state';
  static const backupKey = 'state_backup';
  static const metaKey = 'meta';
  static const corruptPrefix = 'state_corrupt_';
  static const maxCorruptCopies = 2;

  final SaveStore store;
  final Duration debounce;
  final String appVersion;
  final void Function(String) _log;

  Timer? _timer;
  FarmState? _pending;
  String? _lastWritten;
  int _saveCount = 0;
  Future<void> _chain = Future.value();

  /// Load → (backup) → new game, then migrate, sanitise and resolve.
  LoadResult load(FarmServices f) {
    for (final (key, source) in const [(stateKey, LoadSource.primary), (backupKey, LoadSource.backup)]) {
      final raw = store.read(key);
      if (raw == null) continue;
      try {
        final state = decode(raw, f.catalog);
        _lastWritten = raw;
        return LoadResult(f.resolveInterrupted(state), source);
      } catch (e) {
        _log('Save "$key" unreadable: $e');
        _keepCorrupt(raw);
      }
    }
    return LoadResult(f.newGame(), LoadSource.newGame);
  }

  static FarmState decode(String raw, GameCatalog catalog) {
    final json = jsonDecode(raw);
    if (json is! Map) throw const FormatException('save is not a JSON object');
    return sanitize(FarmState.fromJson(migrate(jMap(json))), catalog);
  }

  void _keepCorrupt(String raw) {
    final existing = store.keys.where((k) => k.startsWith(corruptPrefix)).toList()..sort();
    if (existing.length >= maxCorruptCopies) return;
    unawaited(store.write('$corruptPrefix${existing.length}', raw));
  }

  /// Debounced save (ordinary actions).
  void schedule(FarmState s) {
    _pending = s;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(flush()));
  }

  /// Writes now (lifecycle pause, rewards). Safe to call repeatedly.
  Future<void> flush([FarmState? s]) {
    if (s != null) _pending = s;
    _timer?.cancel();
    _timer = null;
    final state = _pending;
    _pending = null;
    if (state == null) return _chain;
    _chain = _chain.then((_) => _write(state)).catchError((Object e) => _log('Save failed: $e'));
    return _chain;
  }

  Future<void> _write(FarmState s) async {
    final raw = jsonEncode(s.toJson());
    if (raw == _lastWritten) return;
    if (_lastWritten != null) await store.write(backupKey, _lastWritten!);
    await store.write(stateKey, raw);
    _saveCount++;
    await store.write(metaKey, jsonEncode({'schemaVersion': s.schemaVersion, 'savedAt': DateTime.now().toIso8601String(), 'appVersion': appVersion, 'saveCount': _saveCount}));
    await store.flush();
    _lastWritten = raw;
  }

  bool get hasPendingWrite => _pending != null;

  /// Parent "Start a new farm": clears saves, keeps settings.
  Future<FarmState> reset(FarmServices f, Settings keep) async {
    _timer?.cancel();
    _pending = null;
    await _chain;
    await store.delete(stateKey);
    await store.delete(backupKey);
    _lastWritten = null;
    return f.newGame().copyWith(settings: keep);
  }

  void dispose() => _timer?.cancel();
}
