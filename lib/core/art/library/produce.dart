import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../brush.dart';
import '../shapes.dart';

/// Item painters for every crop, fruit and flower item. Each draws the item
/// centred at [c] with nominal radius [s] so it can be reused at any size:
/// as inventory icons, on plants, in baskets, on seed packets and in orders.
typedef ItemPainter = void Function(Brush b, Offset c, double s);

void _leafTuft(Brush b, Offset base, double s, {int n = 3, double spread = 0.5, Color color = Palette.leaf}) {
  for (var i = 0; i < n; i++) {
    final t = n == 1 ? 0.0 : (i / (n - 1) - 0.5) * 2;
    final tip = base + Offset(t * s * spread, -s * (0.8 - t.abs() * 0.15));
    b.shape(Shapes.leaf(base, tip, s * 0.32, bend: t * 0.1), color, lineWidth: 1.6, blotches: 0);
  }
}

void paintCarrot(Brush b, Offset c, double s) {
  final top = c + Offset(0, -s * 0.55);
  // Feathery fronds.
  for (var i = -2; i <= 2; i++) {
    final tip = top + Offset(i * s * 0.22, -s * (0.75 - i.abs() * 0.12));
    b.shape(Shapes.leaf(top, tip, s * 0.16, bend: i * 0.05), Palette.leaf, lineWidth: 1.4, blotches: 0);
  }
  final root = Path()
    ..moveTo(c.dx - s * 0.36, c.dy - s * 0.55)
    ..quadraticBezierTo(c.dx, c.dy - s * 0.72, c.dx + s * 0.36, c.dy - s * 0.55)
    ..quadraticBezierTo(c.dx + s * 0.3, c.dy + s * 0.2, c.dx + s * 0.03, c.dy + s * 0.95)
    ..quadraticBezierTo(c.dx - s * 0.02, c.dy + s * 0.98, c.dx - s * 0.06, c.dy + s * 0.9)
    ..quadraticBezierTo(c.dx - s * 0.32, c.dy + s * 0.2, c.dx - s * 0.36, c.dy - s * 0.55)
    ..close();
  b.shape(root, Palette.carrot);
  for (var i = 0; i < 4; i++) {
    final y = c.dy - s * 0.3 + i * s * 0.28;
    final w = s * (0.26 - i * 0.05);
    b.stroke(Shapes.curve([Offset(c.dx - w, y), Offset(c.dx - w * 0.4, y + 3)]), Palette.carrot.pencil, width: 1.5, alpha: 0.7);
    b.stroke(Shapes.curve([Offset(c.dx + w * 0.2, y + s * 0.12), Offset(c.dx + w, y + s * 0.1)]), Palette.carrot.pencil, width: 1.5, alpha: 0.6);
  }
}

void paintTomato(Brush b, Offset c, double s, {Color color = Palette.apple}) {
  final body = Shapes.blob([
    c + Offset(0, -s * 0.62),
    c + Offset(s * 0.62, -s * 0.48),
    c + Offset(s * 0.82, s * 0.05),
    c + Offset(s * 0.5, s * 0.66),
    c + Offset(0, s * 0.74),
    c + Offset(-s * 0.5, s * 0.66),
    c + Offset(-s * 0.82, s * 0.05),
    c + Offset(-s * 0.62, -s * 0.48),
  ]);
  b.shape(body, color);
  b.shape(Shapes.star(c + Offset(0, -s * 0.56), s * 0.38, s * 0.12), Palette.leaf, lineWidth: 1.5, blotches: 0, bloom: false);
  b.line(c + Offset(0, -s * 0.58), c + Offset(s * 0.06, -s * 0.82), Palette.foliageDark, width: 3);
  b.canvas.drawOval(Rect.fromCenter(center: c + Offset(-s * 0.35, -s * 0.18), width: s * 0.22, height: s * 0.12), Paint()..color = Palette.cream.op(0.6));
}

