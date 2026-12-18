import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../shapes.dart';
import 'produce.dart';
import 'props.dart' show paintCoin;

/// UI decorations, icons and particles (ASSET_BIBLE.md §4).
const uiIconIds = [
  'home', 'back_to_farm', 'settings', 'map', 'inventory', 'collection', 'paintbrush',
  'mission_flag', 'play', 'lock', 'star', 'star_empty', 'coin', 'heart',
  'music', 'sfx', 'animal_sound', 'voice', 'mute', 'haptics', 'close', 'check', 'refresh', 'avatar', 'tractor', 'market_day',
];

List<ArtAsset> uiArt() => [
      ArtAsset('ui/button_round', const Size(200, 200), (b, s) => _roundButton(b, false), anchor: const Offset(0.5, 0.5)),
      ArtAsset('ui/button_round_pressed', const Size(200, 200), (b, s) => _roundButton(b, true), anchor: const Offset(0.5, 0.5)),
      ArtAsset('ui/button_wide', const Size(480, 180), (b, s) => _wideButton(b, Palette.leaf), anchor: const Offset(0.5, 0.5)),
      ArtAsset('ui/button_wide_sun', const Size(480, 180), (b, s) => _wideButton(b, Palette.sunflower.shade(0.05)), anchor: const Offset(0.5, 0.5)),
      ArtAsset('ui/panel_paper', const Size(800, 560), (b, s) => _panel(b, s), anchor: const Offset(0.5, 0.5)),
      ArtAsset('ui/banner_ribbon', const Size(900, 200), (b, s) => _ribbon(b), anchor: const Offset(0.5, 0.5)),
      ArtAsset('ui/tray_wood', const Size(1600, 240), (b, s) => _tray(b, s), anchor: const Offset(0.5, 1)),
      ArtAsset('ui/progress_leaf_empty', const Size(100, 100), (b, s) => _progressLeaf(b, false), anchor: const Offset(0.5, 0.5)),
      ArtAsset('ui/progress_leaf_full', const Size(100, 100), (b, s) => _progressLeaf(b, true), anchor: const Offset(0.5, 0.5)),
      ArtAsset('ui/hand_pointer', const Size(160, 180), (b, s) => _handPointer(b, tap: false), anchor: const Offset(0.4, 0.1)),
      ArtAsset('ui/hand_pointer_tap', const Size(160, 180), (b, s) => _handPointer(b, tap: true), anchor: const Offset(0.4, 0.1)),
      ArtAsset('ui/sticker_frame', const Size(240, 240), (b, s) => _stickerFrame(b), anchor: const Offset(0.5, 0.5)),
      ArtAsset('ui/glow', const Size(300, 300), (b, s) => _glow(b), anchor: const Offset(0.5, 0.5)),
      ArtAsset('ui/title_logo', const Size(1000, 360), (b, s) => _logo(b), anchor: const Offset(0.5, 0.5)),
      for (final id in uiIconIds)
        ArtAsset('icon/$id', const Size(120, 120), (b, s) => _icon(b, id), anchor: const Offset(0.5, 0.5)),
      ..._particles(),
    ];

// ------------------------------------------------------------- frames

void _roundButton(Brush b, bool pressed) {
  final c = const Offset(100, 100);
  if (!pressed) b.shape(Shapes.circle(c + const Offset(0, 8), 84), Palette.woodDark, outline: false);
  b.shape(Shapes.circle(c + Offset(0, pressed ? 6 : 0), 84), Palette.woodLight);
  b.shape(Shapes.circle(c + Offset(0, pressed ? 6 : 0), 68), Palette.cream.shade(0.02), lineWidth: 1.6);
}

void _wideButton(Brush b, Color c) {
  b.shape(Shapes.rrect(const Rect.fromLTRB(20, 34, 460, 170), 60), c.shade(0.3), outline: false);
  b.shape(Shapes.rrect(const Rect.fromLTRB(20, 20, 460, 156), 60), c);
  b.shape(Shapes.rrect(const Rect.fromLTRB(46, 34, 434, 70), 18), Palette.cream.op(0.35), outline: false, blotches: 0, bloom: false);
}

