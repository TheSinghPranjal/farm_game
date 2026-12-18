import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../../utilities/noise.dart';
import '../art_asset.dart';
import '../art_registry.dart';
import '../brush.dart';
import '../shapes.dart';

/// Full-screen painted scene backgrounds (ASSET_BIBLE.md §7).
///
/// Scenes are 2400×1440 with the 1920×1080 safe area centred at
/// [safeOrigin]; wider or taller screens reveal the bleed. The interactive
/// foreground (plots, animals, stations) is drawn by the game on top.
const sceneSize = Size(2400, 1440);
const safeOrigin = Offset(240, 180);

/// Horizon line in scene space for outdoor scenes (38% of the safe area).
const horizonY = 180 + 1080 * 0.38;

/// Map world is 2880 wide (FARM_WORLD_MAP.md §1) plus vertical bleed.
const mapSize = Size(2880, 1440);

List<ArtAsset> backgroundArt() => [
      ArtAsset('bg/home_panorama', sceneSize, (b, s) => _home(b)),
      ArtAsset('bg/map_ground', mapSize, (b, s) => _mapGround(b)),
      ArtAsset('bg/vegetable_field', sceneSize, (b, s) => _vegetableField(b)),
      ArtAsset('bg/orchard', sceneSize, (b, s) => _orchard(b)),
      ArtAsset('bg/flower_garden', sceneSize, (b, s) => _flowerGarden(b)),
      ArtAsset('bg/barn_interior', sceneSize, (b, s) => _barnInterior(b)),
      ArtAsset('bg/barn_yard', sceneSize, (b, s) => _barnYard(b)),
      ArtAsset('bg/pond', sceneSize, (b, s) => _pond(b)),
      ArtAsset('bg/bee_garden', sceneSize, (b, s) => _beeGarden(b)),
      ArtAsset('bg/workshop', sceneSize, (b, s) => _workshop(b)),
      ArtAsset('bg/windmill', sceneSize, (b, s) => _windmill(b)),
      ArtAsset('bg/tractor_shed', sceneSize, (b, s) => _tractorShed(b)),
      ArtAsset('bg/tractor_field', sceneSize, (b, s) => _tractorField(b)),
      ArtAsset('bg/road_far', sceneSize, (b, s) => _roadFar(b)),
      ArtAsset('bg/road_mid', sceneSize, (b, s) => _roadMid(b)),
      ArtAsset('bg/road_near', sceneSize, (b, s) => _roadNear(b)),
      ArtAsset('bg/market', sceneSize, (b, s) => _market(b)),
      for (final season in const ['spring', 'summer', 'autumn', 'winter'])
        ArtAsset('bg/season_$season', sceneSize, (b, s) => _season(b, season)),
    ];

// ------------------------------------------------------------------- kit

void _drawAsset(Brush b, String id, Offset groundCenter, double height, {bool flip = false}) {
  final a = ArtRegistry.instance.asset(id);
  final k = height / a.size.height;
  b.canvas.save();
  b.canvas.translate(groundCenter.dx, groundCenter.dy);
  b.canvas.scale(flip ? -k : k, k);
  b.canvas.translate(-a.size.width * a.anchor.dx, -a.size.height * a.anchor.dy);
  a.paint(b, a.size);
  b.canvas.restore();
}

void _sky(Brush b, Size s, {double horizon = horizonY, Color top = Palette.sky, Color bottom = Palette.paper}) {
  final r = Rect.fromLTWH(0, 0, s.width, horizon + 120);
  b.canvas.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, [top.shade(0.04), top.tint(0.35), bottom], const [0, 0.6, 1]));
  // Warm sun glow from the top-left.
  b.canvas.drawCircle(const Offset(360, 120), 520, Paint()
    ..shader = Gradient.radial(const Offset(360, 120), 520, [Palette.sunflower.tint(0.55).op(0.55), Palette.sunflower.op(0)]));
  b.shape(Shapes.circle(const Offset(360, 170), 70), Palette.sunflower.tint(0.4), lineWidth: 1.8, blotches: 0);
  final rnd = SeededRandom(s.width.round());
  for (var i = 0; i < (s.width / 520).round(); i++) {
    final c = Offset(rnd.range(0, s.width), rnd.range(120, horizon - 200));
    paintCloud(b, c, rnd.range(0.8, 1.4));
  }
}

