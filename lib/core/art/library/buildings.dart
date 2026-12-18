import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../shapes.dart';
import 'crops.dart' show cropIds;
import 'produce.dart';

/// Farm buildings and map areas in every visual state
/// (FARM_WORLD_MAP.md §2, LEVEL_PROGRESSION_SPECIFICATION.md §5).
List<ArtAsset> buildingArt() => [
      for (final v in const ['old', 'painted', 'cozy'])
        ArtAsset('building/farmhouse_$v', const Size(380, 340), (b, s) => _farmhouse(b, v)),
      for (final v in const ['patched', 'renovated'])
        ArtAsset('building/barn_$v', const Size(400, 360), (b, s) => _barn(b, v == 'renovated')),
      for (final v in const ['shed', 'coop'])
        ArtAsset('building/coop_$v', const Size(240, 220), (b, s) => _coop(b, v == 'coop')),
      for (final v in const ['lean_to', 'shelter'])
        ArtAsset('building/sheep_shelter_$v', const Size(260, 220), (b, s) => _shelter(b, v == 'shelter')),
      ArtAsset('building/stable', const Size(300, 240), (b, s) => _stable(b)),
      ArtAsset('building/rabbit_hutch', const Size(200, 180), (b, s) => _hutch(b)),
      ArtAsset('building/pig_sty', const Size(260, 180), (b, s) => _sty(b)),
      for (final v in const ['shed', 'timber'])
        ArtAsset('building/workshop_$v', const Size(340, 300), (b, s) => _workshop(b, v == 'timber')),
      for (final v in const ['broken', 'working'])
        ArtAsset('building/windmill_$v', const Size(260, 420), (b, s) => _windmillTower(b, v == 'working')),
      ArtAsset('building/windmill_sails', const Size(320, 320), (b, s) => _sails(b, const Offset(160, 160), broken: false), anchor: const Offset(0.5, 0.5)),
      ArtAsset('building/windmill_sails_broken', const Size(320, 320), (b, s) => _sails(b, const Offset(160, 160), broken: true), anchor: const Offset(0.5, 0.5)),
      ArtAsset('building/tractor_shed', const Size(340, 280), (b, s) => _tractorShed(b)),
      for (final v in const ['stall', 'square', 'festival'])
        ArtAsset('building/market_$v', const Size(420, 320), (b, s) => _market(b, v)),
      for (final v in const ['base', 'water_garden'])
        ArtAsset('building/pond_$v', const Size(380, 220), (b, s) => paintPond(b, const Rect.fromLTWH(20, 30, 340, 170), garden: v == 'water_garden')),
      for (final n in const [4, 6, 9])
        ArtAsset('map/vegetable_field_$n', const Size(380, 260), (b, s) => _fieldPatch(b, n)),
      for (final v in const ['base', 'expanded'])
        ArtAsset('map/orchard_$v', const Size(400, 280), (b, s) => _orchardPatch(b, v == 'expanded')),
      for (final n in const [3, 6])
        ArtAsset('map/flower_garden_$n', const Size(340, 220), (b, s) => _flowerPatch(b, n)),
      for (final n in const [2, 4])
        ArtAsset('map/tractor_field_$n', const Size(420, 260), (b, s) => _rowsPatch(b, n)),
      ArtAsset('map/bee_garden', const Size(260, 220), (b, s) => _beeGarden(b)),
      ArtAsset('map/locked_sign', const Size(180, 200), (b, s) => _lockedSign(b)),
    ];

// ----------------------------------------------------------------- helpers

void _ground(Brush b, Rect r) {
  b.shadow(Rect.fromLTRB(r.left - 10, r.bottom - 14, r.right + 10, r.bottom + 12), opacity: 0.22);
}

