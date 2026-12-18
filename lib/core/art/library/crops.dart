import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../shapes.dart';
import 'produce.dart';

/// Field crops: 12 crops × (seed, sprout, growing, mature, harvested, packet)
/// plus plot tiles (CROP_GROWTH_SPECIFICATION.md §4).
const cropIds = [
  'carrot', 'tomato', 'potato', 'radish', 'cabbage', 'corn',
  'onion', 'spinach', 'cucumber', 'pumpkin', 'wheat', 'sunflower',
];

const _plantSize = Size(240, 300);
const _base = Offset(120, 270);
const _itemSize = Size(160, 160);

List<ArtAsset> cropArt() => [
      for (final id in cropIds) ...[
        ArtAsset('crop/$id/seed', _plantSize, (b, s) => _seedStage(b, id)),
        ArtAsset('crop/$id/sprout', _plantSize, (b, s) => _sproutStage(b, id)),
        ArtAsset('crop/$id/growing', _plantSize, (b, s) => _plant(b, id, mature: false)),
        ArtAsset('crop/$id/mature', _plantSize, (b, s) => _plant(b, id, mature: true)),
        ArtAsset('crop/$id/harvested', _itemSize,
            (b, s) => cropItemPainters[id]!(b, const Offset(80, 86), 58),
            anchor: const Offset(0.5, 0.5)),
        ArtAsset('crop/$id/packet', const Size(150, 190), (b, s) => _packet(b, s, id),
            anchor: const Offset(0.5, 0.5)),
      ],
      ..._plotArt(),
    ];

// ---------------------------------------------------------------- helpers --

void _mound(Brush b, {double w = 120}) {
  b.shadow(Rect.fromCenter(center: _base + const Offset(0, 8), width: w * 1.1, height: 22));
  b.shape(
    Shapes.blob([
      _base + Offset(-w / 2, 10),
      _base + Offset(-w * 0.3, -10),
      _base + Offset(0, -16),
      _base + Offset(w * 0.3, -10),
      _base + Offset(w / 2, 10),
      _base + Offset(0, 16),
    ]),
    Palette.soil,
    blotches: 0.5,
  );
}

void _stem(Brush b, Offset from, Offset to, {double width = 7, Color color = Palette.leaf, double bend = 0}) {
  final mid = Offset.lerp(from, to, 0.5)! + Offset(bend, 0);
  final path = Shapes.curve([from, mid, to]);
  b.canvas.drawPath(
    wobblePath(path, seed: from.dx.round() * 31 + to.dy.round(), amplitude: 0.6),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color,
  );
  b.stroke(path, color.pencil, width: 1.4, alpha: 0.6);
}

/// Rounded broad leaf with a midrib.
void _broadLeaf(Brush b, Offset base, Offset tip, double width, {Color color = Palette.leaf, double bend = 0}) {
  b.shape(Shapes.leaf(base, tip, width, bend: bend), color, lineWidth: 1.6, blotches: 0.4);
  b.stroke(Shapes.curve([base, Offset.lerp(base, tip, 0.5)! + Offset(bend * 10, 0), Offset.lerp(base, tip, 0.85)!]),
      color.tint(0.35), width: 1.4, alpha: 0.8);
}

void _blade(Brush b, Offset base, double h, double lean, {Color color = Palette.leaf, double w = 10}) {
  final tip = base + Offset(lean, -h);
  b.shape(Shapes.leaf(base, tip, w, bend: lean > 0 ? 0.08 : -0.08), color, lineWidth: 1.4, blotches: 0, bloom: false);
}

void _smallFlower(Brush b, Offset c, double r, Color color) {
  for (var i = 0; i < 5; i++) {
    final a = i / 5 * math.pi * 2;
    b.shape(Shapes.circle(c + Offset(math.cos(a), math.sin(a)) * r * 0.6, r * 0.5), color, lineWidth: 1, blotches: 0, bloom: false, wobble: 0.5);
  }
  b.dot(c, r * 0.3, Palette.sunflower.shade(0.2));
}

// ----------------------------------------------------------------- stages --

