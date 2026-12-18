import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../shapes.dart';
import 'orchard.dart';
import 'produce.dart';

/// Farming and care tools (ASSET_BIBLE.md §4, ANIMAL_CARE_SPECIFICATION §5).
const _size = Size(180, 180);
const _c = Offset(90, 92);

List<ArtAsset> toolArt() => [
      _t('hoe', _hoe),
      _t('seed_pouch', _seedPouch),
      _t('watering_can', (b) => paintWateringCan(b, _c + const Offset(-10, 14), 0.92, tilt: 0)),
      _t('watering_can_tilted', (b) => paintWateringCan(b, _c + const Offset(-10, 16), 0.88, tilt: -0.6)),
      ArtAsset('tool/basket', _size, (b, s) {
        b.canvas.translate(0, 20);
        b.canvas.scale(180 / 220);
        paintBasket(b, const Size(220, 170), const []);
      }),
      _t('feed_bucket', _feedBucket),
      _t('grass_bundle', _grassBundle),
      _t('hay_bale', _hayBale),
      _t('leafy_branch', _leafyBranch),
      _t('carrot_feed', (b) => paintCarrot(b, _c + const Offset(0, 6), 52)),
      _t('veggie_scraps', _veggieScraps),
      _t('milk_pail', (b) => _pail(b, full: false)),
      _t('milk_pail_full', (b) => _pail(b, full: true)),
      _t('brush', _brushTool),
      _t('sponge', _sponge),
      _t('bubble_wand', _bubbleWand),
      _t('broom', _broom),
      _t('shears', _shears),
      _t('ribbon', _ribbon),
      _t('flower_clip', (b) => paintFlowerHead(b, _c, 44, 'daisy')),
      _t('fish_feed_scoop', _fishScoop),
      _t('fish_feed_sack', _fishSack),
      _t('honey_frame', _honeyFrame),
      _t('hand', _hand),
    ];

ArtAsset _t(String id, void Function(Brush b) paint) =>
    ArtAsset('tool/$id', _size, (b, s) => paint(b), anchor: const Offset(0.5, 0.5));

void _handle(Brush b, Offset a, Offset z, {double w = 12, Color color = Palette.wood}) {
  final d = z - a;
  final n = Offset(-d.dy, d.dx) / d.distance * (w / 2);
  b.shape(Shapes.polygon([a + n, z + n, z - n, a - n]), color, lineWidth: 1.6, blotches: 0);
}

void _hoe(Brush b) {
  _handle(b, const Offset(140, 20), const Offset(50, 140));
  final blade = Shapes.blob([const Offset(20, 128), const Offset(70, 120), const Offset(78, 150), const Offset(30, 166)], tension: 0.4);
  b.shape(blade, const Color(0xFFB7C2C6));
}

void _seedPouch(Brush b) {
  final pouch = Shapes.blob([
    _c + const Offset(-40, -40), _c + const Offset(0, -30), _c + const Offset(40, -40),
    _c + const Offset(62, 30), _c + const Offset(30, 66), _c + const Offset(-30, 66), _c + const Offset(-62, 30),
  ]);
  b.shape(pouch, const Color(0xFFC9A36F));
  b.stroke(Shapes.curve([_c + const Offset(-44, -24), _c + const Offset(0, -14), _c + const Offset(44, -24)]), Palette.barn, width: 4);
  for (var i = 0; i < 4; i++) {
    paintSeed(b, _c + Offset(-24 + i * 16.0, 20 + (i.isOdd ? 8 : 0)), 11, color: Palette.woodDark.tint(0.2));
  }
}