void _windowPane(Brush b, Rect r, {Color frame = Palette.cream, bool flowers = false}) {
  b.shape(Shapes.rrect(r, 6), Palette.sky.tint(0.25), line: frame.shade(0.3), lineWidth: 1.8);
  b.line(Offset(r.center.dx, r.top + 3), Offset(r.center.dx, r.bottom - 3), frame, width: 3);
  b.line(Offset(r.left + 3, r.center.dy), Offset(r.right - 3, r.center.dy), frame, width: 3);
  b.canvas.drawRect(Rect.fromLTWH(r.left + 5, r.top + 5, r.width * 0.25, r.height * 0.25), Paint()..color = Palette.cream.op(0.5));
  if (flowers) {
    b.shape(Shapes.rrect(Rect.fromLTRB(r.left - 6, r.bottom, r.right + 6, r.bottom + 14), 4), Palette.wood, lineWidth: 1.4);
    for (var i = 0; i < 4; i++) {
      paintFlowerHead(b, Offset(r.left + 6 + i * (r.width - 12) / 3, r.bottom - 2), 9, i.isEven ? 'tulip' : 'daisy');
    }
  }
}

void _planks(Brush b, Rect r, Color c, {bool vertical = true, double gap = 22}) {
  b.canvas.save();
  b.canvas.clipRect(r);
  if (vertical) {
    for (var x = r.left + gap; x < r.right; x += gap) {
      b.line(Offset(x, r.top), Offset(x, r.bottom), c.shade(0.2), width: 1.6);
    }
  } else {
    for (var y = r.top + gap; y < r.bottom; y += gap) {
      b.line(Offset(r.left, y), Offset(r.right, y), c.shade(0.2), width: 1.6);
    }
  }
  b.canvas.restore();
}

void _patches(Brush b, List<Rect> rs) {
  for (final r in rs) {
    b.shape(Shapes.rrect(r, 3), Palette.woodLight.shade(0.1), lineWidth: 1.4, blotches: 0);
    b.line(r.topLeft + const Offset(4, 4), r.bottomRight - const Offset(4, 4), Palette.woodDark, width: 1.2);
  }
}

// ---------------------------------------------------------------- houses

void _farmhouse(Brush b, String v) {
  final old = v == 'old';
  final cozy = v == 'cozy';
  final wall = old ? Palette.stone.shade(0.05) : Palette.cream.shade(0.03);
  final roof = old ? Palette.barn.desaturate(0.4).shade(0.1) : Palette.barn;
  _ground(b, const Rect.fromLTRB(40, 300, 340, 330));
  if (cozy) {
    b.shape(Shapes.rrect(const Rect.fromLTRB(250, 60, 280, 120), 4), Palette.stone.shade(0.2));
    for (var i = 0; i < 3; i++) {
      b.shape(Shapes.puffy(Offset(268 + i * 14.0, 46 - i * 18.0), 12 + i * 4.0, 10 + i * 3.0, bumps: 5), Palette.cream.shade(0.05), lineWidth: 1.2, blotches: 0);
    }
  }
  final body = Shapes.rrect(const Rect.fromLTRB(60, 150, 320, 310), 8);
  b.shape(body, wall);
  if (!old) _planks(b, const Rect.fromLTRB(60, 150, 320, 310), wall, vertical: false, gap: 18);
  if (old) {
    for (final o in const [Offset(100, 200), Offset(280, 260), Offset(230, 180)]) {
      b.shape(Shapes.puffy(o, 16, 10, bumps: 4, bumpiness: 0.3), wall.shade(0.15), outline: false, blotches: 0);
    }
  }
  b.shape(Shapes.triangle(const Offset(36, 160), const Offset(190, 50), const Offset(344, 160)), roof);
  b.hatch(Shapes.triangle(const Offset(36, 160), const Offset(190, 50), const Offset(344, 160)), roof.shade(0.35), spacing: 12, opacity: 0.2);
  if (old) _patches(b, const [Rect.fromLTWH(120, 110, 34, 22), Rect.fromLTWH(230, 124, 30, 20)]);
  // Door.
  b.shape(Shapes.rrect(const Rect.fromLTRB(166, 220, 214, 310), 22), old ? Palette.woodDark.desaturate(0.3) : Palette.sea.shade(0.1));
  b.dot(const Offset(204, 268), 4, Palette.sunflower);
  _windowPane(b, const Rect.fromLTWH(86, 190, 56, 50), flowers: !old);
  _windowPane(b, const Rect.fromLTWH(238, 190, 56, 50), flowers: !old);
  _windowPane(b, const Rect.fromLTWH(170, 104, 40, 36));
  if (cozy) {
    // Porch roof and swing.
    b.shape(Shapes.rrect(const Rect.fromLTRB(140, 202, 240, 214), 4), Palette.barn.shade(0.1), lineWidth: 1.4);
    for (final x in const [146.0, 234.0]) {
      b.shape(Shapes.rrect(Rect.fromLTRB(x - 4, 212, x + 4, 310), 3), Palette.cream.shade(0.1));
    }
    b.shape(Shapes.rrect(const Rect.fromLTRB(300, 300, 360, 314), 4), Palette.wood);
  }
}