void paintCloud(Brush b, Offset c, double k) {
  b.shape(Shapes.puffy(c, 120 * k, 44 * k, bumps: 7, bumpiness: 0.28, phase: c.dx), Palette.cream, line: Palette.sky.shade(0.15), lineWidth: 1.6, blotches: 0);
}

/// A rolling ridge of hills from x=0..width with its base at [baseY].
void _hills(Brush b, double width, double baseY, double height, Color color, int seed, {double bottom = 1440, double waves = 3}) {
  final n = Noise(seed);
  final pts = <Offset>[Offset(-40, bottom)];
  for (var x = -40.0; x <= width + 40; x += 60) {
    final y = baseY - height * (0.55 + 0.45 * math.sin(x / width * math.pi * waves + seed)) - n.at(x / 300) * height * 0.25;
    pts.add(Offset(x, y));
  }
  pts.add(Offset(width + 40, bottom));
  final path = Shapes.curve(pts.sublist(1, pts.length - 1))
    ..lineTo(width + 40, bottom)
    ..lineTo(-40, bottom)
    ..close();
  b.shape(path, color, blotches: 2, lineWidth: 2);
}

void _treeLine(Brush b, double width, double y, double k, int seed, {Color color = Palette.foliageDark}) {
  final rnd = SeededRandom(seed);
  for (var x = 20.0; x < width; x += rnd.range(70, 140) * k) {
    final h = rnd.range(70, 120) * k;
    b.shape(Shapes.puffy(Offset(x, y - h * 0.6), h * 0.45, h * 0.55, bumps: 6, bumpiness: 0.18, phase: x), color.tint(rnd.range(0, 0.2)), lineWidth: 1.6, blotches: 0.3);
  }
}

void _grassTufts(Brush b, Rect area, int count, int seed, {Color color = Palette.leaf}) {
  final rnd = SeededRandom(seed);
  for (var i = 0; i < count; i++) {
    final p = Offset(rnd.range(area.left, area.right), rnd.range(area.top, area.bottom));
    final k = 0.6 + (p.dy - area.top) / area.height * 0.8;
    for (var j = -1; j <= 1; j++) {
      b.stroke(Shapes.curve([p, p + Offset(j * 6 * k, -14 * k), p + Offset(j * 10 * k, -24 * k)]), color.shade(rnd.range(0, 0.2)), width: 2.4 * k, alpha: 0.8);
    }
  }
}

void _meadowFlowers(Brush b, Rect area, int count, int seed) {
  final rnd = SeededRandom(seed);
  const colors = [Palette.cream, Palette.sunflower, Palette.pink, Palette.lavender];
  for (var i = 0; i < count; i++) {
    final p = Offset(rnd.range(area.left, area.right), rnd.range(area.top, area.bottom));
    final r = 4 + (p.dy - area.top) / area.height * 6;
    for (var k = 0; k < 5; k++) {
      final a = k / 5 * math.pi * 2;
      b.dot(p + Offset(math.cos(a), math.sin(a)) * r * 0.8, r * 0.6, colors[i % colors.length]);
    }
    b.dot(p, r * 0.4, Palette.sunflower.shade(0.2));
  }
}

void _fence(Brush b, double x0, double x1, double y, double k, {Color color = Palette.woodLight}) {
  for (var x = x0; x <= x1; x += 70 * k) {
    b.shape(Shapes.rrect(Rect.fromLTRB(x - 7 * k, y - 70 * k, x + 7 * k, y), 4 * k), color, lineWidth: 1.6);
  }
  for (final dy in [52.0, 24.0]) {
    b.shape(Shapes.rrect(Rect.fromLTRB(x0 - 10, y - dy * k - 6 * k, x1 + 10, y - dy * k + 6 * k), 4), color.shade(0.06), lineWidth: 1.6, blotches: 0.2);
  }
}

void _picketFence(Brush b, double x0, double x1, double y, double k) {
  for (var x = x0; x <= x1; x += 44 * k) {
    b.shape(Shapes.polygon([Offset(x - 12 * k, y), Offset(x - 12 * k, y - 70 * k), Offset(x, y - 86 * k), Offset(x + 12 * k, y - 70 * k), Offset(x + 12 * k, y)]), Palette.cream, lineWidth: 1.6, blotches: 0);
  }
  b.shape(Shapes.rrect(Rect.fromLTRB(x0 - 16, y - 52 * k, x1 + 16, y - 42 * k), 3), Palette.cream.shade(0.05), lineWidth: 1.4, blotches: 0);
}