void _seedStage(Brush b, String id) {
  _mound(b, w: 110);
  final c = _base + const Offset(0, -12);
  switch (id) {
    case 'corn':
      b.shape(Shapes.blob([c + const Offset(-9, -12), c + const Offset(9, -12), c + const Offset(7, 8), c + const Offset(-7, 8)]), Palette.sunflower, lineWidth: 1.6);
    case 'potato':
      paintPotato(b, c + const Offset(0, -2), 22);
    case 'pumpkin':
      b.shape(Shapes.oval(c, 16, 24), Palette.cream.shade(0.05), lineWidth: 1.6);
    case 'sunflower':
      b.shape(Shapes.oval(c, 12, 22), Palette.charcoal, lineWidth: 1.4);
      b.line(c + const Offset(0, -8), c + const Offset(0, 8), Palette.cream, width: 1.6);
    case 'wheat':
      for (final dx in const [-12.0, 0.0, 12.0]) {
        paintSeed(b, c + Offset(dx, dx.abs() * 0.2), 14, color: Palette.sunflower.shade(0.15));
      }
    default:
      paintSeed(b, c, 18);
  }
  // Soil crumbs half-covering the seed.
  b.shape(Shapes.oval(_base + const Offset(0, -2), 70, 16), Palette.soil.shade(0.05), outline: false, blotches: 0);
}

void _sproutStage(Brush b, String id) {
  _mound(b, w: 110);
  final top = _base + const Offset(0, -55);
  if (const {'corn', 'onion', 'wheat'}.contains(id)) {
    final c = id == 'onion' ? Palette.leaf.tint(0.1) : Palette.leaf;
    _blade(b, _base + const Offset(-4, -6), 62, -14, color: c);
    _blade(b, _base + const Offset(4, -6), 74, 10, color: c);
    if (id != 'corn') _blade(b, _base + const Offset(0, -6), 50, -2, color: c.shade(0.08));
    return;
  }
  _stem(b, _base + const Offset(0, -6), top, width: 6, bend: 4);
  final leafColor = id == 'radish' || id == 'spinach' ? Palette.leaf.shade(0.05) : Palette.leaf.tint(0.08);
  b.shape(Shapes.oval(top + const Offset(-22, -4), 42, 24), leafColor, lineWidth: 1.6);
  b.shape(Shapes.oval(top + const Offset(22, -8), 42, 24), leafColor.shade(0.05), lineWidth: 1.6);
}