void _barn(Brush b, bool renovated) {
  final red = renovated ? Palette.barn : Palette.barn.desaturate(0.45).tint(0.1);
  _ground(b, const Rect.fromLTRB(40, 320, 360, 350));
  final body = Shapes.polygon(const [Offset(50, 340), Offset(50, 150), Offset(120, 80), Offset(280, 80), Offset(350, 150), Offset(350, 340)]);
  b.shape(body, red);
  _planks(b, const Rect.fromLTRB(50, 80, 350, 340), red, gap: 24);
  b.shape(Shapes.polygon(const [Offset(30, 160), Offset(110, 66), Offset(290, 66), Offset(370, 160), Offset(350, 160), Offset(280, 84), Offset(120, 84), Offset(50, 160)]), renovated ? Palette.cream.shade(0.05) : Palette.stone.shade(0.2));
  // Big doors with cream X braces.
  final door = const Rect.fromLTRB(136, 210, 264, 340);
  b.shape(Shapes.rect(door), red.shade(0.1), line: Palette.cream.shade(0.1), lineWidth: 5);
  b.line(door.topLeft, door.bottomRight, Palette.cream.shade(0.1), width: 5);
  b.line(door.topRight, door.bottomLeft, Palette.cream.shade(0.1), width: 5);
  b.line(door.topCenter, door.bottomCenter, Palette.cream.shade(0.1), width: 3);
  b.shape(Shapes.circle(const Offset(200, 140), 28), Palette.cream.shade(0.05));
  b.shape(Shapes.circle(const Offset(200, 140), 20), Palette.wood);
  if (!renovated) _patches(b, const [Rect.fromLTWH(70, 180, 40, 28), Rect.fromLTWH(290, 250, 36, 26), Rect.fromLTWH(160, 98, 34, 22)]);
  if (renovated) {
    b.line(const Offset(200, 66), const Offset(200, 20), Palette.charcoal, width: 3);
    b.shape(Shapes.triangle(const Offset(200, 22), const Offset(236, 30), const Offset(200, 38)), Palette.sunflower);
  }
}

void _coop(Brush b, bool nice) {
  final c = nice ? Palette.barn : Palette.wood.desaturate(0.3);
  _ground(b, const Rect.fromLTRB(30, 196, 210, 214));
  for (final x in const [50.0, 190.0]) {
    b.shape(Shapes.rrect(Rect.fromLTRB(x - 5, 150, x + 5, 206), 3), Palette.woodDark);
  }
  b.shape(Shapes.rrect(const Rect.fromLTRB(36, 90, 204, 160), 6), c);
  _planks(b, const Rect.fromLTRB(36, 90, 204, 160), c, gap: 18);
  b.shape(Shapes.triangle(const Offset(24, 96), const Offset(120, 30), const Offset(216, 96)), nice ? Palette.cream.shade(0.05) : Palette.stone.shade(0.2));
  b.shape(Shapes.rrect(const Rect.fromLTRB(96, 110, 136, 160), 18), Palette.charcoal.tint(0.3));
  // Ramp.
  b.shape(Shapes.polygon(const [Offset(100, 160), Offset(134, 160), Offset(180, 210), Offset(146, 210)]), Palette.woodLight);
  if (!nice) _patches(b, const [Rect.fromLTWH(160, 104, 26, 18)]);
  if (nice) _windowPane(b, const Rect.fromLTWH(150, 104, 36, 30));
}