void paintWateringCan(Brush b, Offset c, double k, {double tilt = 0}) {
  b.canvas.save();
  b.canvas.translate(c.dx, c.dy);
  b.canvas.rotate(tilt);
  b.canvas.scale(k);
  const col = Color(0xFF8FBFD0);
  // Spout.
  b.shape(Shapes.polygon(const [Offset(30, 10), Offset(80, -40), Offset(88, -32), Offset(40, 24)]), col.shade(0.08));
  b.shape(Shapes.oval(const Offset(84, -38), 22, 14), col.shade(0.15), lineWidth: 1.4);
  // Handle.
  b.stroke(Shapes.curve(const [Offset(-50, -10), Offset(-60, -50), Offset(-10, -58), Offset(20, -30)]), col.shade(0.2), width: 9);
  b.shape(Shapes.rrect(const Rect.fromLTWH(-52, -30, 92, 76), 18), col);
  b.shape(Shapes.oval(const Offset(-6, -30), 70, 14), col.shade(0.12), lineWidth: 1.4);
  b.shape(Shapes.heart(const Offset(-6, 8), 12), Palette.cream, lineWidth: 1.2, blotches: 0);
  b.canvas.restore();
}

void _feedBucket(Brush b) {
  final body = Shapes.polygon([_c + const Offset(-54, -30), _c + const Offset(54, -30), _c + const Offset(42, 60), _c + const Offset(-42, 60)]);
  b.stroke(Shapes.curve([_c + const Offset(-50, -28), _c + const Offset(0, -86), _c + const Offset(50, -28)]), Palette.charcoal, width: 4);
  b.shape(Shapes.puffy(_c + const Offset(0, -34), 52, 14, bumps: 10, bumpiness: 0.3), Palette.sunflower.shade(0.1), lineWidth: 1.4);
  b.shape(body, Palette.barn.tint(0.1));
  b.line(_c + const Offset(-50, -12), _c + const Offset(50, -12), Palette.barn.shade(0.2), width: 2);
}

void _grassBundle(Brush b) {
  for (var i = -5; i <= 5; i++) {
    final base = _c + Offset(i * 3.0, 60);
    b.shape(Shapes.leaf(base, _c + Offset(i * 9.0, -60 + i.abs() * 6.0), 12, bend: i * 0.02), i.isEven ? Palette.leaf : Palette.grass.shade(0.1), lineWidth: 1.2, blotches: 0);
  }
  b.shape(Shapes.rrect(Rect.fromCenter(center: _c + const Offset(0, 30), width: 46, height: 14), 5), Palette.barn, lineWidth: 1.4);
}

void _hayBale(Brush b) {
  final r = Rect.fromCenter(center: _c + const Offset(0, 10), width: 140, height: 100);
  b.shadow(Rect.fromCenter(center: r.bottomCenter, width: 140, height: 16));
  b.shape(Shapes.rrect(r, 16), Palette.sunflower.shade(0.12));
  for (var i = 0; i < 12; i++) {
    final x = r.left + 10 + i * 11.0;
    b.stroke(Shapes.curve([Offset(x, r.top + 8), Offset(x + 4, r.center.dy), Offset(x - 2, r.bottom - 8)]), Palette.sunflower.shade(0.35), width: 1.3, alpha: 0.6);
  }
  for (final x in [r.left + 38, r.right - 38]) {
    b.line(Offset(x, r.top), Offset(x, r.bottom), Palette.barn, width: 4);
  }
}

void _leafyBranch(Brush b) {
  b.stroke(Shapes.curve(const [Offset(30, 160), Offset(80, 100), Offset(150, 30)]), Palette.woodDark, width: 7);
  for (var i = 0; i < 6; i++) {
    final t = 0.2 + i * 0.13;
    final p = Offset.lerp(const Offset(30, 160), const Offset(150, 30), t)!;
    final side = i.isEven ? 1 : -1;
    b.shape(Shapes.leaf(p, p + Offset(side * 40.0, -side * 10 - 20), 22), Palette.leaf.shade(i.isEven ? 0 : 0.08), lineWidth: 1.4, blotches: 0);
  }
}

void _veggieScraps(Brush b) {
  b.shape(Shapes.oval(_c + const Offset(0, 40), 150, 50), Palette.wood);
  paintCarrot(b, _c + const Offset(-30, 0), 26);
  paintCabbage(b, _c + const Offset(26, 10), 24);
  paintApple(b, _c + const Offset(0, 22), 20);
  b.shape(Shapes.blob([_c + const Offset(-75, 40), _c + const Offset(75, 40), _c + const Offset(55, 70), _c + const Offset(-55, 70)]), Palette.wood.shade(0.05));
}

