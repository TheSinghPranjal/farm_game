import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../shapes.dart';
import 'produce.dart';

/// Animal products and processed goods (PRODUCT_PROCESSING_SPECIFICATION.md).
const productIds = [
  'milk', 'egg', 'wool', 'honey', 'flour', 'bread', 'cheese', 'butter',
  'strawberry_jam', 'apple_juice', 'orange_juice', 'milk_bottle', 'honey_jar', 'yarn',
];

const _c = Offset(80, 84);
const _s = 58.0;

final Map<String, ItemPainter> productPainters = {
  'milk': paintMilkCan,
  'egg': paintEggs,
  'wool': paintWool,
  'honey': paintHoneycomb,
  'flour': paintFlourSack,
  'bread': paintBread,
  'cheese': paintCheese,
  'butter': paintButter,
  'strawberry_jam': (b, c, s) => paintJar(b, c, s, const Color(0xFFD9505F), Palette.barn),
  'apple_juice': (b, c, s) => paintJuiceBottle(b, c, s, const Color(0xFFF2C14E), 'apple'),
  'orange_juice': (b, c, s) => paintJuiceBottle(b, c, s, const Color(0xFFF2A03D), 'orange'),
  'milk_bottle': paintMilkBottle,
  'honey_jar': (b, c, s) => paintJar(b, c, s, const Color(0xFFF0B640), Palette.sunflower, label: true),
  'yarn': paintYarn,
};

List<ArtAsset> productArt() => [
      for (final id in productIds)
        ArtAsset('product/$id', const Size(160, 160), (b, s) => productPainters[id]!(b, _c, _s),
            anchor: const Offset(0.5, 0.5)),
      ArtAsset('product/crate', const Size(220, 160), (b, s) => paintCrate(b, const Rect.fromLTWH(14, 30, 192, 116), Palette.wood)),
      ArtAsset('product/crate_red', const Size(220, 160), (b, s) => paintCrate(b, const Rect.fromLTWH(14, 30, 192, 116), Palette.barn)),
      ArtAsset('product/crate_green', const Size(220, 160), (b, s) => paintCrate(b, const Rect.fromLTWH(14, 30, 192, 116), Palette.leaf)),
      ArtAsset('product/crate_blue', const Size(220, 160), (b, s) => paintCrate(b, const Rect.fromLTWH(14, 30, 192, 116), Palette.sea)),
      ArtAsset('product/sack', const Size(160, 180), (b, s) => paintFlourSack(b, const Offset(80, 100), 64)),
    ];

void _gloss(Brush b, Rect r) {
  b.canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.shortestSide / 2)), Paint()..color = Palette.cream.op(0.6));
}

void paintMilkCan(Brush b, Offset c, double s) {
  final body = Path()
    ..moveTo(c.dx - s * 0.5, c.dy + s * 0.85)
    ..lineTo(c.dx - s * 0.55, c.dy - s * 0.15)
    ..quadraticBezierTo(c.dx - s * 0.55, c.dy - s * 0.4, c.dx - s * 0.28, c.dy - s * 0.52)
    ..lineTo(c.dx + s * 0.28, c.dy - s * 0.52)
    ..quadraticBezierTo(c.dx + s * 0.55, c.dy - s * 0.4, c.dx + s * 0.55, c.dy - s * 0.15)
    ..lineTo(c.dx + s * 0.5, c.dy + s * 0.85)
    ..close();
  b.shape(body, const Color(0xFFC9D3D6));
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, -s * 0.62), width: s * 0.62, height: s * 0.28), 6), const Color(0xFFB7C2C6));
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, -s * 0.8), width: s * 0.72, height: s * 0.14), 5), const Color(0xFFA6B2B6));
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, s * 0.2), width: s * 1.0, height: s * 0.36), 6), Palette.sea.tint(0.3), lineWidth: 1.6);
  b.shape(Shapes.drop(c + Offset(0, s * 0.26), s * 0.1), Palette.cream, lineWidth: 1.2, blotches: 0);
  _gloss(b, Rect.fromLTWH(c.dx - s * 0.38, c.dy - s * 0.25, s * 0.1, s * 0.9));
}