void _panel(Brush b, Size s) {
  final r = Rect.fromLTWH(20, 20, s.width - 40, s.height - 40);
  b.shadow(r.shift(const Offset(0, 14)), opacity: 0.25);
  b.shape(Shapes.rrect(r, 40), Palette.woodLight);
  b.shape(Shapes.rrect(r.deflate(24), 28), Palette.paper, lineWidth: 1.6, blotches: 2);
  for (final o in [r.topLeft + const Offset(14, 14), r.topRight + const Offset(-14, 14), r.bottomLeft + const Offset(14, -14), r.bottomRight + const Offset(-14, -14)]) {
    b.dot(o, 6, Palette.woodDark);
  }
}

void _ribbon(Brush b) {
  for (final s in const [-1.0, 1.0]) {
    final x = 450 + s * 380;
    b.shape(Shapes.polygon([Offset(x - s * 40, 70), Offset(x + s * 60, 70), Offset(x + s * 30, 120), Offset(x + s * 60, 170), Offset(x - s * 40, 170)]), Palette.barn.shade(0.15));
  }
  b.shape(Shapes.blob(const [Offset(90, 40), Offset(450, 20), Offset(810, 40), Offset(810, 150), Offset(450, 130), Offset(90, 150)], tension: 0.4), Palette.barn);
}

void _tray(Brush b, Size s) {
  b.shape(Shapes.rrect(Rect.fromLTWH(0, 30, s.width, s.height - 30), 40), Palette.wood);
  for (var x = 120.0; x < s.width; x += 160) {
    b.line(Offset(x, 40), Offset(x, s.height - 10), Palette.woodDark, width: 2);
  }
  b.shape(Shapes.rrect(Rect.fromLTWH(10, 20, s.width - 20, 30), 14), Palette.woodLight, lineWidth: 1.6);
}

void _progressLeaf(Brush b, bool full) {
  final leaf = Shapes.leaf(const Offset(20, 84), const Offset(84, 18), 46);
  if (full) {
    b.shape(leaf, Palette.leaf);
    b.stroke(Shapes.curve(const [Offset(24, 80), Offset(52, 52), Offset(78, 24)]), Palette.leaf.tint(0.4), width: 2);
  } else {
    b.canvas.drawPath(leaf, Paint()..color = Palette.cream.op(0.8));
    b.pencil(leaf, Palette.woodDark, width: 2.4);
  }
}

void _handPointer(Brush b, {required bool tap}) {
  const skin = Color(0xFFF6C9A8);
  b.canvas.save();
  if (tap) {
    b.canvas.translate(64, 18);
    b.canvas.scale(0.92);
    b.canvas.translate(-64, -18);
    for (var i = 0; i < 3; i++) {
      final a = -math.pi / 2 + (i - 1) * 0.7;
      b.line(const Offset(64, 18) + Offset(math.cos(a), math.sin(a)) * 30, const Offset(64, 18) + Offset(math.cos(a), math.sin(a)) * 48, Palette.sunflower.shade(0.2), width: 5);
    }
  }
  b.shape(Shapes.rrect(const Rect.fromLTRB(50, 18, 78, 110), 14), skin);
  b.shape(Shapes.blob(const [Offset(48, 96), Offset(116, 88), Offset(136, 134), Offset(110, 172), Offset(56, 168), Offset(40, 132)]), skin);
  for (var i = 0; i < 3; i++) {
    b.stroke(Shapes.curve([Offset(82 + i * 14.0, 100), Offset(86 + i * 14.0, 116)]), skin.pencil, width: 1.6, alpha: 0.6);
  }
  b.canvas.restore();
}