void paintPotato(Brush b, Offset c, double s) {
  final body = Shapes.blob([
    c + Offset(-s * 0.85, -s * 0.1),
    c + Offset(-s * 0.5, -s * 0.55),
    c + Offset(s * 0.2, -s * 0.6),
    c + Offset(s * 0.85, -s * 0.25),
    c + Offset(s * 0.8, s * 0.3),
    c + Offset(s * 0.2, s * 0.58),
    c + Offset(-s * 0.55, s * 0.5),
  ]);
  b.shape(body, const Color(0xFFD9B27A));
  for (final o in const [Offset(-0.4, -0.1), Offset(0.2, -0.25), Offset(0.45, 0.2), Offset(-0.1, 0.3)]) {
    b.dot(c + Offset(o.dx * s, o.dy * s), s * 0.05, Palette.brown, opacity: 0.7);
  }
}

void paintRadish(Brush b, Offset c, double s) {
  _leafTuft(b, c + Offset(0, -s * 0.4), s * 0.9, n: 3, spread: 0.6);
  b.stroke(Shapes.curve([c + Offset(0, s * 0.5), c + Offset(s * 0.05, s * 0.85), c + Offset(-s * 0.02, s * 1.0)]), Palette.cream.shade(0.25), width: 2.5);
  b.shape(Shapes.blob([
    c + Offset(0, -s * 0.5),
    c + Offset(s * 0.55, -s * 0.2),
    c + Offset(s * 0.4, s * 0.35),
    c + Offset(0, s * 0.62),
    c + Offset(-s * 0.4, s * 0.35),
    c + Offset(-s * 0.55, -s * 0.2),
  ]), const Color(0xFFE07A8E));
  b.glaze(Shapes.oval(c + Offset(0, s * 0.42), s * 0.4, s * 0.25), Palette.cream, opacity: 0.55, blur: 3);
}

void paintCabbage(Brush b, Offset c, double s) {
  const g = Color(0xFF9CC98A);
  for (var i = 0; i < 5; i++) {
    final a = -math.pi / 2 + (i - 2) * 0.75;
    final o = c + Offset(math.cos(a) * s * 0.35, math.sin(a) * s * 0.15 + s * 0.15);
    b.shape(Shapes.oval(o, s * 0.95, s * 0.8), g.shade(0.08), blotches: 0.5);
  }
  b.shape(Shapes.circle(c + Offset(0, -s * 0.05), s * 0.55), g.tint(0.15));
  b.stroke(Shapes.curve([c + Offset(-s * 0.3, -s * 0.3), c + Offset(0, s * 0.05), c + Offset(s * 0.2, -s * 0.35)]), g.pencil, width: 1.6, alpha: 0.6);
  b.stroke(Shapes.curve([c + Offset(0, s * 0.45), c + Offset(0, -s * 0.1)]), g.pencil, width: 1.4, alpha: 0.5);
}

void paintCorn(Brush b, Offset c, double s) {
  final cob = Shapes.blob([
    c + Offset(0, -s * 0.95),
    c + Offset(s * 0.32, -s * 0.6),
    c + Offset(s * 0.36, s * 0.3),
    c + Offset(0, s * 0.75),
    c + Offset(-s * 0.36, s * 0.3),
    c + Offset(-s * 0.32, -s * 0.6),
  ]);
  b.shape(cob, Palette.sunflower);
  for (var r = 0; r < 7; r++) {
    for (var k = -1; k <= 1; k++) {
      final p = c + Offset(k * s * 0.17 + (r.isOdd ? s * 0.08 : 0), -s * 0.68 + r * s * 0.2);
      if ((p - c).dx.abs() > s * 0.3) continue;
      b.dot(p, s * 0.06, Palette.sunflower.shade(0.25), opacity: 0.45);
    }
  }
  b.shape(Shapes.leaf(c + Offset(-s * 0.05, s * 0.9), c + Offset(-s * 0.55, -s * 0.5), s * 0.42, bend: -0.1), Palette.leaf);
  b.shape(Shapes.leaf(c + Offset(s * 0.05, s * 0.9), c + Offset(s * 0.6, -s * 0.35), s * 0.4, bend: 0.1), Palette.leaf.tint(0.1));
}