void _outdoorBase(Brush b, {required int seed, Color ground = Palette.grass, double horizon = horizonY}) {
  _sky(b, sceneSize, horizon: horizon);
  _hills(b, sceneSize.width, horizon + 40, 150, Palette.grass.tint(0.25).desaturate(0.2), seed, waves: 2);
  _treeLine(b, sceneSize.width, horizon + 40, 0.9, seed + 1, color: Palette.leaf.tint(0.15));
  _hills(b, sceneSize.width, horizon + 120, 90, ground.tint(0.08), seed + 2, waves: 1.5);
}

void _woodWall(Brush b, Rect r, Color c) {
  b.shape(Shapes.rect(r), c, blotches: 3);
  for (var x = r.left + 90; x < r.right; x += 90) {
    b.line(Offset(x, r.top), Offset(x, r.bottom), c.shade(0.25), width: 3);
  }
  final rnd = SeededRandom(r.width.round());
  for (var i = 0; i < 40; i++) {
    final p = Offset(rnd.range(r.left, r.right), rnd.range(r.top, r.bottom));
    b.stroke(Shapes.curve([p, p + Offset(rnd.range(-6, 6), 30)]), c.shade(0.3), width: 1.4, alpha: 0.4);
  }
}

// ---------------------------------------------------------------- scenes

void _home(Brush b) {
  _outdoorBase(b, seed: 11);
  _drawAsset(b, 'building/windmill_working', const Offset(1780, 700), 420);
  _drawAsset(b, 'building/windmill_sails', const Offset(1780, 520), 300);
  _drawAsset(b, 'building/barn_renovated', const Offset(1460, 780), 330);
  _drawAsset(b, 'building/farmhouse_painted', const Offset(880, 800), 360);
  b.shape(Shapes.rect(const Rect.fromLTRB(0, 820, 2400, 1440)), Palette.grass, blotches: 3);
  _drawAsset(b, 'map/vegetable_field_6', const Offset(1880, 1060), 260);
  // Path from the house.
  b.shape(Shapes.blob(const [Offset(840, 820), Offset(920, 820), Offset(1100, 1000), Offset(1240, 1440), Offset(860, 1440), Offset(900, 1000)], tension: 0.6), Palette.soil.tint(0.35), outline: false);
  _fence(b, 0, 600, 900, 1.2);
  _grassTufts(b, const Rect.fromLTRB(0, 860, 2400, 1440), 160, 3);
  _meadowFlowers(b, const Rect.fromLTRB(0, 900, 2400, 1440), 90, 4);
}

void _mapGround(Brush b) {
  const s = mapSize;
  _sky(b, s, horizon: 300);
  _hills(b, s.width, 360, 120, Palette.grass.tint(0.25).desaturate(0.2), 21, waves: 3);
  _treeLine(b, s.width, 360, 0.8, 22, color: Palette.leaf.tint(0.15));
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 360, 2900, 1460)), Palette.grass, blotches: 6);
  // Meadow patches.
  final rnd = SeededRandom(23);
  for (var i = 0; i < 18; i++) {
    final c = Offset(rnd.range(0, s.width), rnd.range(420, 1400));
    b.glaze(Shapes.puffy(c, rnd.range(80, 200), rnd.range(30, 70), bumps: 6), Palette.leaf, opacity: 0.18, blur: 12);
  }
  // Dirt roads connecting every location (spline shared with the map layer).
  const mainRoad = [Offset(-20, 640), Offset(500, 610), Offset(1000, 650), Offset(1440, 610), Offset(1960, 650), Offset(2560, 620), Offset(2900, 640)];
  for (final w in const [124.0, 104.0]) {
    b.stroke(Shapes.curve(mainRoad), w == 124 ? Palette.soil.tint(0.1) : Palette.soil.tint(0.45), width: w);
  }
  const spurs = [
    [Offset(250, 620), Offset(260, 520), Offset(250, 450)],
    [Offset(760, 630), Offset(770, 520), Offset(760, 440)],
    [Offset(1440, 610), Offset(1440, 520), Offset(1440, 470)],
    [Offset(1960, 650), Offset(1960, 540), Offset(1960, 460)],
    [Offset(2560, 620), Offset(2560, 530), Offset(2560, 470)],
    [Offset(420, 630), Offset(430, 720), Offset(420, 790)],
    [Offset(980, 650), Offset(980, 720), Offset(980, 770)],
    [Offset(1600, 620), Offset(1600, 720), Offset(1600, 800)],
    [Offset(2420, 630), Offset(2420, 720), Offset(2420, 790)],
  ];
  for (final sp in spurs) {
    b.stroke(Shapes.curve(sp), Palette.soil.tint(0.1), width: 88);
    b.stroke(Shapes.curve(sp), Palette.soil.tint(0.45), width: 72);
  }
  _grassTufts(b, const Rect.fromLTRB(0, 400, 2880, 1440), 260, 24);
  _meadowFlowers(b, const Rect.fromLTRB(0, 420, 2880, 1440), 140, 25);
  _fence(b, 0, 2880, 1100, 1.1);
}

