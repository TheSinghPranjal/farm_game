import 'package:hive_ce/hive.dart';

/// Minimal key → string storage so the save manager is testable without
/// disk IO.
abstract class SaveStore {
  String? read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Iterable<String> get keys;
  Future<void> flush();
}

class MemorySaveStore implements SaveStore {
  final Map<String, String> data = {};
  int writes = 0;

  @override
  String? read(String key) => data[key];

  @override
  Future<void> write(String key, String value) async {
    writes++;
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async => data.remove(key);

  @override
  Iterable<String> get keys => data.keys;

  @override
  Future<void> flush() async {}
}

/// Hive CE box `little_farm` holding JSON strings (SAVE_GAME_SPECIFICATION.md §1).
class HiveSaveStore implements SaveStore {
  HiveSaveStore._(this._box);

  static const boxName = 'little_farm';

  /// Opens the box inside [directory] (the app-support directory, not
  /// user-visible documents).
  static Future<HiveSaveStore> open(String directory) async {
    Hive.init(directory);
    return HiveSaveStore._(await Hive.openBox<String>(boxName));
  }

  final Box<String> _box;

  @override
  String? read(String key) => _box.get(key);

  @override
  Future<void> write(String key, String value) => _box.put(key, value);

  @override
  Future<void> delete(String key) => _box.delete(key);

  @override
  Iterable<String> get keys => _box.keys.cast<String>();

  @override
  Future<void> flush() => _box.flush();
}