void _pail(Brush b, {required bool full}) {
  const col = Color(0xFFC9D3D6);
  b.stroke(Shapes.curve([_c + const Offset(-50, -30), _c + const Offset(0, -88), _c + const Offset(50, -30)]), Palette.charcoal, width: 4);
  final body = Shapes.polygon([_c + const Offset(-56, -30), _c + const Offset(56, -30), _c + const Offset(44, 64), _c + const Offset(-44, 64)]);
  b.shape(body, col);
  b.shape(Shapes.oval(_c + const Offset(0, -30), 112, 22), full ? Palette.cream : col.shade(0.2), lineWidth: 1.6);
  for (final y in const [-4.0, 40.0]) {
    b.line(_c + Offset(-52, y), _c + Offset(52, y), col.shade(0.25), width: 2);
  }
}

void _brushTool(Brush b) {
  final head = Shapes.rrect(Rect.fromCenter(center: _c + const Offset(0, -6), width: 130, height: 46), 20);
  for (var i = 0; i < 10; i++) {
    b.line(_c + Offset(-56 + i * 12.5, 14), _c + Offset(-56 + i * 12.5, 44), Palette.woodDark, width: 4);
  }
  b.shape(head, Palette.barn.tint(0.15));
  b.shape(Shapes.rrect(Rect.fromCenter(center: _c + const Offset(0, -34), width: 70, height: 24), 12), Palette.wood);
}

void _sponge(Brush b) {
  final r = Rect.fromCenter(center: _c, width: 120, height: 80);
  b.shape(Shapes.rrect(r, 24), Palette.lemon);
  for (final o in const [Offset(-30, -10), Offset(10, 12), Offset(32, -16), Offset(-12, 20), Offset(-40, 18)]) {
    b.shape(Shapes.circle(_c + o, 5), Palette.lemon.shade(0.2), lineWidth: 0.8, blotches: 0, bloom: false);
  }
  for (final o in const [Offset(40, -50), Offset(62, -30), Offset(-50, -48)]) {
    _bubble(b, _c + o, 12);
  }
}

void _bubble(Brush b, Offset c, double r) {
  b.canvas.drawCircle(c, r, Paint()..color = Palette.water.tint(0.6).op(0.35));
  b.pencil(Shapes.circle(c, r), Palette.sea, width: 1.4);
  b.canvas.drawCircle(c + Offset(-r * 0.35, -r * 0.35), r * 0.25, Paint()..color = Palette.cream.op(0.9));
}

void _bubbleWand(Brush b) {
  _handle(b, const Offset(60, 170), const Offset(86, 84), w: 10, color: Palette.lavender);
  b.shape(Shapes.ring(const Offset(96, 56), 32, 22), Palette.lavender);
  _bubble(b, const Offset(140, 40), 18);
  _bubble(b, const Offset(150, 90), 11);
}

void _broom(Brush b) {
  _handle(b, const Offset(150, 14), const Offset(80, 110), w: 10);
  final bristles = Shapes.blob(const [Offset(60, 100), Offset(100, 116), Offset(80, 170), Offset(20, 160)], tension: 0.4);
  b.shape(bristles, Palette.sunflower.shade(0.15));
  for (var i = 0; i < 7; i++) {
    b.line(Offset(78 - i * 4.0, 112 + i * 1.0), Offset(70 - i * 8.0, 162), Palette.sunflower.shade(0.4), width: 1.4);
  }
  b.line(const Offset(62, 116), const Offset(98, 126), Palette.barn, width: 4);
}

void _shears(Brush b) {
  // Rounded, toy-like shears.
  for (final s in const [-1.0, 1.0]) {
    b.canvas.save();
    b.canvas.translate(_c.dx, _c.dy);
    b.canvas.rotate(s * 0.25);
    b.shape(Shapes.blob(const [Offset(-6, 0), Offset(6, 0), Offset(4, -70), Offset(-2, -76), Offset(-8, -60)], tension: 0.3), const Color(0xFFC9D3D6));
    b.shape(Shapes.ring(const Offset(0, 36), 22, 12), Palette.sea);
    b.canvas.restore();
  }
  b.dot(_c, 5, Palette.charcoal);
}