void _vegetableField(Brush b) {
  _outdoorBase(b, seed: 31);
  _drawAsset(b, 'building/barn_renovated', const Offset(1980, 690), 220);
  _drawAsset(b, 'building/farmhouse_painted', const Offset(420, 700), 220);
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 700, 2420, 1460)), Palette.grass, blotches: 4);
  // Big soft soil bed where plots are placed.
  b.shape(Shapes.blob(const [Offset(240, 820), Offset(1200, 760), Offset(2160, 820), Offset(2240, 1140), Offset(1200, 1220), Offset(160, 1140)], tension: 0.7), Palette.soil.tint(0.3), blotches: 3);
  _fence(b, 0, 2400, 760, 1.2);
  _grassTufts(b, const Rect.fromLTRB(0, 1180, 2400, 1440), 90, 32);
  _meadowFlowers(b, const Rect.fromLTRB(0, 1240, 2400, 1440), 40, 33);
  _drawAsset(b, 'decoration/scarecrow', const Offset(2200, 860), 260);
}

void _orchard(Brush b) {
  _outdoorBase(b, seed: 41);
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 690, 2420, 1460)), Palette.grass.tint(0.05), blotches: 4);
  _treeLine(b, 2400, 720, 1.6, 42, color: Palette.leaf);
  // Low stone wall.
  for (var x = 0.0; x < 2400; x += 70) {
    b.shape(Shapes.oval(Offset(x + (x % 140 == 0 ? 0 : 20), 760), 80, 46), Palette.stone, lineWidth: 1.6, blotches: 0.3);
  }
  _grassTufts(b, const Rect.fromLTRB(0, 780, 2400, 1440), 160, 43);
  _meadowFlowers(b, const Rect.fromLTRB(0, 800, 2400, 1440), 70, 44);
}

void _flowerGarden(Brush b) {
  _outdoorBase(b, seed: 51);
  _drawAsset(b, 'building/farmhouse_painted', const Offset(1900, 700), 240);
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 700, 2420, 1460)), Palette.grass, blotches: 4);
  _picketFence(b, 0, 2400, 780, 1.1);
  // Stone path.
  for (var i = 0; i < 9; i++) {
    final t = i / 8;
    b.shape(Shapes.oval(Offset(1200 + math.sin(t * 3) * 120, 820 + t * 620), 120 + t * 60, 50 + t * 20), Palette.stone.tint(0.2), lineWidth: 1.6);
  }
  _grassTufts(b, const Rect.fromLTRB(0, 800, 2400, 1440), 120, 52);
  _meadowFlowers(b, const Rect.fromLTRB(0, 1200, 2400, 1440), 80, 53);
}