void _shelter(Brush b, bool nice) {
  _ground(b, const Rect.fromLTRB(20, 196, 240, 214));
  final wood = nice ? Palette.wood : Palette.wood.desaturate(0.4);
  b.shape(Shapes.rrect(const Rect.fromLTRB(30, 100, 230, 206), 6), wood.shade(0.15));
  _planks(b, const Rect.fromLTRB(30, 100, 230, 206), wood, gap: 20);
  final roof = nice
      ? Shapes.triangle(const Offset(14, 110), const Offset(130, 34), const Offset(246, 110))
      : Shapes.polygon(const [Offset(16, 110), Offset(244, 60), Offset(244, 80), Offset(16, 124)]);
  b.shape(roof, nice ? Palette.sea.shade(0.05) : Palette.stone.shade(0.15));
  b.shape(Shapes.rrect(const Rect.fromLTRB(90, 140, 170, 206), 10), Palette.charcoal.tint(0.35));
  b.shape(Shapes.puffy(const Offset(130, 196), 40, 10, bumps: 8), Palette.sunflower.shade(0.1), lineWidth: 1.2, blotches: 0);
}

void _stable(Brush b) {
  _ground(b, const Rect.fromLTRB(20, 214, 280, 234));
  b.shape(Shapes.rrect(const Rect.fromLTRB(30, 100, 270, 226), 6), Palette.wood);
  _planks(b, const Rect.fromLTRB(30, 100, 270, 226), Palette.wood, vertical: false, gap: 18);
  b.shape(Shapes.polygon(const [Offset(14, 110), Offset(60, 40), Offset(240, 40), Offset(286, 110)]), Palette.leaf.shade(0.15));
  for (final x in const [60.0, 160.0]) {
    b.shape(Shapes.rect(Rect.fromLTRB(x, 130, x + 80, 226)), Palette.woodDark.tint(0.1));
    b.shape(Shapes.rect(Rect.fromLTRB(x, 130, x + 80, 170)), Palette.charcoal.tint(0.4), lineWidth: 1.4);
    b.line(Offset(x, 190), Offset(x + 80, 220), Palette.cream.shade(0.1), width: 3);
  }
  b.shape(Shapes.heart(const Offset(150, 72), 12), Palette.sunflower, lineWidth: 1.4);
}

void _hutch(Brush b) {
  _ground(b, const Rect.fromLTRB(20, 160, 180, 176));
  for (final x in const [36.0, 164.0]) {
    b.shape(Shapes.rrect(Rect.fromLTRB(x - 5, 120, x + 5, 170), 3), Palette.woodDark);
  }
  b.shape(Shapes.rrect(const Rect.fromLTRB(24, 70, 176, 130), 6), Palette.woodLight);
  b.shape(Shapes.rrect(const Rect.fromLTRB(36, 80, 110, 122), 4), Palette.cream.tint(0.3));
  for (var x = 44.0; x < 110; x += 12) {
    b.line(Offset(x, 82), Offset(x, 120), Palette.stone.shade(0.3), width: 1.4);
  }
  b.shape(Shapes.rrect(const Rect.fromLTRB(120, 82, 164, 122), 4), Palette.charcoal.tint(0.35));
  b.shape(Shapes.triangle(const Offset(14, 76), const Offset(100, 24), const Offset(186, 76)), Palette.carrot);
}

void _sty(Brush b) {
  _ground(b, const Rect.fromLTRB(10, 160, 250, 176));
  b.shape(Shapes.oval(const Offset(150, 150), 180, 50), Palette.soil.shade(0.1));
  b.shape(Shapes.rrect(const Rect.fromLTRB(20, 70, 110, 160), 6), Palette.wood);
  b.shape(Shapes.polygon(const [Offset(10, 80), Offset(120, 50), Offset(120, 66), Offset(10, 94)]), Palette.barn);
  for (var x = 20.0; x <= 250; x += 38) {
    b.shape(Shapes.rrect(Rect.fromLTRB(x - 5, 110, x + 5, 170), 3), Palette.woodLight);
  }
  b.line(const Offset(14, 126), const Offset(252, 126), Palette.woodLight, width: 6);
  b.line(const Offset(14, 150), const Offset(252, 150), Palette.woodLight, width: 6);
}

