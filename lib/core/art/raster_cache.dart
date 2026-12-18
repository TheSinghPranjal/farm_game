import 'dart:collection';
import 'dart:ui' as ui;

import 'art_asset.dart';
import 'art_registry.dart';

/// Rasterises painted assets once per (id, scale bucket) and keeps them in an
/// LRU cache bounded by a byte budget (ANIMATION_SPECIFICATION.md §9).
class ArtRasterCache {
  ArtRasterCache({this.budgetBytes = 96 * 1024 * 1024});

  static final ArtRasterCache instance = ArtRasterCache();

  final int budgetBytes;
  final LinkedHashMap<String, ui.Image> _images = LinkedHashMap();
  int _bytes = 0;

  int get bytesUsed => _bytes;
  int get length => _images.length;

  /// Scale buckets avoid re-rasterising for tiny size changes.
  static double bucket(double scale) {
    final s = scale.clamp(0.125, 4.0);
    if (s <= 0.5) return (s * 8).ceil() / 8;
    return (s * 4).ceil() / 4;
  }

  ui.Image imageFor(String id, double scale) =>
      image(ArtRegistry.instance.asset(id), scale);

  ui.Image image(ArtAsset asset, double scale) {
    final b = bucket(scale);
    final key = '${asset.id}@$b';
    final hit = _images.remove(key);
    if (hit != null) {
      _images[key] = hit; // move to most-recent
      return hit;
    }
    final img = rasterize(asset, b);
    _images[key] = img;
    _bytes += img.width * img.height * 4;
    _evict();
    return img;
  }

  static ui.Image rasterize(ArtAsset asset, double scale) {
    final w = (asset.size.width * scale).ceil().clamp(1, 8192);
    final h = (asset.size.height * scale).ceil().clamp(1, 8192);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.scale(scale);
    asset.paintOn(canvas);
    final picture = recorder.endRecording();
    final img = picture.toImageSync(w, h);
    picture.dispose();
    return img;
  }

  void _evict() {
    while (_bytes > budgetBytes && _images.length > 1) {
      final key = _images.keys.first;
      final img = _images.remove(key)!;
      _bytes -= img.width * img.height * 4;
      img.dispose();
    }
  }

  /// Drop everything for a family (e.g. leaving a scene).
  void evictFamily(String family) {
    final keys = _images.keys.where((k) => k.startsWith('$family/')).toList();
    for (final k in keys) {
      final img = _images.remove(k)!;
      _bytes -= img.width * img.height * 4;
      img.dispose();
    }
  }

  void clear() {
    for (final img in _images.values) {
      img.dispose();
    }
    _images.clear();
    _bytes = 0;
  }
}
