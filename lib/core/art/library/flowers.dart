import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../shapes.dart';
import 'produce.dart';

/// Flower garden: 5 flowers × (seedling, bud, bloom, cut, packet) + bouquet.
const flowerIds = ['tulip', 'rose', 'daisy', 'lavender', 'poppy'];

const _size = Size(160, 260);
const _base = Offset(80, 245);

List<ArtAsset> flowerArt() => [
      for (final id in flowerIds) ...[
        ArtAsset('flower/$id/seedling', _size, (b, s) => _flower(b, id, 0)),
        ArtAsset('flower/$id/bud', _size, (b, s) => _flower(b, id, 1)),
        ArtAsset('flower/$id/bloom', _size, (b, s) => _flower(b, id, 2)),
        ArtAsset('flower/$id/cut', _size, (b, s) => _flower(b, id, 3)),
        ArtAsset('flower/$id/packet', const Size(150, 190),
            (b, s) => paintPacket(b, s, (b, c, r) => paintFlowerHead(b, c, r * 0.9, id), band: Palette.lavender),
            anchor: const Offset(0.5, 0.5)),
      ],
      ArtAsset('flower/bouquet', const Size(180, 220), (b, s) => paintBouquet(b, const Offset(90, 110), 1),
          anchor: const Offset(0.5, 0.5)),
    ];

void paintBouquet(Brush b, Offset c, double k) {
  const heads = ['tulip', 'daisy', 'rose', 'poppy', 'lavender'];
  const offs = [Offset(-40, -55), Offset(0, -72), Offset(38, -52), Offset(-18, -28), Offset(24, -24)];
  for (var i = 0; i < heads.length; i++) {
    b.line(c + Offset(0, 50) * k, c + offs[i] * k, Palette.leaf.shade(0.1), width: 4 * k);
  }
  for (var i = 0; i < heads.length; i++) {
    paintFlowerHead(b, c + offs[i] * k, 24 * k, heads[i]);
  }
  final wrap = Shapes.polygon([c + Offset(-48, -10) * k, c + Offset(48, -10) * k, c + Offset(12, 90) * k, c + Offset(-12, 90) * k]);
  b.shape(wrap, Palette.cream.shade(0.06));
  b.shape(Shapes.heart(c + Offset(0, 34) * k, 14 * k), Palette.barn.tint(0.2), lineWidth: 1.6);
}

void _flower(Brush b, String id, int stage) {
  b.shadow(Rect.fromCenter(center: _base, width: 90, height: 16));
  b.shape(Shapes.oval(_base + const Offset(0, -2), 70, 18), Palette.soil, blotches: 0);
  final h = [60.0, 140.0, 160.0, 40.0][stage];
  final stemTop = _base + Offset(0, -h);
  b.stroke(Shapes.curve([_base + const Offset(0, -6), _base + Offset(4, -h * 0.5), stemTop]), Palette.leaf.shade(0.1), width: 5);
  final leafY = stage == 0 ? -30.0 : -60.0;
  final leafLen = stage == 0 ? 30.0 : 48.0;
  b.shape(Shapes.leaf(_base + Offset(0, leafY + 20), _base + Offset(-leafLen, leafY - 10), 18), Palette.leaf, lineWidth: 1.4, blotches: 0);
  b.shape(Shapes.leaf(_base + Offset(2, leafY + 10), _base + Offset(leafLen, leafY - 22), 18), Palette.leaf.shade(0.06), lineWidth: 1.4, blotches: 0);
  final color = flowerColors[id]!;
  switch (stage) {
    case 1:
      b.shape(Shapes.drop(stemTop + const Offset(0, -4), 12), Color.lerp(Palette.leaf, color, 0.5)!, lineWidth: 1.5);
    case 2:
      paintFlowerHead(b, stemTop + const Offset(0, -16), 54, id);
    case 3:
      b.shape(Shapes.oval(stemTop, 10, 6), Palette.leaf.tint(0.3), lineWidth: 1.2, blotches: 0);
  }
}