void _workshop(Brush b, bool timber) {
  _ground(b, const Rect.fromLTRB(30, 276, 310, 298));
  final wall = timber ? Palette.cream.shade(0.04) : Palette.wood.desaturate(0.3);
  b.shape(Shapes.rrect(const Rect.fromLTRB(40, 130, 300, 286), 6), wall);
  if (timber) {
    for (final x in const [40.0, 130.0, 210.0, 300.0]) {
      b.line(Offset(x, 130), Offset(x, 286), Palette.woodDark, width: 8);
    }
    b.line(const Offset(40, 200), const Offset(300, 200), Palette.woodDark, width: 6);
  } else {
    _planks(b, const Rect.fromLTRB(40, 130, 300, 286), wall, gap: 20);
    _patches(b, const [Rect.fromLTWH(240, 150, 32, 22)]);
  }
  b.shape(Shapes.polygon(const [Offset(20, 140), Offset(90, 60), Offset(250, 60), Offset(320, 140)]), timber ? Palette.barn.shade(0.05) : Palette.stone.shade(0.2));
  if (timber) {
    b.shape(Shapes.rrect(const Rect.fromLTRB(230, 30, 258, 80), 4), Palette.stone.shade(0.2));
    b.shape(Shapes.puffy(const Offset(250, 16), 16, 12, bumps: 5), Palette.cream.shade(0.05), lineWidth: 1.2, blotches: 0);
  }
  b.shape(Shapes.rrect(const Rect.fromLTRB(140, 206, 200, 286), 8), Palette.woodDark.tint(0.1));
  _windowPane(b, const Rect.fromLTWH(64, 214, 50, 44), flowers: timber);
  _windowPane(b, const Rect.fromLTWH(226, 214, 50, 44), flowers: timber);
  // Hanging sign with a jar.
  b.shape(Shapes.rrect(const Rect.fromLTRB(140, 150, 200, 186), 8), Palette.woodLight);
  b.shape(Shapes.rrect(const Rect.fromLTRB(160, 156, 180, 180), 4), const Color(0xFFD9505F), lineWidth: 1.2, blotches: 0);
}

void _windmillTower(Brush b, bool working) {
  _ground(b, const Rect.fromLTRB(40, 394, 220, 414));
  final c = working ? Palette.cream.shade(0.04) : Palette.stone.shade(0.05);
  b.shape(Shapes.polygon(const [Offset(60, 404), Offset(96, 130), Offset(164, 130), Offset(200, 404)]), c);
  _planks(b, const Rect.fromLTRB(60, 130, 200, 404), c, vertical: false, gap: 26);
  b.shape(Shapes.triangle(const Offset(80, 140), const Offset(130, 70), const Offset(180, 140)), working ? Palette.barn : Palette.barn.desaturate(0.5));
  b.shape(Shapes.rrect(const Rect.fromLTRB(108, 330, 152, 404), 20), Palette.woodDark.tint(0.1));
  _windowPane(b, const Rect.fromLTWH(112, 220, 36, 36));
  if (!working) _patches(b, const [Rect.fromLTWH(80, 280, 30, 20), Rect.fromLTWH(150, 180, 26, 18)]);
  b.dot(const Offset(130, 130), 10, Palette.charcoal);
}

void _sails(Brush b, Offset c, {required bool broken}) {
  for (var i = 0; i < 4; i++) {
    if (broken && i == 2) continue;
    final a = i * math.pi / 2 + math.pi / 4;
    final dir = Offset(math.cos(a), math.sin(a));
    final perp = Offset(-dir.dy, dir.dx);
    final len = broken && i == 1 ? 90.0 : 150.0;
    b.line(c, c + dir * len, Palette.woodDark, width: 6);
    final sail = Shapes.polygon([c + dir * 30, c + dir * len, c + dir * len + perp * 38, c + dir * 30 + perp * 38]);
    b.shape(sail, Palette.cream.shade(broken ? 0.12 : 0.02), lineWidth: 1.8);
    b.canvas.save();
    b.canvas.clipPath(sail);
    for (var k = 1; k < 5; k++) {
      b.line(c + dir * (30 + k * (len - 30) / 5), c + dir * (30 + k * (len - 30) / 5) + perp * 38, Palette.woodDark.op(0.6), width: 1.4);
    }
    b.canvas.restore();
  }
  b.shape(Shapes.circle(c, 16), Palette.barn, lineWidth: 1.6);
}