void paintOnion(Brush b, Offset c, double s) {
  for (var i = -1; i <= 1; i++) {
    b.line(c + Offset(i * s * 0.08, s * 0.62), c + Offset(i * s * 0.18, s * 0.85), Palette.cream.shade(0.3), width: 1.6);
  }
  b.shape(Shapes.blob([
    c + Offset(0, -s * 0.75),
    c + Offset(s * 0.15, -s * 0.4),
    c + Offset(s * 0.65, 0),
    c + Offset(s * 0.4, s * 0.55),
    c + Offset(0, s * 0.65),
    c + Offset(-s * 0.4, s * 0.55),
    c + Offset(-s * 0.65, 0),
    c + Offset(-s * 0.15, -s * 0.4),
  ]), const Color(0xFFE2B062));
  for (var i = -1; i <= 1; i++) {
    b.stroke(Shapes.curve([c + Offset(i * s * 0.05, -s * 0.5), c + Offset(i * s * 0.35, 0), c + Offset(i * s * 0.12, s * 0.55)]), const Color(0xFFE2B062).pencil, width: 1.4, alpha: 0.5);
  }
  b.shape(Shapes.leaf(c + Offset(0, -s * 0.7), c + Offset(-s * 0.1, -s * 1.05), s * 0.12), Palette.leaf, lineWidth: 1.4, blotches: 0);
}

void paintSpinach(Brush b, Offset c, double s) {
  for (var i = 0; i < 5; i++) {
    final t = (i - 2) / 2;
    final base = c + Offset(0, s * 0.7);
    final tip = c + Offset(t * s * 0.75, -s * (0.85 - t.abs() * 0.2));
    b.shape(Shapes.leaf(base, tip, s * 0.55, bend: t * 0.08), i.isEven ? Palette.leaf.shade(0.12) : Palette.leaf);
    b.stroke(Shapes.curve([base, base + (tip - base) * 0.8]), Palette.leaf.tint(0.4), width: 1.4, alpha: 0.7);
  }
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, s * 0.62), width: s * 0.32, height: s * 0.16), 4), Palette.apple);
}

void paintCucumber(Brush b, Offset c, double s) {
  final body = Shapes.blob([
    c + Offset(-s * 0.95, -s * 0.15),
    c + Offset(-s * 0.6, -s * 0.38),
    c + Offset(s * 0.5, -s * 0.38),
    c + Offset(s * 0.95, -s * 0.12),
    c + Offset(s * 0.85, s * 0.2),
    c + Offset(s * 0.4, s * 0.36),
    c + Offset(-s * 0.6, s * 0.3),
    c + Offset(-s * 0.95, s * 0.12),
  ]);
  b.shape(body, const Color(0xFF6FA35E));
  b.glaze(Shapes.oval(c + Offset(0, -s * 0.12), s * 1.3, s * 0.16), Palette.cream, opacity: 0.35, blur: 2);
  final rnd = [const Offset(-0.5, 0.05), const Offset(-0.1, 0.15), const Offset(0.3, -0.05), const Offset(0.6, 0.12), const Offset(-0.3, -0.18), const Offset(0.1, -0.2)];
  for (final o in rnd) {
    b.dot(c + Offset(o.dx * s, o.dy * s), s * 0.035, Palette.cream, opacity: 0.8);
  }
  b.line(c + Offset(-s * 0.92, -s * 0.02), c + Offset(-s * 1.08, -s * 0.12), Palette.foliageDark, width: 3);
}

void paintPumpkin(Brush b, Offset c, double s) {
  const o = Color(0xFFEB9A45);
  b.shape(Shapes.oval(c + Offset(-s * 0.42, s * 0.05), s * 0.85, s * 1.15), o.shade(0.08), blotches: 0.4);
  b.shape(Shapes.oval(c + Offset(s * 0.42, s * 0.05), s * 0.85, s * 1.15), o.shade(0.08), blotches: 0.4);
  b.shape(Shapes.oval(c + Offset(0, s * 0.05), s * 0.85, s * 1.2), o);
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(s * 0.03, -s * 0.62), width: s * 0.16, height: s * 0.3), 5), Palette.woodDark.tint(0.1), lineWidth: 1.6);
  b.shape(Shapes.leaf(c + Offset(s * 0.08, -s * 0.55), c + Offset(s * 0.6, -s * 0.8), s * 0.3, bend: 0.1), Palette.leaf, lineWidth: 1.6);
}

void paintWheatBundle(Brush b, Offset c, double s) {
  for (var i = -3; i <= 3; i++) {
    final bottom = c + Offset(i * s * 0.05, s * 0.95);
    final top = c + Offset(i * s * 0.16, -s * 0.45);
    b.line(bottom, top, Palette.sunflower.shade(0.2), width: 2.2);
    paintWheatHead(b, top, s * 0.42, angle: i * 0.12);
  }
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, s * 0.35), width: s * 0.5, height: s * 0.14), 4), Palette.barn, lineWidth: 1.6);
}

