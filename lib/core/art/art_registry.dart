import 'dart:ui';

import '../constants/palette.dart';
import 'art_asset.dart';
import 'library/library.dart';
import 'shapes.dart';

/// Resolves asset ids to painted assets and rigs. Built once from the art
/// library; lookups are O(1).
class ArtRegistry {
  ArtRegistry._(List<ArtAsset> assets, List<RigDef> rigs)
      : _assets = {for (final a in assets) a.id: a},
        _rigs = {for (final r in rigs) r.id: r} {
    assert(_assets.length == assets.length, 'Duplicate asset id in library');
  }

  static final ArtRegistry instance = ArtRegistry._(allArt(), allRigs());

  final Map<String, ArtAsset> _assets;
  final Map<String, RigDef> _rigs;

  Iterable<ArtAsset> get assets => _assets.values;
  Iterable<RigDef> get rigs => _rigs.values;
  Iterable<String> get ids => _assets.keys;

  bool has(String id) => _assets.containsKey(id);

  ArtAsset asset(String id) => _assets[id] ?? _missing(id);

  RigDef rig(String id) {
    final r = _rigs[id];
    if (r == null) throw ArgumentError('Unknown rig "$id"');
    return r;
  }

  Iterable<ArtAsset> family(String family) =>
      _assets.values.where((a) => a.family == family);

  /// Soft placeholder that never crashes the game (also flagged by tests).
  ArtAsset _missing(String id) {
    assert(false, 'Missing art asset "$id"');
    return ArtAsset(id, const Size(100, 100), (b, s) {
      b.shape(Shapes.circle(const Offset(50, 50), 40), Palette.lavender);
    });
  }
}