void _tractorShed(Brush b) {
  _ground(b, const Rect.fromLTRB(20, 256, 320, 276));
  b.shape(Shapes.rrect(const Rect.fromLTRB(30, 110, 310, 266), 6), Palette.sea.desaturate(0.3).tint(0.2));
  _planks(b, const Rect.fromLTRB(30, 110, 310, 266), Palette.sea.desaturate(0.3), gap: 22);
  b.shape(Shapes.blob(const [Offset(14, 120), Offset(80, 50), Offset(170, 36), Offset(260, 50), Offset(326, 120)], tension: 0.5), Palette.stone.shade(0.1));
  b.shape(Shapes.rrect(const Rect.fromLTRB(80, 150, 260, 266), 10), Palette.charcoal.tint(0.35));
  // A peek of a red tractor inside.
  b.shape(Shapes.rrect(const Rect.fromLTRB(150, 200, 240, 246), 10), const Color(0xFFD9705F), lineWidth: 1.4);
  b.shape(Shapes.circle(const Offset(150, 246), 22), Palette.charcoal, lineWidth: 1.4);
}

void _market(Brush b, String v) {
  _ground(b, const Rect.fromLTRB(20, 296, 400, 316));
  final stalls = v == 'stall' ? 1 : 3;
  for (var i = 0; i < stalls; i++) {
    final x = stalls == 1 ? 110.0 : 20.0 + i * 130;
    final w = stalls == 1 ? 200.0 : 120.0;
    final stripe = [Palette.barn, Palette.sea, Palette.leaf][i % 3];
    b.shape(Shapes.rrect(Rect.fromLTRB(x, 200, x + w, 300), 6), Palette.woodLight);
    for (final px in [x + 8, x + w - 8]) {
      b.shape(Shapes.rrect(Rect.fromLTRB(px - 4, 110, px + 4, 300), 3), Palette.woodDark);
    }
    // Scalloped striped awning.
    final awning = Rect.fromLTRB(x - 10, 90, x + w + 10, 136);
    b.shape(Shapes.rrect(awning, 6), Palette.cream);
    b.canvas.save();
    b.canvas.clipRect(awning);
    for (var sx = awning.left; sx < awning.right; sx += 28) {
      b.canvas.drawRect(Rect.fromLTWH(sx, awning.top, 14, awning.height), Paint()..color = stripe.op(0.85));
    }
    b.canvas.restore();
    for (var sx = awning.left; sx < awning.right - 4; sx += 20) {
      b.shape(Shapes.circle(Offset(sx + 10, awning.bottom), 10), stripe, lineWidth: 1.2, blotches: 0, bloom: false);
    }
    // Produce on display.
    final items = ['apple', 'carrot', 'tomato', 'corn', 'orange', 'cabbage'];
    for (var k = 0; k < (w / 34).floor(); k++) {
      final id = items[(i + k) % items.length];
      (cropItemPainters[id] ?? fruitItemPainters[id])!(b, Offset(x + 22 + k * 34.0, 190), 14);
    }
  }
  if (v == 'festival') {
    b.stroke(Shapes.curve(const [Offset(0, 50), Offset(210, 80), Offset(420, 50)]), Palette.woodDark, width: 2);
    for (var i = 0; i < 12; i++) {
      final t = i / 11;
      final p = Offset(t * 420, 50 + math.sin(t * math.pi) * 30);
      b.shape(Shapes.triangle(p, p + const Offset(22, 0), p + const Offset(11, 26)), [Palette.barn, Palette.sunflower, Palette.sea, Palette.leaf][i % 4], lineWidth: 1.2, blotches: 0);
    }
  }
}