void paintWheatHead(Brush b, Offset base, double s, {double angle = 0}) {
  final dir = Offset(math.sin(angle), -math.cos(angle));
  final perp = Offset(-dir.dy, dir.dx);
  for (var k = 0; k < 4; k++) {
    final p = base + dir * (s * 0.18 * k + s * 0.08);
    for (final side in const [-1, 1]) {
      final cc = p + perp * (side * s * 0.09);
      b.shape(Shapes.oval(cc, s * 0.16, s * 0.24), Palette.sunflower.shade(0.05), lineWidth: 1.2, blotches: 0, bloom: false, wobble: 0.6);
    }
  }
  b.shape(Shapes.oval(base + dir * (s * 0.82), s * 0.14, s * 0.22), Palette.sunflower.shade(0.05), lineWidth: 1.2, blotches: 0, bloom: false, wobble: 0.6);
}

void paintSunflowerHead(Brush b, Offset c, double s) {
  for (var i = 0; i < 14; i++) {
    final a = i / 14 * math.pi * 2;
    final tip = c + Offset(math.cos(a), math.sin(a)) * s;
    b.shape(Shapes.leaf(c + Offset(math.cos(a), math.sin(a)) * s * 0.35, tip, s * 0.3), Palette.sunflower, lineWidth: 1.3, blotches: 0, bloom: false);
  }
  b.shape(Shapes.circle(c, s * 0.42), Palette.brown);
  for (var i = 0; i < 10; i++) {
    final a = i * 2.4;
    final r = s * 0.3 * math.sqrt((i + 1) / 10);
    b.dot(c + Offset(math.cos(a), math.sin(a)) * r, s * 0.04, Palette.sunflower.shade(0.5), opacity: 0.6);
  }
}

void paintSunflowerSeeds(Brush b, Offset c, double s) {
  final pouch = Shapes.blob([
    c + Offset(-s * 0.5, -s * 0.35),
    c + Offset(s * 0.5, -s * 0.35),
    c + Offset(s * 0.75, s * 0.4),
    c + Offset(0, s * 0.8),
    c + Offset(-s * 0.75, s * 0.4),
  ]);
  b.shape(pouch, Palette.woodLight);
  b.shape(Shapes.oval(c + Offset(0, -s * 0.38), s * 1.0, s * 0.3), Palette.charcoal.tint(0.3));
  for (var i = 0; i < 6; i++) {
    final p = c + Offset((i - 2.5) * s * 0.15, -s * 0.48 + (i.isOdd ? -s * 0.06 : 0));
    _seed(b, p, s * 0.16, i * 0.4 - 1);
  }
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(0, -s * 0.18), width: s * 1.0, height: s * 0.1), 3), Palette.barn, lineWidth: 1.4);
}

void _seed(Brush b, Offset c, double s, double angle) {
  b.canvas.save();
  b.canvas.translate(c.dx, c.dy);
  b.canvas.rotate(angle);
  b.shape(Shapes.oval(Offset.zero, s * 0.6, s), Palette.charcoal, lineWidth: 1, blotches: 0, bloom: false, wobble: 0.4);
  b.line(Offset(0, -s * 0.4), Offset(0, s * 0.4), Palette.cream, width: 1.2);
  b.canvas.restore();
}

/// Generic seed used in planting (falls into the soil).
void paintSeed(Brush b, Offset c, double s, {Color color = const Color(0xFFC9A36F)}) {
  b.shape(Shapes.oval(c, s * 0.75, s), color, lineWidth: 1.4, blotches: 0);
}

// ---------------------------------------------------------------- fruits --