void _stickerFrame(Brush b) {
  b.shape(Shapes.puffy(const Offset(120, 120), 104, 104, bumps: 14, bumpiness: 0.06), Palette.cream, line: Palette.woodLight.shade(0.2), lineWidth: 3, bloom: false);
  b.pencil(Shapes.circle(const Offset(120, 120), 88), Palette.woodLight, width: 2);
}

void _glow(Brush b) {
  b.canvas.drawCircle(const Offset(150, 150), 150, Paint()..shader = Gradient.radial(const Offset(150, 150), 150, [Palette.sunflower.tint(0.5).op(0.8), Palette.sunflower.op(0)]));
}

void _logo(Brush b) {
  // Wordless logo plate: barn-roof sign with a carrot, apple and tractor wheel.
  b.shape(Shapes.blob(const [Offset(40, 300), Offset(60, 120), Offset(500, 30), Offset(940, 120), Offset(960, 300), Offset(500, 340)], tension: 0.5), Palette.barn);
  b.shape(Shapes.blob(const [Offset(80, 280), Offset(96, 140), Offset(500, 64), Offset(904, 140), Offset(920, 280), Offset(500, 310)], tension: 0.5), Palette.cream);
  paintCarrot(b, const Offset(220, 190), 70);
  paintApple(b, const Offset(780, 200), 70);
  paintSunflowerHead(b, const Offset(500, 170), 80);
}

// -------------------------------------------------------------- icons