void paintPond(Brush b, Rect r, {bool garden = false}) {
  final pond = Shapes.blob([
    Offset(r.left, r.center.dy), Offset(r.left + r.width * 0.2, r.top + 8), Offset(r.center.dx, r.top),
    Offset(r.right - r.width * 0.15, r.top + 14), Offset(r.right, r.center.dy + 10), Offset(r.right - r.width * 0.25, r.bottom),
    Offset(r.left + r.width * 0.3, r.bottom - 4),
  ]);
  b.shape(pond.shift(const Offset(0, 6)), Palette.grass.shade(0.15), outline: false);
  b.shape(pond, Palette.water, line: Palette.soil, lineWidth: 3);
  for (var i = 0; i < 3; i++) {
    final c = Offset(r.left + r.width * (0.3 + i * 0.2), r.center.dy + (i.isOdd ? 16 : -10));
    b.stroke(Shapes.curve([c + const Offset(-24, 0), c, c + const Offset(24, 0)]), Palette.cream, width: 2, alpha: 0.7);
  }
  final stones = [Offset(r.left + 10, r.bottom - 20), Offset(r.right - 20, r.top + 20), Offset(r.left + 40, r.top + 10)];
  for (final s in stones) {
    b.shape(Shapes.oval(s, 34, 22), Palette.stone, lineWidth: 1.4);
  }
  if (garden) {
    for (final o in [Offset(r.left + r.width * 0.25, r.center.dy), Offset(r.left + r.width * 0.6, r.center.dy + 20)]) {
      b.shape(Shapes.blob([o + const Offset(-26, 0), o + const Offset(0, -16), o + const Offset(26, 0), o + const Offset(0, 14), o + const Offset(2, 0)], tension: 0.6), Palette.leaf);
      paintFlowerHead(b, o + const Offset(6, -6), 10, 'tulip');
    }
    // Little bridge.
    b.shape(Shapes.blob([Offset(r.right - r.width * 0.42, r.bottom + 4), Offset(r.right - r.width * 0.3, r.bottom - 34), Offset(r.right - r.width * 0.12, r.bottom - 30), Offset(r.right - r.width * 0.02, r.bottom + 6), Offset(r.right - r.width * 0.2, r.bottom - 14)], tension: 0.5), Palette.wood);
    for (var i = 0; i < 6; i++) {
      final x = r.left + 4 + i * 9.0;
      b.stroke(Shapes.curve([Offset(x, r.center.dy + 6), Offset(x + 2, r.center.dy - 30)]), Palette.leaf.shade(0.2), width: 3);
    }
  }
}

void _fieldPatch(Brush b, int n) {
  _ground(b, const Rect.fromLTRB(20, 230, 360, 250));
  b.shape(Shapes.rrect(const Rect.fromLTRB(16, 40, 364, 244), 24), Palette.grass.shade(0.08));
  final cols = n == 4 ? 2 : 3;
  final rows = (n / cols).ceil();
  for (var i = 0; i < n; i++) {
    final cx = 190 + ((i % cols) - (cols - 1) / 2) * (300 / cols);
    final cy = 142 + ((i ~/ cols) - (rows - 1) / 2) * (180 / rows);
    final r = Rect.fromCenter(center: Offset(cx, cy), width: 260 / cols, height: 150 / rows);
    b.shape(Shapes.rrect(r, 14), Palette.soil, lineWidth: 1.6, blotches: 0.4);
    final id = cropIds[i % 6];
    cropItemPainters[id]!(b, r.center, math.min(r.width, r.height) * 0.28);
  }
  // Fence along the front.
  for (var x = 22.0; x <= 360; x += 34) {
    b.shape(Shapes.rrect(Rect.fromLTRB(x - 4, 214, x + 4, 250), 3), Palette.woodLight, lineWidth: 1.2);
  }
  b.line(const Offset(18, 228), const Offset(362, 228), Palette.woodLight.shade(0.2), width: 5);
}

void _tree(Brush b, Offset base, double k, String fruit) {
  b.shape(Shapes.rrect(Rect.fromLTRB(base.dx - 8 * k, base.dy - 60 * k, base.dx + 8 * k, base.dy), 4), Palette.wood, lineWidth: 1.4);
  b.shape(Shapes.puffy(base + Offset(0, -86 * k), 52 * k, 42 * k, bumps: 7, bumpiness: 0.16), Palette.leaf);
  for (var i = 0; i < 4; i++) {
    final a = i * 1.6 + 0.4;
    fruitItemPainters[fruit]!(b, base + Offset(math.cos(a) * 30 * k, -86 * k + math.sin(a) * 22 * k), 7 * k);
  }
}