void paintEggs(Brush b, Offset c, double s) {
  final nest = Shapes.oval(c + Offset(0, s * 0.45), s * 1.7, s * 0.7);
  b.shape(nest, Palette.woodLight);
  for (final o in const [Offset(-0.4, 0.0), Offset(0.4, -0.02), Offset(0, -0.18)]) {
    b.shape(Shapes.oval(c + Offset(o.dx * s, o.dy * s), s * 0.62, s * 0.8), Palette.cream.shade(0.04));
  }
  for (var i = -3; i <= 3; i++) {
    b.stroke(Shapes.curve([c + Offset(i * s * 0.22, s * 0.25), c + Offset(i * s * 0.22 + 8, s * 0.6)]), Palette.wood, width: 1.6, alpha: 0.7);
  }
}

void paintWool(Brush b, Offset c, double s) {
  b.shape(Shapes.puffy(c + Offset(0, s * 0.1), s * 0.85, s * 0.6, bumps: 8, bumpiness: 0.2), Palette.cream.shade(0.03));
  for (var i = 0; i < 6; i++) {
    final a = i * 1.1;
    b.stroke(Shapes.curve([c + Offset(math.cos(a) * s * 0.4, math.sin(a) * s * 0.25), c + Offset(math.cos(a) * s * 0.4 + 8, math.sin(a) * s * 0.25 - 6), c + Offset(math.cos(a) * s * 0.4 + 12, math.sin(a) * s * 0.25 + 2)]), Palette.greyWool.shade(0.15), width: 1.4, alpha: 0.6);
  }
}

void paintHoneycomb(Brush b, Offset c, double s) {
  final frame = Rect.fromCenter(center: c, width: s * 1.6, height: s * 1.3);
  b.shape(Shapes.rrect(frame, 6), Palette.wood);
  final inner = frame.deflate(s * 0.12);
  b.shape(Shapes.rrect(inner, 4), const Color(0xFFF0B640), lineWidth: 1.4);
  b.canvas.save();
  b.canvas.clipRect(inner);
  final r = s * 0.13;
  for (var y = inner.top; y < inner.bottom + r; y += r * 1.5) {
    final row = ((y - inner.top) / (r * 1.5)).round();
    for (var x = inner.left + (row.isOdd ? r * 0.87 : 0); x < inner.right + r; x += r * 1.74) {
      final hex = [for (var k = 0; k < 6; k++) Offset(x + math.cos(k * math.pi / 3 + math.pi / 6) * r, y + math.sin(k * math.pi / 3 + math.pi / 6) * r)];
      b.stroke(Shapes.polygon(hex), const Color(0xFFF0B640).shade(0.3), width: 1.2, alpha: 0.6);
    }
  }
  b.canvas.restore();
  b.shape(Shapes.drop(c + Offset(s * 0.3, s * 0.62), s * 0.12), const Color(0xFFF0B640), lineWidth: 1.2, blotches: 0);
}

void paintFlourSack(Brush b, Offset c, double s) {
  final sack = Shapes.blob([
    c + Offset(-s * 0.45, -s * 0.6),
    c + Offset(0, -s * 0.5),
    c + Offset(s * 0.45, -s * 0.6),
    c + Offset(s * 0.7, s * 0.3),
    c + Offset(s * 0.5, s * 0.85),
    c + Offset(-s * 0.5, s * 0.85),
    c + Offset(-s * 0.7, s * 0.3),
  ]);
  b.shape(sack, const Color(0xFFEDE0C8));
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, -s * 0.5), width: s * 0.6, height: s * 0.14), 4), Palette.barn, lineWidth: 1.4);
  paintWheatHead(b, c + Offset(0, s * 0.45), s * 0.6);
}

void paintBread(Brush b, Offset c, double s) {
  final loaf = Shapes.blob([
    c + Offset(-s * 0.95, s * 0.35),
    c + Offset(-s * 0.85, -s * 0.25),
    c + Offset(-s * 0.3, -s * 0.55),
    c + Offset(s * 0.35, -s * 0.55),
    c + Offset(s * 0.85, -s * 0.25),
    c + Offset(s * 0.95, s * 0.35),
    c + Offset(0, s * 0.5),
  ]);
  b.shape(loaf, const Color(0xFFD9A05B));
  for (var i = -1; i <= 1; i++) {
    b.stroke(Shapes.curve([c + Offset(i * s * 0.45 - s * 0.12, -s * 0.38), c + Offset(i * s * 0.45 + s * 0.12, -s * 0.05)]), const Color(0xFFF3D9A6), width: 4);
  }
}

