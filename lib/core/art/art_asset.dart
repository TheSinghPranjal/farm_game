import 'dart:ui';

import 'brush.dart';

/// Paints one asset into a canvas whose coordinate space is the asset's
/// design [ArtAsset.size] (1920×1080 reference scale).
typedef ArtPaint = void Function(Brush b, Size size);

/// A single reusable illustrated asset (docs/ASSET_BIBLE.md §4).
class ArtAsset {
  const ArtAsset(
    this.id,
    this.size,
    this.paint, {
    this.anchor = const Offset(0.5, 0.92),
  });

  /// Hierarchical id, e.g. `crop/carrot/sprout`.
  final String id;

  /// Design size in reference pixels.
  final Size size;

  /// Ground-contact point as a fraction of [size] (used to place sprites).
  final Offset anchor;

  final ArtPaint paint;

  String get family => id.split('/').first;

  /// Stable seed derived from the id (FNV-1a), independent of String.hashCode.
  int get seed {
    var h = 0x811c9dc5;
    for (final c in id.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0x7fffffff;
    }
    return h;
  }

  /// Paints the asset at its design size onto [canvas].
  void paintOn(Canvas canvas) => paint(Brush(canvas, seed: seed), size);
}

/// Animation rig: a set of separately rasterised parts positioned in the
/// rig's design space. Parts are transformed at runtime (ANIMATION_SPEC §1).
class RigPart {
  const RigPart(this.name, this.variants, this.offset, {this.pivot = Offset.zero});

  /// Slot name, e.g. `body`, `head`, `eyes`, `tail`.
  final String name;

  /// Variant name → asset id. Must contain `default`.
  final Map<String, String> variants;

  /// Top-left of the part's asset inside the rig box.
  final Offset offset;

  /// Pivot (in rig space) used for rotations.
  final Offset pivot;

  String get defaultAsset => variants['default']!;
}

class RigDef {
  const RigDef(this.id, this.size, this.parts, {this.anchor = const Offset(0.5, 0.95)});

  final String id;
  final Size size;
  final List<RigPart> parts;
  final Offset anchor;
}
