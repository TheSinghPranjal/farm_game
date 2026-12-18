import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../shapes.dart';
import 'produce.dart';

/// Orchard plants (8 fruits × 4 stages), fruit items, dry leaf, baskets
/// (CROP_GROWTH_SPECIFICATION.md §7).
const fruitIds = ['apple', 'orange', 'banana', 'mango', 'strawberry', 'grapes', 'watermelon', 'lemon'];

const plantStages = ['plant_bare', 'plant_leafy', 'plant_blossom', 'plant_fruiting'];

const plantSize = Size(360, 420);
const _base = Offset(180, 400);

/// Pickable fruit positions per plant, in plant design space. Scenes draw
/// `plant_leafy`/`plant_blossom` and place individual fruit items here.
const Map<String, List<Offset>> fruitSlots = {
  'apple': [Offset(120, 150), Offset(220, 120), Offset(255, 200), Offset(150, 225), Offset(195, 175)],
  'orange': [Offset(115, 160), Offset(225, 125), Offset(260, 205), Offset(150, 230), Offset(190, 180)],
  'lemon': [Offset(120, 165), Offset(230, 135), Offset(250, 215), Offset(160, 225)],
  'mango': [Offset(130, 200), Offset(230, 190), Offset(185, 230), Offset(255, 150)],
  'banana': [Offset(200, 200)],
  'strawberry': [Offset(95, 355), Offset(140, 330), Offset(185, 360), Offset(230, 335), Offset(270, 360), Offset(165, 300)],
  'grapes': [Offset(95, 180), Offset(165, 190), Offset(230, 180), Offset(290, 190)],
  'watermelon': [Offset(120, 350), Offset(250, 355)],
};

const Map<String, double> fruitSlotScale = {
  'apple': 26, 'orange': 26, 'lemon': 24, 'mango': 26, 'banana': 46,
  'strawberry': 20, 'grapes': 30, 'watermelon': 44,
};

List<ArtAsset> orchardArt() => [
      for (final id in fruitIds) ...[
        for (var i = 0; i < plantStages.length; i++)
          ArtAsset('fruit/$id/${plantStages[i]}', plantSize, (b, s) => _plant(b, id, i)),
        ArtAsset('fruit/$id/item', const Size(160, 160),
            (b, s) => fruitItemPainters[id]!(b, const Offset(80, 84), 58),
            anchor: const Offset(0.5, 0.5)),
      ],
      ArtAsset('fruit/dry_leaf', const Size(70, 70), (b, s) {
        b.shape(Shapes.leaf(const Offset(14, 58), const Offset(58, 12), 30, bend: 0.1), const Color(0xFFC79A5B));
        b.stroke(Shapes.curve([const Offset(14, 58), const Offset(40, 32), const Offset(54, 16)]), const Color(0xFFC79A5B).pencil, width: 1.4);
      }, anchor: const Offset(0.5, 0.5)),
      ArtAsset('fruit/basket_empty', const Size(220, 170), (b, s) => paintBasket(b, s, const [])),
      ArtAsset('fruit/basket_full', const Size(220, 170), (b, s) => paintBasket(b, s, const ['apple', 'orange', 'apple', 'lemon', 'apple'])),
    ];

/// Woven harvest basket, optionally heaped with fruit ids.
void paintBasket(Brush b, Size s, List<String> contents) {
  final w = s.width, h = s.height;
  b.shadow(Rect.fromCenter(center: Offset(w / 2, h - 12), width: w * 0.85, height: 20));
  // Handle behind.
  b.stroke(Shapes.curve([Offset(w * 0.18, h * 0.5), Offset(w * 0.5, h * 0.02), Offset(w * 0.82, h * 0.5)]), Palette.woodDark, width: 9);
  b.stroke(Shapes.curve([Offset(w * 0.18, h * 0.5), Offset(w * 0.5, h * 0.02), Offset(w * 0.82, h * 0.5)]), Palette.woodLight, width: 5);
  for (var i = 0; i < contents.length; i++) {
    final x = w * (0.28 + i * 0.11);
    final y = h * (0.46 - (i.isOdd ? 0.06 : 0));
    fruitItemPainters[contents[i]]?.call(b, Offset(x, y), 22);
  }
  final body = Path()
    ..moveTo(w * 0.08, h * 0.45)
    ..lineTo(w * 0.92, h * 0.45)
    ..quadraticBezierTo(w * 0.88, h * 0.92, w * 0.72, h * 0.94)
    ..lineTo(w * 0.28, h * 0.94)
    ..quadraticBezierTo(w * 0.12, h * 0.92, w * 0.08, h * 0.45)
    ..close();
  b.shape(body, Palette.woodLight);
  b.canvas.save();
  b.canvas.clipPath(body);
  for (var r = 0; r < 4; r++) {
    final y = h * (0.52 + r * 0.11);
    b.stroke(Shapes.curve([Offset(0, y), Offset(w * 0.5, y + 6), Offset(w, y)]), Palette.wood, width: 2.2, alpha: 0.8);
  }
  for (var k = 0; k < 9; k++) {
    final x = w * (0.12 + k * 0.095);
    b.line(Offset(x, h * 0.46), Offset(x + (k - 4) * 2.0, h * 0.95), Palette.wood.shade(0.1), width: 1.6);
  }
  b.canvas.restore();
  b.shape(Shapes.rrect(Rect.fromLTWH(w * 0.05, h * 0.4, w * 0.9, h * 0.1), 8), Palette.wood, lineWidth: 1.8);
}

