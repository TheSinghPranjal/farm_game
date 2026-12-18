/// Lenient JSON readers: unknown or malformed values fall back to defaults
/// instead of throwing (ENTITY_MODELS.md §5).
typedef Json = Map<String, dynamic>;

int jInt(Object? v, [int d = 0]) => v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? d : d);
double jDouble(Object? v, [double d = 0]) => v is num ? v.toDouble() : d;
bool jBool(Object? v, [bool d = false]) => v is bool ? v : d;
String jStr(Object? v, [String d = '']) => v is String ? v : d;
String? jStrN(Object? v) => v is String ? v : null;
Json jMap(Object? v) => v is Map ? v.map((k, val) => MapEntry('$k', val)) : <String, dynamic>{};
List<dynamic> jList(Object? v) => v is List ? v : const [];
List<String> jStrList(Object? v) => [for (final e in jList(v)) if (e is String) e];
Set<String> jStrSet(Object? v) => jStrList(v).toSet();
Map<String, int> jIntMap(Object? v) => {for (final e in jMap(v).entries) e.key: jInt(e.value)};

T jEnum<T extends Enum>(List<T> values, Object? v, T d) {
  if (v is! String) return d;
  for (final e in values) {
    if (e.name == v) return e;
  }
  return d;
}

Map<String, T> jObjMap<T>(Object? v, T Function(Json j) f) => {
      for (final e in jMap(v).entries)
        if (e.value is Map) e.key: f(jMap(e.value)),
    };

List<String> sortedList(Iterable<String> s) => s.toList()..sort();

/// Stable FNV-1a hash (deterministic across runs and platforms) for seeded
/// gameplay choices such as weed counts.
int stableHash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}