void _barnInterior(Brush b) {
  _woodWall(b, const Rect.fromLTRB(0, 0, 2400, 1000), Palette.barn.shade(0.05));
  // Beams.
  for (final x in const [300.0, 1200.0, 2100.0]) {
    b.shape(Shapes.rect(Rect.fromLTRB(x - 30, 0, x + 30, 1000)), Palette.woodDark);
  }
  b.shape(Shapes.rect(const Rect.fromLTRB(0, 120, 2400, 180)), Palette.woodDark);
  // Window with sunlight.
  b.shape(Shapes.rrect(const Rect.fromLTRB(1540, 240, 1820, 520), 20), Palette.sky.tint(0.3), line: Palette.cream, lineWidth: 8);
  b.canvas.drawPath(Shapes.polygon(const [Offset(1540, 240), Offset(1820, 240), Offset(1500, 1300), Offset(900, 1300)]), Paint()
    ..shader = Gradient.linear(const Offset(1680, 240), const Offset(1200, 1300), [Palette.sunflower.tint(0.6).op(0.45), Palette.sunflower.op(0)]));
  // Straw floor.
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 980, 2420, 1460)), Palette.sunflower.tint(0.25), blotches: 4);
  final rnd = SeededRandom(61);
  for (var i = 0; i < 260; i++) {
    final p = Offset(rnd.range(0, 2400), rnd.range(990, 1440));
    b.line(p, p + Offset(rnd.range(-30, 30), rnd.range(-6, 6)), Palette.sunflower.shade(0.3), width: 2);
  }
  _drawAsset(b, 'tool/hay_bale', const Offset(140, 1040), 220);
  _drawAsset(b, 'tool/hay_bale', const Offset(2280, 1040), 220);
}

void _barnYard(Brush b) {
  _outdoorBase(b, seed: 71);
  _drawAsset(b, 'building/barn_renovated', const Offset(1200, 720), 420);
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 700, 2420, 1460)), Palette.grass.shade(0.03), blotches: 4);
  b.shape(Shapes.blob(const [Offset(1060, 720), Offset(1340, 720), Offset(1500, 1440), Offset(900, 1440)], tension: 0.4), Palette.soil.tint(0.35), outline: false);
  // Pen fences (four pens either side of the lane).
  for (final x in const [[80.0, 820.0], [1580.0, 2320.0]]) {
    _fence(b, x[0], x[1], 900, 1.0);
    _fence(b, x[0], x[1], 1220, 1.0);
  }
  _grassTufts(b, const Rect.fromLTRB(0, 760, 2400, 1440), 150, 72);
}

void _pond(Brush b) {
  _outdoorBase(b, seed: 81);
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 700, 2420, 1460)), Palette.grass, blotches: 4);
  _drawAssetPond(b, const Rect.fromLTRB(420, 760, 1980, 1320));
  _grassTufts(b, const Rect.fromLTRB(0, 740, 2400, 1440), 90, 82, color: Palette.leaf.shade(0.1));
  for (var i = 0; i < 14; i++) {
    final x = 400.0 + i * 20 + (i > 6 ? 1300 : 0);
    b.stroke(Shapes.curve([Offset(x, 1300), Offset(x + 6, 1160), Offset(x - 4, 1060)]), Palette.leaf.shade(0.2), width: 6);
    if (i % 3 == 0) b.shape(Shapes.rrect(Rect.fromLTRB(x - 8, 1040, x + 8, 1100), 8), Palette.woodDark, lineWidth: 1.4);
  }
}

void _drawAssetPond(Brush b, Rect r) {
  final a = ArtRegistry.instance.asset('building/pond_base');
  b.canvas.save();
  b.canvas.translate(r.left, r.top);
  b.canvas.scale(r.width / a.size.width, r.height / a.size.height);
  a.paint(b, a.size);
  b.canvas.restore();
}

void _beeGarden(Brush b) {
  _outdoorBase(b, seed: 91);
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 700, 2420, 1460)), Palette.grass.tint(0.05), blotches: 4);
  _meadowFlowers(b, const Rect.fromLTRB(0, 720, 2400, 1000), 220, 92);
  _picketFence(b, 0, 2400, 760, 0.9);
  _grassTufts(b, const Rect.fromLTRB(0, 1000, 2400, 1440), 120, 93);
}

