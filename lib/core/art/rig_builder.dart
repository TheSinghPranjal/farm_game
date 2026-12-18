import 'dart:ui';

import 'art_asset.dart';
import 'brush.dart';

/// One drawable part of a rig, painted in rig space and cropped to [rect].
class PartSpec {
  const PartSpec(this.slot, this.rect, this.paint, {this.variant = 'default', this.pivot});

  final String slot;
  final String variant;
  final Rect rect;
  final void Function(Brush b) paint;
  final Offset? pivot;
}

class RigBuild {
  RigBuild(this.assets, this.rig);
  final List<ArtAsset> assets;
  final RigDef rig;
}

/// Turns part specs into per-part assets (`<id>/<slot>[_<variant>]`), a
/// [RigDef] (slots in paint order) and composite pose assets
/// (`<id>/<pose>`) that paint every slot with the pose's chosen variants.
/// A pose value may carry a tint: `variant@#RRGGBB` (modulates neutral art).
RigBuild buildRig(
  String id,
  Size size,
  List<PartSpec> parts, {
  Map<String, Map<String, String>> poses = const {'idle': {}},
  Offset anchor = const Offset(0.5, 0.95),
}) {
  String assetId(PartSpec p) => p.variant == 'default' ? '$id/${p.slot}' : '$id/${p.slot}_${p.variant}';

  final assets = <ArtAsset>[
    for (final p in parts)
      ArtAsset(assetId(p), p.rect.size, (b, s) {
        b.canvas.translate(-p.rect.left, -p.rect.top);
        p.paint(b);
      }, anchor: const Offset(0.5, 0.5)),
  ];

  final slots = <String>[];
  for (final p in parts) {
    if (!slots.contains(p.slot)) slots.add(p.slot);
  }
  final rigParts = <RigPart>[
    for (final slot in slots)
      () {
        final variants = parts.where((p) => p.slot == slot).toList();
        final def = variants.firstWhere((p) => p.variant == 'default', orElse: () => variants.first);
        return RigPart(
          slot,
          {
            'default': assetId(def),
            for (final v in variants) v.variant: assetId(v),
          },
          def.rect.topLeft,
          pivot: def.pivot ?? def.rect.center,
        );
      }(),
  ];

  for (final pose in poses.entries) {
    assets.add(ArtAsset('$id/${pose.key}', size, (b, s) {
      for (final slot in slots) {
        final raw = pose.value[slot] ?? 'default';
        final at = raw.indexOf('@');
        final want = at < 0 ? raw : raw.substring(0, at);
        final tint = at < 0 ? null : parseTint(raw.substring(at + 1));
        if (want == 'none') continue;
        final spec = parts.firstWhere(
          (p) => p.slot == slot && p.variant == want,
          orElse: () => parts.firstWhere((p) => p.slot == slot && p.variant == 'default'),
        );
        b.canvas.save();
        b.canvas.clipRect(spec.rect);
        if (tint != null) {
          b.canvas.saveLayer(spec.rect, Paint()..colorFilter = ColorFilter.mode(tint, BlendMode.modulate));
        }
        spec.paint(b);
        if (tint != null) b.canvas.restore();
        b.canvas.restore();
      }
    }, anchor: anchor));
  }

  return RigBuild(assets, RigDef(id, size, rigParts, anchor: anchor));
}

/// Parses `#RRGGBB` / `RRGGBB` into an opaque colour.
Color parseTint(String hex) {
  final h = hex.replaceFirst('#', '');
  return Color(0xFF000000 | int.parse(h, radix: 16));
}