void paintCheese(Brush b, Offset c, double s) {
  b.shape(Shapes.blob([
    c + Offset(-s * 0.9, -s * 0.15),
    c + Offset(-s * 0.2, -s * 0.55),
    c + Offset(s * 0.6, -s * 0.4),
    c + Offset(s * 0.9, 0),
    c + Offset(s * 0.85, s * 0.45),
    c + Offset(-s * 0.85, s * 0.45),
  ], tension: 0.4), Palette.lemon);
  b.shape(Shapes.blob([c + Offset(-s * 0.9, -s * 0.15), c + Offset(s * 0.9, 0), c + Offset(s * 0.85, s * 0.45), c + Offset(-s * 0.85, s * 0.45)], tension: 0.2), Palette.lemon.shade(0.08));
  for (final o in const [Offset(-0.45, 0.2), Offset(0.2, 0.25), Offset(0.55, 0.1), Offset(-0.1, -0.2)]) {
    b.shape(Shapes.circle(c + Offset(o.dx * s, o.dy * s), s * 0.09), Palette.lemon.shade(0.22), lineWidth: 1, blotches: 0, bloom: false);
  }
}

void paintButter(Brush b, Offset c, double s) {
  b.shape(Shapes.oval(c + Offset(0, s * 0.4), s * 1.9, s * 0.6), Palette.sea.tint(0.4));
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, s * 0.05), width: s * 1.2, height: s * 0.7), 10), const Color(0xFFF7E08E));
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, -s * 0.22), width: s * 1.2, height: s * 0.18), 6), const Color(0xFFF7E08E).tint(0.2), lineWidth: 1.4);
}

void paintJar(Brush b, Offset c, double s, Color fill, Color lid, {bool label = false}) {
  final jar = Shapes.rrect(Rect.fromCenter(center: c + Offset(0, s * 0.18), width: s * 1.15, height: s * 1.25), s * 0.22);
  b.shape(jar, fill);
  _gloss(b, Rect.fromLTWH(c.dx - s * 0.42, c.dy - s * 0.25, s * 0.12, s * 0.75));
  // Gingham cloth lid tied with string.
  final cloth = Shapes.blob([
    c + Offset(-s * 0.75, -s * 0.38),
    c + Offset(0, -s * 0.72),
    c + Offset(s * 0.75, -s * 0.38),
    c + Offset(s * 0.5, -s * 0.28),
    c + Offset(-s * 0.5, -s * 0.28),
  ]);
  b.shape(cloth, lid.tint(0.35));
  b.canvas.save();
  b.canvas.clipPath(cloth);
  for (var i = -4; i <= 4; i++) {
    b.line(c + Offset(i * s * 0.18, -s * 0.8), c + Offset(i * s * 0.18, -s * 0.2), lid.shade(0.1), width: 3);
  }
  b.canvas.restore();
  b.line(c + Offset(-s * 0.52, -s * 0.33), c + Offset(s * 0.52, -s * 0.33), Palette.woodLight.shade(0.2), width: 3);
  if (label) {
    b.shape(Shapes.oval(c + Offset(0, s * 0.25), s * 0.7, s * 0.45), Palette.cream);
    b.shape(Shapes.puffy(c + Offset(0, s * 0.25), s * 0.12, s * 0.12, bumps: 6), Palette.sunflower, lineWidth: 1, blotches: 0);
  } else {
    b.shape(Shapes.oval(c + Offset(0, s * 0.25), s * 0.7, s * 0.45), Palette.cream);
    paintStrawberry(b, c + Offset(0, s * 0.26), s * 0.17);
  }
}