void _workshop(Brush b) {
  _woodWall(b, const Rect.fromLTRB(0, 0, 2400, 1040), Palette.woodLight.shade(0.05));
  // Windows with warm light.
  for (final x in const [520.0, 1880.0]) {
    b.shape(Shapes.rrect(Rect.fromLTRB(x - 160, 200, x + 160, 520), 24), Palette.sky.tint(0.4), line: Palette.cream, lineWidth: 10);
    b.line(Offset(x, 206), Offset(x, 514), Palette.cream, width: 8);
    b.canvas.drawCircle(Offset(x, 380), 420, Paint()..shader = Gradient.radial(Offset(x, 380), 420, [Palette.sunflower.tint(0.6).op(0.35), Palette.sunflower.op(0)]));
  }
  // Shelves with jars.
  for (final y in const [300.0, 470.0]) {
    b.shape(Shapes.rrect(Rect.fromLTRB(900, y, 1500, y + 24), 6), Palette.woodDark);
    for (var i = 0; i < 6; i++) {
      final id = const ['strawberry_jam', 'honey_jar', 'apple_juice', 'milk_bottle', 'orange_juice', 'honey_jar'][(i + y.round()) % 6];
      _drawAsset(b, 'product/$id', Offset(950 + i * 100.0, y + 18), 110);
    }
  }
  // Workbench (stations sit on this).
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 1020, 2420, 1460)), Palette.wood, blotches: 4);
  for (var y = 1100.0; y < 1440; y += 90) {
    b.line(Offset(0, y), Offset(2400, y), Palette.woodDark, width: 3);
  }
  // Hanging utensils.
  for (var i = 0; i < 4; i++) {
    final x = 220.0 + i * 70;
    b.line(Offset(x, 600), Offset(x, 700), Palette.charcoal, width: 3);
    b.shape(Shapes.circle(Offset(x, 730), 28), Palette.stone.shade(0.15));
  }
}

void _windmill(Brush b) {
  _outdoorBase(b, seed: 101);
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 720, 2420, 1460)), Palette.grass, blotches: 4);
  _hills(b, 2400, 1000, 160, Palette.grass.tint(0.1), 102, waves: 1);
  _grassTufts(b, const Rect.fromLTRB(0, 900, 2400, 1440), 140, 103);
  _drawAsset(b, 'map/tractor_field_4', const Offset(2000, 900), 260);
}

void _tractorShed(Brush b) {
  _woodWall(b, const Rect.fromLTRB(0, 0, 2400, 1020), Palette.sea.desaturate(0.35).tint(0.25));
  for (var i = 0; i < 3; i++) {
    final x = 600.0 + i * 600;
    b.shape(Shapes.rect(Rect.fromLTRB(x - 20, 0, x + 20, 1020)), Palette.woodDark);
  }
  // Pegboard with attachments hanging.
  b.shape(Shapes.rrect(const Rect.fromLTRB(260, 180, 900, 560), 20), Palette.woodLight);
  _drawAsset(b, 'vehicle/attachment/plough', const Offset(420, 520), 200);
  _drawAsset(b, 'vehicle/attachment/seeder', const Offset(740, 520), 220);
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 1000, 2420, 1460)), Palette.stone.shade(0.08), blotches: 4);
  for (var x = 0.0; x < 2400; x += 600) {
    b.line(Offset(x + 300, 1000), Offset(x + 200, 1440), Palette.sunflower.shade(0.1), width: 10);
  }
}

void _tractorField(Brush b) {
  _sky(b, sceneSize, horizon: 420);
  _hills(b, 2400, 470, 120, Palette.grass.tint(0.25).desaturate(0.2), 111, waves: 2);
  _treeLine(b, 2400, 470, 0.7, 112, color: Palette.leaf.tint(0.15));
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 470, 2420, 1460)), Palette.grass.shade(0.02), blotches: 5);
  // Field boundary (rows are drawn by the game inside this area).
  b.shape(Shapes.rrect(const Rect.fromLTRB(200, 540, 2200, 1340), 60), Palette.grass.tint(0.1), lineWidth: 3);
  _fence(b, 0, 2400, 540, 0.8);
  _grassTufts(b, const Rect.fromLTRB(0, 1340, 2400, 1440), 60, 113);
  _drawAsset(b, 'building/tractor_shed', const Offset(2280, 520), 160);
}

void _roadFar(Brush b) {
  _sky(b, sceneSize, horizon: 640);
  _hills(b, 2400, 700, 200, Palette.grass.tint(0.3).desaturate(0.25), 121, waves: 2.5);
  _hills(b, 2400, 820, 140, Palette.grass.tint(0.15), 122, waves: 2);
}

void _roadMid(Brush b) {
  _treeLine(b, 2400, 900, 1.4, 131, color: Palette.leaf);
  _fence(b, 0, 2400, 960, 1.0);
}