void paintApple(Brush b, Offset c, double s, {Color color = Palette.apple}) {
  final body = Shapes.blob([
    c + Offset(0, -s * 0.5),
    c + Offset(s * 0.45, -s * 0.72),
    c + Offset(s * 0.85, -s * 0.25),
    c + Offset(s * 0.62, s * 0.55),
    c + Offset(s * 0.2, s * 0.8),
    c + Offset(-s * 0.2, s * 0.8),
    c + Offset(-s * 0.62, s * 0.55),
    c + Offset(-s * 0.85, -s * 0.25),
    c + Offset(-s * 0.45, -s * 0.72),
  ]);
  b.shape(body, color);
  b.line(c + Offset(0, -s * 0.5), c + Offset(s * 0.08, -s * 0.9), Palette.woodDark, width: 3.2);
  b.shape(Shapes.leaf(c + Offset(s * 0.08, -s * 0.78), c + Offset(s * 0.55, -s * 0.95), s * 0.25), Palette.leaf, lineWidth: 1.4, blotches: 0);
  b.canvas.drawOval(Rect.fromCenter(center: c + Offset(-s * 0.4, -s * 0.2), width: s * 0.2, height: s * 0.32), Paint()..color = Palette.cream.op(0.55));
}

void paintOrange(Brush b, Offset c, double s) {
  b.shape(Shapes.circle(c, s * 0.8), const Color(0xFFF0A445));
  for (var i = 0; i < 9; i++) {
    final a = i * 2.1;
    final r = s * 0.55 * ((i % 3) + 1) / 3;
    b.dot(c + Offset(math.cos(a), math.sin(a)) * r, s * 0.03, const Color(0xFFF0A445).shade(0.25), opacity: 0.5);
  }
  b.dot(c + Offset(0, -s * 0.74), s * 0.07, Palette.foliageDark);
  b.shape(Shapes.leaf(c + Offset(0, -s * 0.74), c + Offset(s * 0.5, -s * 1.0), s * 0.25), Palette.leaf, lineWidth: 1.4, blotches: 0);
}

void paintLemon(Brush b, Offset c, double s) {
  b.shape(Shapes.blob([
    c + Offset(-s * 0.98, -s * 0.02),
    c + Offset(-s * 0.72, -s * 0.36),
    c + Offset(-s * 0.2, -s * 0.6),
    c + Offset(s * 0.35, -s * 0.58),
    c + Offset(s * 0.78, -s * 0.3),
    c + Offset(s * 1.0, s * 0.02),
    c + Offset(s * 0.75, s * 0.36),
    c + Offset(s * 0.2, s * 0.58),
    c + Offset(-s * 0.35, s * 0.56),
    c + Offset(-s * 0.76, s * 0.32),
  ], tension: 0.9), Palette.lemon);
  for (final o in const [Offset(-0.3, -0.1), Offset(0.2, 0.2), Offset(0.4, -0.2)]) {
    b.dot(c + Offset(o.dx * s, o.dy * s), s * 0.03, Palette.lemon.shade(0.3), opacity: 0.5);
  }
  b.shape(Shapes.leaf(c + Offset(s * 0.6, -s * 0.4), c + Offset(s * 0.95, -s * 0.85), s * 0.28), Palette.leaf, lineWidth: 1.4, blotches: 0);
}

void paintBanana(Brush b, Offset c, double s) {
  for (var i = 0; i < 3; i++) {
    final dx = (i - 1) * s * 0.28;
    final p = Path()
      ..moveTo(c.dx - s * 0.1 + dx * 0.3, c.dy - s * 0.75)
      ..quadraticBezierTo(c.dx + s * 0.75 + dx, c.dy - s * 0.3 + dx * 0.2, c.dx + s * 0.35 + dx, c.dy + s * 0.75)
      ..quadraticBezierTo(c.dx + s * 0.25 + dx, c.dy + s * 0.8, c.dx + s * 0.15 + dx, c.dy + s * 0.68)
      ..quadraticBezierTo(c.dx + s * 0.35 + dx * 0.8, c.dy - s * 0.15, c.dx - s * 0.2 + dx * 0.3, c.dy - s * 0.6)
      ..close();
    b.shape(p, i == 1 ? Palette.lemon : Palette.lemon.shade(0.06));
  }
  b.shape(Shapes.rrect(Rect.fromCenter(center: c + Offset(-s * 0.15, -s * 0.75), width: s * 0.3, height: s * 0.18), 4), Palette.leaf.shade(0.2), lineWidth: 1.4);
}