void _ribbon(Brush b) {
  for (final s in const [-1.0, 1.0]) {
    b.shape(Shapes.blob([_c, _c + Offset(s * 60, -36), _c + Offset(s * 64, 20)], tension: 0.5), Palette.pink.shade(0.05));
    b.shape(Shapes.polygon([_c + Offset(s * 4, 6), _c + Offset(s * 30, 64), _c + Offset(s * 14, 60), _c + Offset(s * 6, 72)]), Palette.pink.shade(0.1));
  }
  b.shape(Shapes.circle(_c, 14), Palette.pink.shade(0.15));
}

void _fishScoop(Brush b) {
  _handle(b, const Offset(150, 40), const Offset(100, 90), w: 12);
  b.shape(Shapes.blob(const [Offset(20, 90), Offset(100, 80), Offset(110, 120), Offset(60, 150), Offset(24, 130)]), const Color(0xFFC9D3D6));
  for (var i = 0; i < 7; i++) {
    b.dot(Offset(40 + i * 9.0, 100 + (i.isOdd ? 6 : 0)), 5, Palette.carrot.shade(0.1));
  }
}

void _fishSack(Brush b) {
  final sack = Shapes.blob([_c + const Offset(-40, -50), _c + const Offset(40, -50), _c + const Offset(62, 40), _c + const Offset(40, 68), _c + const Offset(-40, 68), _c + const Offset(-62, 40)]);
  b.shape(sack, const Color(0xFFE6D3B1));
  b.shape(Shapes.oval(_c + const Offset(0, -50), 84, 20), Palette.carrot.shade(0.1), lineWidth: 1.4);
  // Little fish label.
  final f = _c + const Offset(0, 16);
  b.shape(Shapes.oval(f, 50, 28), Palette.carrot);
  b.shape(Shapes.triangle(f + const Offset(22, 0), f + const Offset(40, -14), f + const Offset(40, 14)), Palette.carrot);
  b.dot(f + const Offset(-12, -3), 3, Palette.ink);
}

void _honeyFrame(Brush b) {
  b.canvas.save();
  b.canvas.translate(_c.dx, _c.dy);
  b.canvas.rotate(-0.15);
  b.canvas.translate(-_c.dx, -_c.dy);
  // Reuse the honeycomb product art at tool size.
  final frame = Rect.fromCenter(center: _c, width: 130, height: 104);
  b.shape(Shapes.rrect(frame, 6), Palette.wood);
  b.shape(Shapes.rrect(frame.deflate(12), 4), const Color(0xFFF0B640), lineWidth: 1.4);
  for (var y = 0; y < 3; y++) {
    for (var x = 0; x < 4; x++) {
      final p = Offset(frame.left + 26 + x * 26.0 + (y.isOdd ? 13 : 0), frame.top + 28 + y * 24.0);
      final hex = [for (var k = 0; k < 6; k++) p + Offset(math.cos(k * math.pi / 3) * 10, math.sin(k * math.pi / 3) * 10)];
      b.stroke(Shapes.polygon(hex), const Color(0xFFF0B640).shade(0.3), width: 1.2, alpha: 0.6);
    }
  }
  b.canvas.restore();
}

/// Big friendly pointing hand for the tutorial pointer.
void _hand(Brush b) {
  const skin = Color(0xFFF6C9A8);
  final palm = Shapes.blob(const [Offset(60, 90), Offset(120, 84), Offset(138, 130), Offset(110, 168), Offset(62, 164), Offset(46, 128)]);
  final finger = Shapes.rrect(const Rect.fromLTWH(62, 20, 26, 88), 13);
  b.shape(finger, skin);
  b.shape(palm, skin);
  for (var i = 0; i < 3; i++) {
    b.stroke(Shapes.curve([Offset(92 + i * 14.0, 96), Offset(96 + i * 14.0, 110)]), skin.pencil, width: 1.6, alpha: 0.6);
  }
  b.shape(Shapes.rrect(const Rect.fromLTWH(58, 150, 76, 26), 8), Palette.sea);
}