void _roadNear(Brush b) {
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 940, 2420, 1460)), Palette.grass, blotches: 4);
  final road = Shapes.curve(const [Offset(-20, 1120), Offset(600, 1090), Offset(1200, 1130), Offset(1800, 1100), Offset(2420, 1120)]);
  b.stroke(road, Palette.soil.shade(0.08), width: 190);
  b.stroke(road, Palette.soil.tint(0.3), width: 160);
  for (var x = 40.0; x < 2400; x += 160) {
    b.stroke(Shapes.curve([Offset(x, 1112), Offset(x + 60, 1110)]), Palette.cream.shade(0.1), width: 6, alpha: 0.6);
  }
  _grassTufts(b, const Rect.fromLTRB(0, 1220, 2400, 1440), 100, 141);
  _meadowFlowers(b, const Rect.fromLTRB(0, 1260, 2400, 1440), 50, 142);
}

void _market(Brush b) {
  _outdoorBase(b, seed: 151);
  _drawAsset(b, 'building/workshop_timber', const Offset(300, 720), 300);
  _drawAsset(b, 'building/farmhouse_painted', const Offset(2120, 720), 300);
  // Cobbled square.
  b.shape(Shapes.rect(const Rect.fromLTRB(-20, 700, 2420, 1460)), Palette.stone.tint(0.2), blotches: 4);
  final rnd = SeededRandom(152);
  for (var y = 740.0; y < 1440; y += 46) {
    for (var x = (y ~/ 46).isOdd ? 0.0 : 30.0; x < 2400; x += 64) {
      b.shape(Shapes.oval(Offset(x + rnd.range(-6, 6), y), 54, 30), Palette.stone.shade(rnd.range(0, 0.08)), lineWidth: 1.2, blotches: 0, bloom: false, wobble: 1.2);
    }
  }
  b.stroke(Shapes.curve(const [Offset(0, 260), Offset(1200, 380), Offset(2400, 260)]), Palette.woodDark, width: 3);
  for (var i = 0; i < 26; i++) {
    final t = i / 25;
    final p = Offset(t * 2400, 260 + math.sin(t * math.pi) * 120);
    b.shape(Shapes.triangle(p, p + const Offset(46, 0), p + const Offset(23, 56)), [Palette.barn, Palette.sunflower, Palette.sea, Palette.leaf][i % 4], lineWidth: 1.4, blotches: 0);
  }
}

void _season(Brush b, String season) {
  final rnd = SeededRandom(season.length * 97);
  switch (season) {
    case 'spring':
      for (var i = 0; i < 70; i++) {
        final p = Offset(rnd.range(0, 2400), rnd.range(0, 1440));
        b.canvas.save();
        b.canvas.translate(p.dx, p.dy);
        b.canvas.rotate(rnd.angle());
        b.shape(Shapes.leaf(Offset.zero, const Offset(22, 0), 12), Palette.pink.tint(0.3), lineWidth: 1, blotches: 0, bloom: false);
        b.canvas.restore();
      }
    case 'summer':
      for (var i = 0; i < 8; i++) {
        final a = 0.2 + i * 0.12;
        b.canvas.drawPath(Shapes.polygon([const Offset(360, 170), Offset(360 + math.cos(a) * 2600, 170 + math.sin(a) * 2600), Offset(360 + math.cos(a + 0.05) * 2600, 170 + math.sin(a + 0.05) * 2600)]),
            Paint()..color = Palette.sunflower.tint(0.6).op(0.12));
      }
    case 'autumn':
      for (var i = 0; i < 60; i++) {
        final p = Offset(rnd.range(0, 2400), rnd.range(0, 1440));
        b.canvas.save();
        b.canvas.translate(p.dx, p.dy);
        b.canvas.rotate(rnd.angle());
        b.shape(Shapes.leaf(Offset.zero, const Offset(34, 0), 18), [Palette.carrot, Palette.apple, Palette.sunflower.shade(0.1)][i % 3], lineWidth: 1.2, blotches: 0, bloom: false);
        b.canvas.restore();
      }
    case 'winter':
      for (var i = 0; i < 180; i++) {
        final p = Offset(rnd.range(0, 2400), rnd.range(0, 1440));
        b.dot(p, rnd.range(3, 8), Palette.cream, opacity: 0.85);
      }
      b.canvas.drawRect(const Rect.fromLTRB(0, 1300, 2400, 1440), Paint()..color = Palette.cream.op(0.5));
  }
}