void paintJuiceBottle(Brush b, Offset c, double s, Color juice, String fruit) {
  final bottle = Path()
    ..moveTo(c.dx - s * 0.12, c.dy - s * 0.85)
    ..lineTo(c.dx + s * 0.12, c.dy - s * 0.85)
    ..lineTo(c.dx + s * 0.14, c.dy - s * 0.45)
    ..quadraticBezierTo(c.dx + s * 0.48, c.dy - s * 0.35, c.dx + s * 0.48, c.dy)
    ..lineTo(c.dx + s * 0.48, c.dy + s * 0.78)
    ..quadraticBezierTo(c.dx + s * 0.48, c.dy + s * 0.9, c.dx + s * 0.36, c.dy + s * 0.9)
    ..lineTo(c.dx - s * 0.36, c.dy + s * 0.9)
    ..quadraticBezierTo(c.dx - s * 0.48, c.dy + s * 0.9, c.dx - s * 0.48, c.dy + s * 0.78)
    ..lineTo(c.dx - s * 0.48, c.dy)
    ..quadraticBezierTo(c.dx - s * 0.48, c.dy - s * 0.35, c.dx - s * 0.14, c.dy - s * 0.45)
    ..close();
  b.shape(bottle, juice);
  _gloss(b, Rect.fromLTWH(c.dx - s * 0.36, c.dy - s * 0.15, s * 0.1, s * 0.85));
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, -s * 0.9), width: s * 0.32, height: s * 0.16), 4), Palette.leaf, lineWidth: 1.4);
  b.shape(Shapes.oval(c + Offset(0, s * 0.35), s * 0.72, s * 0.62), Palette.cream);
  fruitItemPainters[fruit]!(b, c + Offset(0, s * 0.37), s * 0.2);
}

void paintMilkBottle(Brush b, Offset c, double s) {
  final bottle = Path()
    ..moveTo(c.dx - s * 0.2, c.dy - s * 0.75)
    ..lineTo(c.dx + s * 0.2, c.dy - s * 0.75)
    ..quadraticBezierTo(c.dx + s * 0.22, c.dy - s * 0.35, c.dx + s * 0.42, c.dy - s * 0.15)
    ..lineTo(c.dx + s * 0.42, c.dy + s * 0.9)
    ..lineTo(c.dx - s * 0.42, c.dy + s * 0.9)
    ..lineTo(c.dx - s * 0.42, c.dy - s * 0.15)
    ..quadraticBezierTo(c.dx - s * 0.22, c.dy - s * 0.35, c.dx - s * 0.2, c.dy - s * 0.75)
    ..close();
  b.shape(bottle, Palette.cream);
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, -s * 0.8), width: s * 0.48, height: s * 0.16), 5), Palette.sea, lineWidth: 1.4);
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, s * 0.4), width: s * 0.84, height: s * 0.42), 4), Palette.sea.tint(0.4), lineWidth: 1.4);
  b.shape(Shapes.drop(c + Offset(0, s * 0.46), s * 0.09), Palette.cream, lineWidth: 1, blotches: 0);
}

void paintYarn(Brush b, Offset c, double s) {
  final ball = Shapes.circle(c, s * 0.7);
  b.shape(ball, Palette.pink);
  b.canvas.save();
  b.canvas.clipPath(ball);
  for (var i = -3; i <= 3; i++) {
    b.stroke(Shapes.curve([c + Offset(-s, i * s * 0.2 - s * 0.3), c + Offset(0, i * s * 0.2), c + Offset(s, i * s * 0.2 + s * 0.3)]), Palette.pink.shade(0.25), width: 1.8, alpha: 0.6);
  }
  b.canvas.restore();
  b.stroke(Shapes.curve([c + Offset(s * 0.55, s * 0.45), c + Offset(s * 0.9, s * 0.7), c + Offset(s * 0.7, s * 0.9)]), Palette.pink.shade(0.2), width: 2.4);
}

void paintCrate(Brush b, Rect r, Color stain) {
  b.shadow(Rect.fromCenter(center: r.bottomCenter + const Offset(0, 4), width: r.width * 0.95, height: 18));
  b.shape(Shapes.rrect(r, 8), Color.lerp(Palette.woodLight, stain, 0.35)!);
  for (var i = 1; i < 3; i++) {
    final y = r.top + r.height * i / 3;
    b.line(Offset(r.left + 6, y), Offset(r.right - 6, y), Palette.woodDark, width: 2);
  }
  for (final x in [r.left + 14, r.right - 14]) {
    b.line(Offset(x, r.top + 6), Offset(x, r.bottom - 6), Palette.woodDark, width: 2);
  }
}