void paintMango(Brush b, Offset c, double s) {
  final body = Shapes.blob([
    c + Offset(-s * 0.1, -s * 0.8),
    c + Offset(s * 0.6, -s * 0.5),
    c + Offset(s * 0.75, s * 0.2),
    c + Offset(s * 0.3, s * 0.75),
    c + Offset(-s * 0.4, s * 0.6),
    c + Offset(-s * 0.7, 0),
  ]);
  b.shape(body, const Color(0xFFF2B455));
  b.glaze(Shapes.oval(c + Offset(s * 0.25, -s * 0.35), s * 0.8, s * 0.6), Palette.apple, opacity: 0.35, blur: 8);
  b.shape(Shapes.leaf(c + Offset(-s * 0.1, -s * 0.78), c + Offset(-s * 0.6, -s * 1.0), s * 0.25), Palette.leaf, lineWidth: 1.4, blotches: 0);
}

void paintStrawberry(Brush b, Offset c, double s) {
  final body = Shapes.blob([
    c + Offset(-s * 0.7, -s * 0.4),
    c + Offset(0, -s * 0.55),
    c + Offset(s * 0.7, -s * 0.4),
    c + Offset(s * 0.5, s * 0.3),
    c + Offset(0, s * 0.85),
    c + Offset(-s * 0.5, s * 0.3),
  ]);
  b.shape(body, const Color(0xFFE0606A));
  for (var r = 0; r < 4; r++) {
    for (var k = -2; k <= 2; k++) {
      final p = c + Offset(k * s * 0.2 + (r.isOdd ? s * 0.1 : 0), -s * 0.2 + r * s * 0.22);
      if ((p.dx - c.dx).abs() > s * (0.55 - r * 0.12)) continue;
      b.dot(p, s * 0.035, Palette.lemon, opacity: 0.9);
    }
  }
  b.shape(Shapes.star(c + Offset(0, -s * 0.48), s * 0.4, s * 0.15, points: 6), Palette.leaf, lineWidth: 1.4, blotches: 0, bloom: false);
}

void paintGrapes(Brush b, Offset c, double s) {
  const rows = [3, 3, 2, 1];
  for (var r = 0; r < rows.length; r++) {
    for (var k = 0; k < rows[r]; k++) {
      final x = (k - (rows[r] - 1) / 2) * s * 0.42;
      b.shape(Shapes.circle(c + Offset(x, -s * 0.35 + r * s * 0.36), s * 0.24), Palette.plum, lineWidth: 1.5, blotches: 0);
    }
  }
  b.line(c + Offset(0, -s * 0.55), c + Offset(s * 0.05, -s * 0.85), Palette.woodDark, width: 3);
  b.shape(Shapes.leaf(c + Offset(s * 0.05, -s * 0.75), c + Offset(s * 0.65, -s * 0.85), s * 0.38), Palette.leaf, lineWidth: 1.4, blotches: 0);
}

void paintWatermelon(Brush b, Offset c, double s) {
  final body = Shapes.oval(c, s * 1.9, s * 1.4);
  b.shape(body, const Color(0xFF7DB36A));
  b.canvas.save();
  b.canvas.clipPath(body);
  for (var i = -3; i <= 3; i++) {
    b.stroke(Shapes.curve([c + Offset(i * s * 0.28, -s * 0.7), c + Offset(i * s * 0.36, 0), c + Offset(i * s * 0.28, s * 0.7)]), Palette.foliageDark, width: s * 0.09, alpha: 0.5);
  }
  b.canvas.restore();
  b.line(c + Offset(s * 0.85, -s * 0.2), c + Offset(s * 1.05, -s * 0.4), Palette.woodDark, width: 3);
}

// --------------------------------------------------------------- flowers --