void _orchardPatch(Brush b, bool expanded) {
  _ground(b, const Rect.fromLTRB(20, 250, 380, 272));
  b.shape(Shapes.rrect(const Rect.fromLTRB(10, 150, 390, 266), 30), Palette.grass.shade(0.05));
  const fruits = ['apple', 'orange', 'lemon', 'mango', 'apple', 'orange'];
  final n = expanded ? 6 : 4;
  for (var i = 0; i < n; i++) {
    final x = 70.0 + i * (260 / (n - 1));
    _tree(b, Offset(x, 230 - (i.isOdd ? 26 : 0)), 1.0, fruits[i]);
  }
  if (expanded) {
    for (var x = 20.0; x <= 380; x += 40) {
      b.shape(Shapes.oval(Offset(x, 256), 40, 22), Palette.stone, lineWidth: 1.2, blotches: 0);
    }
  }
}

void _flowerPatch(Brush b, int n) {
  _ground(b, const Rect.fromLTRB(20, 200, 320, 216));
  for (var i = 0; i < n; i++) {
    final cx = 60.0 + (i % 3) * 110;
    final cy = n == 3 ? 150.0 : 110.0 + (i ~/ 3) * 70;
    b.shape(Shapes.oval(Offset(cx, cy + 20), 96, 40), Palette.soil, lineWidth: 1.4);
    for (var k = 0; k < 3; k++) {
      final id = const ['tulip', 'daisy', 'rose', 'poppy', 'lavender'][(i + k) % 5];
      b.line(Offset(cx - 24 + k * 24.0, cy + 18), Offset(cx - 24 + k * 24.0, cy - 6), Palette.leaf, width: 3);
      paintFlowerHead(b, Offset(cx - 24 + k * 24.0, cy - 10), 12, id);
    }
  }
  if (n == 6) {
    b.stroke(Shapes.curve(const [Offset(150, 210), Offset(150, 40), Offset(190, 20), Offset(230, 40), Offset(230, 210)]), Palette.woodLight, width: 7);
  }
}

void _rowsPatch(Brush b, int n) {
  _ground(b, const Rect.fromLTRB(20, 236, 400, 256));
  b.shape(Shapes.rrect(const Rect.fromLTRB(10, 40, 410, 250), 26), Palette.grass.shade(0.05));
  for (var i = 0; i < n; i++) {
    final y = 80.0 + i * (150 / n);
    b.shape(Shapes.rrect(Rect.fromLTRB(30, y, 390, y + 120 / n), 12), i.isEven ? Palette.sunflower.shade(0.1) : Palette.soil, lineWidth: 1.4);
    if (i.isEven) {
      for (var x = 50.0; x < 380; x += 26) {
        paintWheatHead(b, Offset(x, y + 120 / n - 4), 18);
      }
    }
  }
}

void _beeGarden(Brush b) {
  _ground(b, const Rect.fromLTRB(20, 200, 240, 216));
  b.shape(Shapes.oval(const Offset(130, 180), 230, 60), Palette.grass.shade(0.05));
  for (var i = 0; i < 2; i++) {
    final x = 70.0 + i * 120;
    b.shape(Shapes.rrect(Rect.fromLTRB(x - 30, 70, x + 30, 170), 18), Palette.sunflower.shade(0.12));
    b.shape(Shapes.triangle(Offset(x - 36, 76), Offset(x, 40), Offset(x + 36, 76)), Palette.barn.tint(0.15));
    b.dot(Offset(x, 150), 7, Palette.charcoal);
  }
  for (var i = 0; i < 5; i++) {
    paintFlowerHead(b, Offset(30 + i * 48.0, 196), 12, const ['lavender', 'daisy', 'poppy', 'tulip', 'lavender'][i]);
  }
}

void _lockedSign(Brush b) {
  _ground(b, const Rect.fromLTRB(60, 184, 120, 196));
  b.shape(Shapes.rrect(const Rect.fromLTRB(82, 90, 98, 192), 4), Palette.wood);
  b.shape(Shapes.rrect(const Rect.fromLTRB(20, 30, 160, 120), 14), Palette.woodLight);
  _planks(b, const Rect.fromLTRB(20, 30, 160, 120), Palette.woodLight, vertical: false, gap: 30);
  b.shape(Shapes.star(const Offset(90, 75), 30, 14), Palette.sunflower);
  for (final o in const [Offset(30, 40), Offset(150, 40)]) {
    b.dot(o, 4, Palette.woodDark);
  }
}