// ------------------------------------------------------------------ plants --

void _trunk(Brush b, {double h = 210, double w = 34}) {
  final p = Path()
    ..moveTo(_base.dx - w / 2 - 10, _base.dy)
    ..quadraticBezierTo(_base.dx - w / 2, _base.dy - h * 0.5, _base.dx - w * 0.35, _base.dy - h)
    ..lineTo(_base.dx + w * 0.35, _base.dy - h)
    ..quadraticBezierTo(_base.dx + w / 2, _base.dy - h * 0.5, _base.dx + w / 2 + 10, _base.dy)
    ..close();
  b.shape(p, Palette.wood);
  b.stroke(Shapes.curve([_base + Offset(-4, -20), _base + Offset(2, -h * 0.4), _base + Offset(-3, -h * 0.7)]), Palette.woodDark, width: 1.6, alpha: 0.6);
  b.line(_base + Offset(0, -h * 0.75), _base + Offset(-60, -h - 30), Palette.wood, width: 12);
  b.line(_base + Offset(0, -h * 0.8), _base + Offset(55, -h - 40), Palette.wood, width: 11);
}

void _crown(Brush b, Color color, {double scale = 1}) {
  final c = _base + Offset(0, -260 * scale);
  b.shape(Shapes.puffy(c + const Offset(-70, 20), 90 * scale, 70 * scale, bumps: 7, phase: 0.4), color.shade(0.12));
  b.shape(Shapes.puffy(c + const Offset(70, 20), 90 * scale, 70 * scale, bumps: 7, phase: 1.1), color.shade(0.06));
  b.shape(Shapes.puffy(c + const Offset(0, -20), 120 * scale, 95 * scale, bumps: 9, phase: 0.2), color);
  // Leaf flecks.
  for (var i = 0; i < 10; i++) {
    final a = i * 2.3;
    final p = c + Offset(math.cos(a) * 80 * scale, math.sin(a) * 60 * scale - 10);
    b.stroke(Shapes.curve([p, p + const Offset(8, -6), p + const Offset(14, 0)]), color.shade(0.3), width: 1.6, alpha: 0.5);
  }
}

void _blossoms(Brush b, List<Offset> at, Color color) {
  for (final o in at) {
    for (var i = 0; i < 5; i++) {
      final a = i / 5 * math.pi * 2;
      b.shape(Shapes.circle(o + Offset(math.cos(a), math.sin(a)) * 7, 6), color, lineWidth: 1, blotches: 0, bloom: false, wobble: 0.4);
    }
    b.dot(o, 3.5, Palette.sunflower.shade(0.2));
  }
}

const _blossomSpots = [Offset(110, 140), Offset(170, 100), Offset(240, 130), Offset(270, 200), Offset(140, 215), Offset(205, 185), Offset(90, 190)];

void _ground(Brush b, {double w = 260}) {
  b.shadow(Rect.fromCenter(center: _base + const Offset(0, 4), width: w, height: 34));
  b.shape(Shapes.oval(_base + const Offset(0, 2), w * 0.75, 26), Palette.soil, blotches: 0.3);
}