void _icon(Brush b, String id) {
  const c = Offset(60, 60);
  switch (id) {
    case 'home':
      b.shape(Shapes.rrect(const Rect.fromLTRB(28, 56, 92, 100), 6), Palette.cream.shade(0.04));
      b.shape(Shapes.triangle(const Offset(16, 60), const Offset(60, 18), const Offset(104, 60)), Palette.barn);
      b.shape(Shapes.rrect(const Rect.fromLTRB(50, 70, 70, 100), 8), Palette.sea);
    case 'back_to_farm':
      b.shape(Shapes.rrect(const Rect.fromLTRB(40, 50, 100, 98), 4), Palette.barn);
      b.shape(Shapes.triangle(const Offset(34, 54), const Offset(70, 22), const Offset(106, 54)), Palette.cream.shade(0.05));
      b.shape(Shapes.polygon(const [Offset(8, 74), Offset(34, 50), Offset(34, 64), Offset(48, 64), Offset(48, 84), Offset(34, 84), Offset(34, 98)]), Palette.leaf);
    case 'settings':
      // Flower-shaped "gear".
      for (var i = 0; i < 8; i++) {
        final a = i / 8 * math.pi * 2;
        b.shape(Shapes.circle(c + Offset(math.cos(a), math.sin(a)) * 30, 14), Palette.lavender, lineWidth: 1.4, blotches: 0);
      }
      b.shape(Shapes.circle(c, 22), Palette.sunflower);
    case 'map':
      b.shape(Shapes.polygon(const [Offset(14, 30), Offset(44, 20), Offset(76, 30), Offset(106, 20), Offset(106, 92), Offset(76, 102), Offset(44, 92), Offset(14, 102)]), Palette.cream.shade(0.05));
      b.stroke(Shapes.curve(const [Offset(26, 80), Offset(50, 54), Offset(72, 70), Offset(94, 40)]), Palette.barn, width: 3);
      b.shape(Shapes.drop(const Offset(94, 44), 8), Palette.apple, lineWidth: 1.2, blotches: 0);
    case 'inventory':
      b.shape(Shapes.rrect(const Rect.fromLTRB(16, 50, 104, 100), 8), Palette.wood);
      paintCarrot(b, const Offset(40, 44), 18);
      paintApple(b, const Offset(66, 44), 16);
      paintCorn(b, const Offset(88, 40), 16);
      b.line(const Offset(20, 74), const Offset(100, 74), Palette.woodDark, width: 2);
    case 'collection':
      b.shape(Shapes.rrect(const Rect.fromLTRB(18, 22, 102, 98), 8), Palette.leaf);
      b.shape(Shapes.rrect(const Rect.fromLTRB(26, 22, 102, 92), 6), Palette.cream, lineWidth: 1.4);
      b.shape(Shapes.star(const Offset(64, 56), 20, 9), Palette.sunflower);
    case 'paintbrush':
      b.line(const Offset(30, 96), const Offset(80, 36), Palette.wood, width: 10);
      b.shape(Shapes.drop(const Offset(88, 30), 12), Palette.apple);
      for (final (o, col) in const [(Offset(26, 30), Palette.sky), (Offset(40, 18), Palette.sunflower)]) {
        b.dot(o, 7, col);
      }
    case 'mission_flag':
      b.line(const Offset(34, 104), const Offset(34, 16), Palette.woodDark, width: 6);
      b.shape(Shapes.blob(const [Offset(36, 18), Offset(96, 30), Offset(80, 44), Offset(96, 60), Offset(36, 60)], tension: 0.3), Palette.barn);
      b.shape(Shapes.star(const Offset(58, 39), 10, 5), Palette.sunflower, lineWidth: 1, blotches: 0, bloom: false);
    case 'play':
      b.shape(Shapes.triangle(const Offset(38, 22), const Offset(98, 60), const Offset(38, 98)), Palette.leaf);
    case 'lock':
      b.stroke(Shapes.curve(const [Offset(40, 58), Offset(40, 30), Offset(60, 18), Offset(80, 30), Offset(80, 58)]), Palette.stone.shade(0.3), width: 9);
      b.shape(Shapes.rrect(const Rect.fromLTRB(26, 54, 94, 104), 12), Palette.sunflower.shade(0.1));
      b.shape(Shapes.heart(const Offset(60, 78), 10), Palette.woodDark, lineWidth: 1, blotches: 0);
    case 'star':
      b.shape(Shapes.star(c, 50, 22), Palette.sunflower);
      b.dot(c + const Offset(-14, -10), 6, Palette.cream, opacity: 0.8);
    case 'star_empty':
      b.canvas.drawPath(Shapes.star(c, 50, 22), Paint()..color = Palette.cream.op(0.7));
      b.pencil(Shapes.star(c, 50, 22), Palette.woodLight.shade(0.2), width: 3);
    case 'coin':
      paintCoin(b, c, 46);
    case 'heart':
      b.shape(Shapes.heart(c, 44), Palette.apple);
    case 'music':
      b.shape(Shapes.oval(const Offset(40, 86), 34, 26), Palette.lavender.shade(0.2));
      b.shape(Shapes.oval(const Offset(88, 76), 34, 26), Palette.lavender.shade(0.2));
      b.line(const Offset(54, 84), const Offset(54, 26), Palette.ink, width: 5);
      b.line(const Offset(102, 74), const Offset(102, 18), Palette.ink, width: 5);
      b.line(const Offset(54, 28), const Offset(102, 18), Palette.ink, width: 8);
    case 'sfx':
      b.shape(Shapes.polygon(const [Offset(18, 46), Offset(40, 46), Offset(66, 22), Offset(66, 98), Offset(40, 74), Offset(18, 74)]), Palette.sea);
      for (var i = 0; i < 2; i++) {
        b.stroke(Shapes.curve([Offset(78 + i * 14.0, 40 - i * 10.0), Offset(88 + i * 16.0, 60), Offset(78 + i * 14.0, 80 + i * 10.0)]), Palette.sea.shade(0.2), width: 4);
      }
    case 'animal_sound':
      b.shape(Shapes.circle(c, 40), const Color(0xFFF7EEDF));
      b.shape(Shapes.oval(const Offset(60, 76), 54, 34), Palette.pink.tint(0.2));
      b.eye(const Offset(46, 50), 5);
      b.eye(const Offset(74, 50), 5);
      b.shape(Shapes.puffy(const Offset(40, 30), 12, 10, bumps: 4), const Color(0xFFB08465), outline: false, blotches: 0);
    case 'voice':
      b.shape(Shapes.rrect(const Rect.fromLTRB(16, 18, 104, 82), 24), Palette.cream, line: Palette.woodDark, lineWidth: 3);
      b.shape(Shapes.triangle(const Offset(34, 78), const Offset(56, 80), const Offset(30, 104)), Palette.cream, line: Palette.woodDark, lineWidth: 3);
      for (var i = 0; i < 3; i++) {
        b.dot(Offset(40 + i * 20.0, 50), 6, Palette.woodDark);
      }
    case 'mute':
      b.shape(Shapes.polygon(const [Offset(18, 46), Offset(40, 46), Offset(66, 22), Offset(66, 98), Offset(40, 74), Offset(18, 74)]), Palette.stone.shade(0.1));
      b.line(const Offset(78, 42), const Offset(106, 78), Palette.apple, width: 7);
      b.line(const Offset(106, 42), const Offset(78, 78), Palette.apple, width: 7);
    case 'haptics':
      b.shape(Shapes.rrect(const Rect.fromLTRB(38, 16, 82, 104), 12), Palette.sea.tint(0.2));
      for (final s in const [-1.0, 1.0]) {
        b.stroke(Shapes.curve([Offset(60 + s * 34, 36), Offset(60 + s * 42, 60), Offset(60 + s * 34, 84)]), Palette.sea.shade(0.2), width: 4);
      }
    case 'close':
      b.line(const Offset(32, 32), const Offset(88, 88), Palette.apple, width: 12);
      b.line(const Offset(88, 32), const Offset(32, 88), Palette.apple, width: 12);
    case 'check':
      b.stroke(Shapes.curve(const [Offset(24, 62), Offset(50, 88), Offset(98, 30)], tension: 0.2), Palette.leaf, width: 14);
    case 'refresh':
      b.stroke(Shapes.curve(const [Offset(92, 60), Offset(80, 28), Offset(44, 26), Offset(26, 60), Offset(44, 94), Offset(80, 90)]), Palette.leaf, width: 8);
      b.shape(Shapes.triangle(const Offset(80, 14), const Offset(104, 36), const Offset(74, 44)), Palette.leaf);
    case 'avatar':
      b.shape(Shapes.circle(const Offset(60, 70), 34), const Color(0xFFEFC09A));
      b.shape(Shapes.oval(const Offset(60, 40), 104, 24), Palette.sunflower.tint(0.15));
      b.shape(Shapes.blob(const [Offset(36, 40), Offset(44, 14), Offset(76, 14), Offset(84, 40)], tension: 0.5), Palette.sunflower.tint(0.1));
      b.eye(const Offset(48, 70), 4.5);
      b.eye(const Offset(72, 70), 4.5);
      b.smile(const Offset(60, 84), 14);
    case 'tractor':
      b.shape(Shapes.rrect(const Rect.fromLTRB(20, 46, 104, 84), 10), const Color(0xFFD9705F));
      b.shape(Shapes.rrect(const Rect.fromLTRB(26, 20, 60, 50), 6), const Color(0xFFD9705F).tint(0.2));
      b.shape(Shapes.circle(const Offset(40, 88), 22), Palette.charcoal);
      b.shape(Shapes.circle(const Offset(92, 94), 14), Palette.charcoal);
      b.dot(const Offset(40, 88), 8, Palette.cream);
    case 'market_day':
      b.shape(Shapes.rrect(const Rect.fromLTRB(20, 56, 100, 104), 6), Palette.woodLight);
      b.shape(Shapes.rrect(const Rect.fromLTRB(12, 26, 108, 58), 8), Palette.barn);
      for (var x = 20.0; x < 104; x += 24) {
        b.canvas.drawRect(Rect.fromLTWH(x, 28, 12, 28), Paint()..color = Palette.cream.op(0.8));
      }
      paintApple(b, const Offset(44, 80), 12);
      paintCarrot(b, const Offset(76, 80), 12);
  }
}