void _plant(Brush b, String id, {required bool mature}) {
  final g = mature ? 1.0 : 0.7;
  switch (id) {
    case 'carrot':
      _mound(b, w: 120);
      for (var i = -3; i <= 3; i++) {
        final tip = _base + Offset(i * 26 * g, -(150 - i.abs() * 18) * g);
        b.shape(Shapes.leaf(_base + const Offset(0, -10), tip, 22, bend: i * 0.04), i.isEven ? Palette.leaf : Palette.leaf.shade(0.08), lineWidth: 1.4, blotches: 0);
        for (var k = 1; k <= 3; k++) {
          final p = Offset.lerp(_base + const Offset(0, -10), tip, k / 4)!;
          b.shape(Shapes.leaf(p, p + Offset((i >= 0 ? 1 : -1) * 16, -10), 8), Palette.leaf.tint(0.1), lineWidth: 1, blotches: 0, bloom: false);
        }
      }
      if (mature) {
        b.shape(Shapes.blob([_base + const Offset(-24, -6), _base + const Offset(0, -26), _base + const Offset(24, -6), _base + const Offset(0, 4)]), Palette.carrot);
      }
    case 'tomato':
      _mound(b, w: 120);
      b.shape(Shapes.rrect(Rect.fromLTWH(_base.dx + 30, _base.dy - 230 * g, 10, 230 * g), 4), Palette.woodLight, lineWidth: 1.6);
      _stem(b, _base + const Offset(0, -8), _base + Offset(4, -200 * g), width: 8, bend: -14);
      for (var i = 0; i < 6; i++) {
        final y = -50.0 - i * 28 * g;
        final side = i.isEven ? -1 : 1;
        _broadLeaf(b, _base + Offset(0, y), _base + Offset(side * 70.0 * g, y - 30), 34, bend: side * 0.05);
      }
      if (mature) {
        for (final o in const [Offset(-34, -100), Offset(-10, -78), Offset(30, -130), Offset(-28, -160), Offset(18, -170)]) {
          paintTomato(b, _base + o, 20);
        }
      } else {
        for (final o in const [Offset(-30, -80), Offset(26, -110), Offset(-14, -140)]) {
          _smallFlower(b, _base + o, 9, Palette.sunflower);
        }
      }
    case 'potato':
      _mound(b, w: 150);
      for (var i = 0; i < 9; i++) {
        final a = -math.pi / 2 + (i - 4) * 0.33;
        final tip = _base + Offset(math.cos(a) * 110 * g, math.sin(a) * 150 * g - 10);
        _broadLeaf(b, _base + const Offset(0, -10), tip, 40 * g, color: i.isEven ? Palette.leaf : Palette.leaf.shade(0.1));
      }
      if (mature) {
        for (final o in const [Offset(-40, -150), Offset(10, -165), Offset(50, -130)]) {
          _smallFlower(b, _base + o, 10, Palette.cream);
        }
        paintPotato(b, _base + const Offset(-42, 2), 20);
        paintPotato(b, _base + const Offset(38, 6), 17);
      }
    case 'radish':
      _mound(b, w: 120);
      for (var i = -2; i <= 2; i++) {
        _broadLeaf(b, _base + const Offset(0, -12), _base + Offset(i * 40 * g, -(120 - i.abs() * 20) * g), 38 * g,
            color: i.isEven ? Palette.leaf : Palette.leaf.shade(0.1), bend: i * 0.05);
      }
      if (mature) {
        b.shape(Shapes.blob([_base + const Offset(-26, -4), _base + const Offset(0, -28), _base + const Offset(26, -4), _base + const Offset(0, 6)]), const Color(0xFFE07A8E));
      }
    case 'cabbage':
      _mound(b, w: 160);
      for (var i = 0; i < 7; i++) {
        final a = math.pi + i / 6 * math.pi;
        final tip = _base + Offset(math.cos(a) * 100 * g, math.sin(a) * 80 * g - 20);
        b.shape(Shapes.oval(Offset.lerp(_base + const Offset(0, -20), tip, 0.55)!, 70 * g, 52 * g), const Color(0xFF9CC98A).shade(0.12), blotches: 0.4);
      }
      if (mature) {
        paintCabbage(b, _base + const Offset(0, -48), 50);
      } else {
        b.shape(Shapes.circle(_base + const Offset(0, -36), 22), const Color(0xFF9CC98A).tint(0.1));
      }
    case 'corn':
      _mound(b, w: 110);
      final h = 250 * g;
      _stem(b, _base + const Offset(0, -6), _base + Offset(0, -h), width: 10, color: Palette.leaf.shade(0.05));
      for (var i = 0; i < 6; i++) {
        final y = -30.0 - i * h / 7;
        final side = i.isEven ? -1 : 1;
        b.shape(Shapes.leaf(_base + Offset(0, y), _base + Offset(side * 95.0 * g, y + 30 - i * 6), 20, bend: side * -0.1), i.isEven ? Palette.leaf : Palette.leaf.tint(0.1), lineWidth: 1.4, blotches: 0);
      }
      if (mature) {
        paintCorn(b, _base + Offset(22, -h * 0.45), 32);
        paintCorn(b, _base + Offset(-20, -h * 0.62), 26);
        for (var k = -2; k <= 2; k++) {
          b.line(_base + Offset(0, -h), _base + Offset(k * 10.0, -h - 26 + k.abs() * 6), Palette.sunflower.shade(0.2), width: 2.5);
        }
      }
    case 'onion':
      _mound(b, w: 120);
      for (var i = -3; i <= 3; i++) {
        _blade(b, _base + Offset(i * 5.0, -8), (180 - i.abs() * 20) * g, i * 14.0, color: Palette.leaf.tint(0.12), w: 12);
      }
      if (mature) {
        b.shape(Shapes.blob([_base + const Offset(-30, -2), _base + const Offset(-10, -30), _base + const Offset(10, -30), _base + const Offset(30, -2), _base + const Offset(0, 8)]), const Color(0xFFE2B062));
      }
    case 'spinach':
      _mound(b, w: 140);
      for (var i = 0; i < 7; i++) {
        final t = (i - 3) / 3;
        _broadLeaf(b, _base + const Offset(0, -10), _base + Offset(t * 95 * g, -(130 - t.abs() * 50) * g), 52 * g,
            color: i.isEven ? Palette.leaf.shade(0.15) : Palette.leaf.shade(0.05), bend: t * 0.06);
      }
    case 'cucumber':
      _mound(b, w: 120);
      // Little trellis.
      for (final x in const [-60.0, 60.0]) {
        b.shape(Shapes.rrect(Rect.fromLTWH(_base.dx + x - 4, _base.dy - 240, 8, 240), 3), Palette.woodLight, lineWidth: 1.4);
      }
      for (var k = 0; k < 3; k++) {
        b.line(_base + Offset(-60, -70.0 - k * 70), _base + Offset(60, -70.0 - k * 70), Palette.woodLight.shade(0.2), width: 2.5);
      }
      final vine = Shapes.curve([_base + const Offset(0, -6), _base + Offset(-40, -80 * g), _base + Offset(30, -150 * g), _base + Offset(-20, -220 * g)]);
      b.stroke(vine, Palette.leaf.shade(0.1), width: 5);
      for (var i = 0; i < 6; i++) {
        final p = _base + Offset((i.isEven ? -1 : 1) * 30.0, -40.0 - i * 34 * g);
        b.shape(Shapes.puffy(p, 24, 20, bumps: 5, bumpiness: 0.18), Palette.leaf, lineWidth: 1.4, blotches: 0.3);
      }
      if (mature) {
        for (final o in const [Offset(-40, -110), Offset(36, -160), Offset(-10, -60)]) {
          b.canvas.save();
          b.canvas.translate(_base.dx + o.dx, _base.dy + o.dy);
          b.canvas.rotate(math.pi / 2.2);
          paintCucumber(b, Offset.zero, 30);
          b.canvas.restore();
        }
      } else {
        for (final o in const [Offset(-36, -100), Offset(34, -150)]) {
          _smallFlower(b, _base + o, 9, Palette.sunflower);
        }
      }
    case 'pumpkin':
      _mound(b, w: 120);
      b.stroke(Shapes.curve([_base + const Offset(0, -8), _base + const Offset(-60, -20), _base + const Offset(-96, 0)]), Palette.leaf.shade(0.1), width: 5);
      b.stroke(Shapes.curve([_base + const Offset(0, -8), _base + const Offset(56, -30), _base + const Offset(96, -10)]), Palette.leaf.shade(0.1), width: 5);
      for (final o in const [Offset(-62, -40), Offset(62, -50), Offset(-20, -74), Offset(30, -92)]) {
        b.shape(Shapes.puffy(_base + Offset(o.dx * g, o.dy * g), 36 * g, 30 * g, bumps: 5, bumpiness: 0.2), Palette.leaf, blotches: 0.3);
      }
      if (mature) {
        paintPumpkin(b, _base + const Offset(10, -42), 50);
      } else {
        _smallFlower(b, _base + const Offset(40, -40), 14, Palette.sunflower);
      }
    case 'wheat':
      _mound(b, w: 130);
      final c = mature ? Palette.sunflower.shade(0.08) : Palette.leaf.tint(0.1);
      for (var i = -4; i <= 4; i++) {
        final top = _base + Offset(i * 12.0, -(230 - i.abs() * 10) * g);
        b.line(_base + Offset(i * 4.0, -6), top, c.shade(0.1), width: 3);
        if (mature) {
          paintWheatHead(b, top, 40, angle: i * 0.06);
        } else {
          _blade(b, _base + Offset(i * 4.0, -10), 100 * g, i * 10.0, color: Palette.leaf, w: 8);
        }
      }
    case 'sunflower':
      _mound(b, w: 110);
      final h = 195 * g;
      _stem(b, _base + const Offset(0, -6), _base + Offset(0, -h), width: 10, bend: 8);
      for (var i = 0; i < 4; i++) {
        final y = -50.0 - i * h / 5;
        final side = i.isEven ? -1 : 1;
        _broadLeaf(b, _base + Offset(0, y), _base + Offset(side * 64.0, y - 20), 40, bend: side * 0.05);
      }
      if (mature) {
        paintSunflowerHead(b, _base + Offset(0, -h - 10), 58);
      } else {
        b.shape(Shapes.star(_base + Offset(0, -h - 8), 26, 14, points: 8), Palette.leaf.shade(0.05));
      }
  }
}

