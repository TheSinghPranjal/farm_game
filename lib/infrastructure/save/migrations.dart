import '../../domain/core/json.dart';
import '../../domain/state/farm_state.dart';

/// Ordered pure migrations: `migrations[n]` upgrades a version-n save map to
/// version n+1 (SAVE_GAME_SPECIFICATION.md §4.4). Version 1 is the first
/// shipped schema, so the table is empty for now.
final Map<int, Json Function(Json)> migrations = {};

/// Migrates [json] to [FarmState.currentSchemaVersion]. Saves from a newer
/// app are read leniently as-is (unknown fields are ignored).
Json migrate(Json json) {
  var v = jInt(json['schemaVersion'], 1);
  var out = json;
  while (v < FarmState.currentSchemaVersion) {
    final step = migrations[v];
    if (step == null) throw StateError('No migration from schema v$v');
    out = step(out);
    v++;
    out = {...out, 'schemaVersion': v};
  }
  return out;
}