// ---------------------------------------------------------- particles

List<ArtAsset> _particles() {
  ArtAsset p(String id, void Function(Brush b) paint, {Size size = const Size(60, 60)}) =>
      ArtAsset('particle/$id', size, (b, s) => paint(b), anchor: const Offset(0.5, 0.5));
  return [
    p('water_drop', (b) => b.shape(Shapes.drop(const Offset(30, 38), 14), Palette.water.tint(0.2), lineWidth: 1.4, blotches: 0)),
    p('dirt_clod', (b) => b.shape(Shapes.puffy(const Offset(30, 30), 18, 14, bumps: 5, bumpiness: 0.25), Palette.soil, lineWidth: 1.4, blotches: 0)),
    p('sparkle', (b) => b.shape(Shapes.star(const Offset(30, 30), 26, 7, points: 4), Palette.sunflower.tint(0.3), lineWidth: 1.2, blotches: 0, bloom: false)),
    p('heart', (b) => b.shape(Shapes.heart(const Offset(30, 30), 20), Palette.apple.tint(0.1), lineWidth: 1.4, blotches: 0)),
    p('bubble', (b) {
      b.canvas.drawCircle(const Offset(30, 30), 22, Paint()..color = Palette.water.tint(0.6).op(0.35));
      b.pencil(Shapes.circle(const Offset(30, 30), 22), Palette.sea, width: 1.6);
      b.dot(const Offset(22, 22), 5, Palette.cream, opacity: 0.9);
    }),
    p('leaf', (b) => b.shape(Shapes.leaf(const Offset(10, 46), const Offset(50, 14), 20), Palette.leaf, lineWidth: 1.2, blotches: 0)),
    p('petal', (b) => b.shape(Shapes.leaf(const Offset(14, 44), const Offset(46, 16), 18), Palette.pink.tint(0.2), lineWidth: 1.2, blotches: 0)),
    p('steam', (b) => b.shape(Shapes.puffy(const Offset(30, 30), 22, 18, bumps: 5), Palette.cream.op(0.9), lineWidth: 1.2, blotches: 0)),
    p('dust', (b) => b.shape(Shapes.puffy(const Offset(30, 30), 24, 18, bumps: 6), Palette.woodLight.tint(0.5), lineWidth: 1.2, blotches: 0)),
    for (final (i, c) in const [(0, Palette.barn), (1, Palette.sunflower), (2, Palette.sea), (3, Palette.leaf), (4, Palette.lavender)])
      p('confetti_$i', (b) => b.shape(Shapes.rrect(const Rect.fromLTRB(18, 22, 42, 38), 4), c, lineWidth: 1, blotches: 0, bloom: false)),
    p('seed_puff', (b) {
      for (final o in const [Offset(20, 30), Offset(36, 24), Offset(34, 40)]) {
        b.shape(Shapes.oval(o, 10, 14), const Color(0xFFC9A36F), lineWidth: 1, blotches: 0, bloom: false);
      }
    }),
    p('coin_glint', (b) => paintCoin(b, const Offset(30, 30), 24)),
    p('zzz', (b) {
      for (final (o, k) in const [(Offset(12, 26), 1.0), (Offset(38, 10), 0.6)]) {
        final z = Path()
          ..moveTo(o.dx, o.dy)
          ..lineTo(o.dx + 22 * k, o.dy)
          ..lineTo(o.dx, o.dy + 22 * k)
          ..lineTo(o.dx + 22 * k, o.dy + 22 * k);
        b.stroke(z, Palette.sea.shade(0.2), width: 4 * k + 1);
      }
    }),
    p('question', (b) {
      b.shape(Shapes.circle(const Offset(30, 30), 26), Palette.cream, line: Palette.woodDark, lineWidth: 2.4);
      b.stroke(Shapes.curve(const [Offset(22, 22), Offset(30, 14), Offset(38, 22), Offset(30, 32), Offset(30, 38)]), Palette.woodDark, width: 4);
      b.dot(const Offset(30, 46), 3.5, Palette.woodDark);
    }),
  ];
}