// ---------------------------------------------------------------- packets --

void _packet(Brush b, Size s, String id) => paintPacket(b, s, cropItemPainters[id]!);

// ------------------------------------------------------------------ plots --

const _plotSize = Size(300, 200);
const _plotCenter = Offset(150, 110);

Path _plotShape({double w = 260, double h = 150}) => Shapes.blob([
      _plotCenter + Offset(-w / 2, -h * 0.05),
      _plotCenter + Offset(-w * 0.42, -h * 0.45),
      _plotCenter + Offset(0, -h * 0.5),
      _plotCenter + Offset(w * 0.42, -h * 0.45),
      _plotCenter + Offset(w / 2, 0),
      _plotCenter + Offset(w * 0.42, h * 0.45),
      _plotCenter + Offset(0, h * 0.5),
      _plotCenter + Offset(-w * 0.42, h * 0.45),
    ]);

void _plotBase(Brush b, Color soil) {
  b.shadow(Rect.fromCenter(center: _plotCenter + const Offset(0, 16), width: 280, height: 150), opacity: 0.18);
  b.shape(_plotShape(), soil, blotches: 1.2);
}

void _furrows(Brush b, Color soil) {
  for (var i = -2; i <= 2; i++) {
    final y = _plotCenter.dy + i * 26.0;
    final half = 110 - i.abs() * 16.0;
    final ridge = Shapes.blob([
      Offset(_plotCenter.dx - half, y + 2),
      Offset(_plotCenter.dx, y - 9),
      Offset(_plotCenter.dx + half, y + 2),
      Offset(_plotCenter.dx, y + 8),
    ]);
    b.shape(ridge, soil.tint(0.1), lineWidth: 1.4, blotches: 0, bloom: false);
  }
}