void _plant(Brush b, String id, int stage) {
  final thirsty = stage == 0;
  final leafColor = thirsty ? Palette.leaf.tint(0.25).desaturate(0.35) : Palette.leaf;
  switch (id) {
    case 'apple' || 'orange' || 'lemon' || 'mango':
      _ground(b);
      _trunk(b);
      _crown(b, id == 'mango' ? leafColor.shade(0.08) : leafColor, scale: thirsty ? 0.92 : 1);
      if (stage == 2) {
        _blossoms(b, _blossomSpots, id == 'apple' ? Palette.pink : Palette.cream);
      }
      if (stage == 3) {
        for (final o in fruitSlots[id]!) {
          fruitItemPainters[id]!(b, o, fruitSlotScale[id]!);
        }
      }
    case 'banana':
      _ground(b, w: 200);
      final trunk = Path()
        ..moveTo(_base.dx - 26, _base.dy)
        ..lineTo(_base.dx - 16, _base.dy - 220)
        ..lineTo(_base.dx + 16, _base.dy - 220)
        ..lineTo(_base.dx + 26, _base.dy)
        ..close();
      b.shape(trunk, const Color(0xFFA9B26E));
      for (var k = 1; k < 6; k++) {
        b.stroke(Shapes.curve([_base + Offset(-20, -k * 38.0), _base + Offset(20, -k * 38.0 - 10)]), const Color(0xFFA9B26E).pencil, width: 1.4, alpha: 0.6);
      }
      for (var i = 0; i < 6; i++) {
        final a = -math.pi / 2 + (i - 2.5) * 0.5;
        final tip = _base + const Offset(0, -220) + Offset(math.cos(a) * 170, math.sin(a) * 140 + 40);
        b.shape(Shapes.leaf(_base + const Offset(0, -215), tip, 58, bend: (i - 2.5) * 0.04), i.isEven ? leafColor : leafColor.shade(0.08));
        b.stroke(Shapes.curve([_base + const Offset(0, -215), Offset.lerp(_base + const Offset(0, -215), tip, 0.9)!]), leafColor.tint(0.35), width: 1.6);
      }
      if (stage == 2) {
        b.shape(Shapes.drop(_base + const Offset(20, -160), 22), Palette.plum.shade(0.1));
      }
      if (stage == 3) paintBanana(b, fruitSlots['banana']!.first, fruitSlotScale['banana']!);
    case 'strawberry':
      for (var k = 0; k < 4; k++) {
        final c = _base + Offset(-120 + k * 80.0, -30);
        b.shadow(Rect.fromCenter(center: c + const Offset(0, 30), width: 110, height: 20));
        for (var i = 0; i < 5; i++) {
          final a = -math.pi / 2 + (i - 2) * 0.55;
          b.shape(Shapes.puffy(c + Offset(math.cos(a) * 26, math.sin(a) * 24), 24, 20, bumps: 5, bumpiness: 0.25),
              i.isEven ? leafColor : leafColor.shade(0.1), lineWidth: 1.5, blotches: 0.2);
        }
      }
      b.shape(Shapes.rrect(Rect.fromLTWH(_base.dx - 175, _base.dy - 10, 350, 22), 8), Palette.wood, lineWidth: 1.6);
      if (stage == 2) {
        _blossoms(b, const [Offset(100, 340), Offset(185, 330), Offset(265, 345)], Palette.cream);
      }
      if (stage == 3) {
        for (final o in fruitSlots['strawberry']!) {
          paintStrawberry(b, o, fruitSlotScale['strawberry']!);
        }
      }
    case 'grapes':
      // Pergola frame.
      for (final x in const [40.0, 320.0]) {
        b.shape(Shapes.rrect(Rect.fromLTWH(x - 8, 90, 16, 310), 4), Palette.wood);
      }
      b.shape(Shapes.rrect(const Rect.fromLTWH(20, 80, 320, 22), 6), Palette.wood);
      b.stroke(Shapes.curve([_base + const Offset(0, 0), _base + const Offset(-20, -150), _base + const Offset(10, -300)]), Palette.woodDark, width: 9);
      for (var i = 0; i < 9; i++) {
        final p = Offset(40.0 + i * 35, 105 + (i.isEven ? 0 : 18));
        b.shape(Shapes.puffy(p, 30, 26, bumps: 5, bumpiness: 0.25, phase: i.toDouble()), i.isEven ? leafColor : leafColor.shade(0.1), lineWidth: 1.5, blotches: 0.2);
      }
      if (stage == 2) {
        _blossoms(b, const [Offset(95, 160), Offset(230, 160)], Palette.lemon.tint(0.4));
      }
      if (stage == 3) {
        for (final o in fruitSlots['grapes']!) {
          paintGrapes(b, o, fruitSlotScale['grapes']!);
        }
      }
    case 'watermelon':
      _ground(b, w: 330);
      b.stroke(Shapes.curve([_base + const Offset(-150, -20), _base + const Offset(-60, -60), _base + const Offset(40, -30), _base + const Offset(150, -50)]), leafColor.shade(0.15), width: 5);
      for (var i = 0; i < 7; i++) {
        final p = _base + Offset(-140 + i * 46.0, -50 - (i.isEven ? 20 : 0));
        b.shape(Shapes.puffy(p, 30, 24, bumps: 5, bumpiness: 0.28, phase: i * 0.7), leafColor, lineWidth: 1.5, blotches: 0.2);
      }
      if (stage == 2) {
        _blossoms(b, const [Offset(110, 320), Offset(250, 325)], Palette.lemon);
      }
      if (stage == 3) {
        for (final o in fruitSlots['watermelon']!) {
          paintWatermelon(b, o, fruitSlotScale['watermelon']!);
        }
      }
  }
}