void paintFlowerHead(Brush b, Offset c, double s, String flowerId) {
  switch (flowerId) {
    case 'tulip':
      b.shape(Shapes.blob([
        c + Offset(-s * 0.55, -s * 0.5),
        c + Offset(-s * 0.2, -s * 0.15),
        c + Offset(0, -s * 0.6),
        c + Offset(s * 0.2, -s * 0.15),
        c + Offset(s * 0.55, -s * 0.5),
        c + Offset(s * 0.45, s * 0.3),
        c + Offset(0, s * 0.5),
        c + Offset(-s * 0.45, s * 0.3),
      ]), const Color(0xFFE9798A));
    case 'rose':
      b.shape(Shapes.circle(c, s * 0.55), const Color(0xFFD95F6E));
      b.stroke(Shapes.curve([c + Offset(-s * 0.3, 0), c + Offset(0, -s * 0.3), c + Offset(s * 0.28, 0), c + Offset(0, s * 0.25), c + Offset(-s * 0.12, 0), c + Offset(0, -s * 0.1)]), const Color(0xFFD95F6E).pencil, width: 1.8, alpha: 0.8);
    case 'daisy':
      for (var i = 0; i < 12; i++) {
        final a = i / 12 * math.pi * 2;
        b.shape(Shapes.leaf(c, c + Offset(math.cos(a), math.sin(a)) * s * 0.75, s * 0.22), Palette.cream, lineWidth: 1.2, blotches: 0, bloom: false);
      }
      b.shape(Shapes.circle(c, s * 0.22), Palette.sunflower, lineWidth: 1.4, blotches: 0);
    case 'lavender':
      for (var i = 0; i < 7; i++) {
        b.shape(Shapes.oval(c + Offset((i.isEven ? -1 : 1) * s * 0.08, s * 0.45 - i * s * 0.16), s * 0.26, s * 0.2), Palette.lavender.shade(0.1 * (i % 2)), lineWidth: 1.1, blotches: 0, bloom: false, wobble: 0.6);
      }
    case 'poppy':
      for (var i = 0; i < 4; i++) {
        final a = i / 4 * math.pi * 2 + 0.4;
        b.shape(Shapes.circle(c + Offset(math.cos(a), math.sin(a)) * s * 0.3, s * 0.38), const Color(0xFFE5654F));
      }
      b.shape(Shapes.circle(c, s * 0.15), Palette.charcoal, lineWidth: 1.2, blotches: 0);
    default:
      paintSunflowerHead(b, c, s);
  }
}

const flowerColors = <String, Color>{
  'tulip': Color(0xFFE9798A),
  'rose': Color(0xFFD95F6E),
  'daisy': Palette.cream,
  'lavender': Palette.lavender,
  'poppy': Color(0xFFE5654F),
};

final Map<String, ItemPainter> cropItemPainters = {
  'carrot': paintCarrot,
  'tomato': paintTomato,
  'potato': paintPotato,
  'radish': paintRadish,
  'cabbage': paintCabbage,
  'corn': paintCorn,
  'onion': paintOnion,
  'spinach': paintSpinach,
  'cucumber': paintCucumber,
  'pumpkin': paintPumpkin,
  'wheat': paintWheatBundle,
  'sunflower': paintSunflowerSeeds,
};

final Map<String, ItemPainter> fruitItemPainters = {
  'apple': paintApple,
  'orange': paintOrange,
  'banana': paintBanana,
  'mango': paintMango,
  'strawberry': paintStrawberry,
  'grapes': paintGrapes,
  'watermelon': paintWatermelon,
  'lemon': paintLemon,
};

/// Seed packet with a picture window showing the grown item.
void paintPacket(Brush b, Size s, ItemPainter item, {Color band = Palette.barn}) {
  final r = Rect.fromLTWH(12, 14, s.width - 24, s.height - 26);
  b.shadow(Rect.fromCenter(center: Offset(s.width / 2, s.height - 10), width: s.width * 0.8, height: 16));
  b.shape(Shapes.rrect(r, 10), Palette.cream.shade(0.04));
  b.shape(Shapes.rrect(Rect.fromLTWH(r.left, r.top, r.width, 26), 8), band.tint(0.2), lineWidth: 1.6);
  for (var x = r.left + 8; x < r.right - 6; x += 14) {
    b.line(Offset(x, r.top + 4), Offset(x + 7, r.top + 20), Palette.cream, width: 1.6);
  }
  final win = Rect.fromLTWH(r.left + 12, r.top + 36, r.width - 24, r.height - 60);
  b.shape(Shapes.rrect(win, 12), Palette.sky.tint(0.35), lineWidth: 1.6, blotches: 0);
  b.shape(Shapes.rrect(Rect.fromLTWH(win.left, win.bottom - 26, win.width, 26), 10), Palette.grass, outline: false, blotches: 0);
  item(b, win.center + const Offset(0, 2), win.shortestSide * 0.36);
  for (var i = 0; i < 3; i++) {
    paintSeed(b, Offset(r.center.dx + (i - 1) * 22, r.bottom - 12), 9);
  }
}