void _clods(Brush b, Color soil, int seed) {
  final rnd = [const Offset(-80, -30), const Offset(60, -40), const Offset(90, 30), const Offset(-50, 40), const Offset(10, 10), const Offset(-100, 10)];
  for (var i = 0; i < rnd.length; i++) {
    final p = _plotCenter + rnd[(i + seed) % rnd.length];
    b.shape(Shapes.oval(p, 14, 9), soil.shade(0.15), lineWidth: 1.1, blotches: 0, bloom: false);
  }
}

List<ArtAsset> _plotArt() => [
      ArtAsset('plot/empty', _plotSize, (b, s) {
        // Grassy, untouched patch.
        _plotBase(b, Palette.soil.tint(0.12));
        for (var i = 0; i < 9; i++) {
          final x = 40.0 + i * 27;
          final y = _plotCenter.dy + math.sin(i * 1.7) * 40;
          _blade(b, Offset(x, y), 20, (i.isEven ? -6 : 6), color: Palette.grass.shade(0.1), w: 8);
          _blade(b, Offset(x + 6, y), 16, 4, color: Palette.leaf, w: 7);
        }
        _clods(b, Palette.soil, 0);
      }, anchor: const Offset(0.5, 0.55)),
      ArtAsset('plot/prepared', _plotSize, (b, s) {
        _plotBase(b, Palette.soil);
        _furrows(b, Palette.soil);
      }, anchor: const Offset(0.5, 0.55)),
      ArtAsset('plot/seeded', _plotSize, (b, s) {
        _plotBase(b, Palette.soil);
        _furrows(b, Palette.soil);
        for (var i = -1; i <= 1; i++) {
          b.shape(Shapes.oval(_plotCenter + Offset(i * 60.0, -4), 30, 16), Palette.soil.shade(0.12), lineWidth: 1.2, blotches: 0);
        }
      }, anchor: const Offset(0.5, 0.55)),
      ArtAsset('plot/wet', _plotSize, (b, s) {
        _plotBase(b, Palette.soilWet);
        _furrows(b, Palette.soilWet);
        for (final o in const [Offset(-70, -20), Offset(40, 24), Offset(80, -30)]) {
          b.glaze(Shapes.oval(_plotCenter + o, 50, 16), Palette.water.tint(0.4), opacity: 0.55, blur: 2);
        }
      }, anchor: const Offset(0.5, 0.55)),
      ArtAsset('plot/harvested', _plotSize, (b, s) {
        _plotBase(b, Palette.soil);
        _clods(b, Palette.soil, 2);
        for (final o in const [Offset(-50, -10), Offset(30, 20), Offset(70, -24)]) {
          b.shape(Shapes.leaf(_plotCenter + o, _plotCenter + o + const Offset(16, -10), 7), Palette.leaf.tint(0.2), lineWidth: 1, blotches: 0);
        }
      }, anchor: const Offset(0.5, 0.55)),
      for (final v in const ['a', 'b'])
        ArtAsset('plot/weed_$v', const Size(90, 90), (b, s) {
          final base = const Offset(45, 80);
          b.shadow(Rect.fromCenter(center: base, width: 50, height: 10));
          for (var i = -2; i <= 2; i++) {
            final tip = base + Offset(i * 14.0, -(60 - i.abs() * 10.0));
            b.shape(Shapes.leaf(base, tip, v == 'a' ? 12 : 18, bend: i * 0.1), const Color(0xFF8FA65A), lineWidth: 1.3, blotches: 0);
          }
          if (v == 'b') b.dot(base + const Offset(0, -62), 6, Palette.sunflower);
        }, anchor: const Offset(0.5, 0.9)),
    ];
