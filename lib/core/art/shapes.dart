import 'dart:math' as math;
import 'dart:ui';

/// Path builders for the rounded cartoon vocabulary shared by every asset.
abstract final class Shapes {
  static Path oval(Offset c, double w, double h) =>
      Path()..addOval(Rect.fromCenter(center: c, width: w, height: h));

  static Path circle(Offset c, double r) =>
      Path()..addOval(Rect.fromCircle(center: c, radius: r));

  static Path rrect(Rect r, double radius) =>
      Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)));

  static Path rect(Rect r) => Path()..addRect(r);

  /// Smooth closed blob through [points] (Catmull-Rom → cubic Bézier).
  static Path blob(List<Offset> points, {double tension = 1.0}) {
    final n = points.length;
    final p = Path()..moveTo(points[0].dx, points[0].dy);
    for (var i = 0; i < n; i++) {
      final p0 = points[(i - 1 + n) % n];
      final p1 = points[i];
      final p2 = points[(i + 1) % n];
      final p3 = points[(i + 2) % n];
      final c1 = p1 + (p2 - p0) * (tension / 6);
      final c2 = p2 - (p3 - p1) * (tension / 6);
      p.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return p..close();
  }

  /// Smooth open curve through points.
  static Path curve(List<Offset> points, {double tension = 1.0}) {
    final n = points.length;
    final p = Path()..moveTo(points[0].dx, points[0].dy);
    if (n == 2) return p..lineTo(points[1].dx, points[1].dy);
    for (var i = 0; i < n - 1; i++) {
      final p0 = points[math.max(0, i - 1)];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = points[math.min(n - 1, i + 2)];
      final c1 = p1 + (p2 - p0) * (tension / 6);
      final c2 = p2 - (p3 - p1) * (tension / 6);
      p.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return p;
  }

  /// Round blob with radial bumps (clouds, wool, bushes, tree crowns).
  static Path puffy(Offset c, double rx, double ry,
      {int bumps = 9, double bumpiness = 0.14, double phase = 0}) {
    final pts = <Offset>[];
    final steps = bumps * 4;
    for (var i = 0; i < steps; i++) {
      final a = phase + i / steps * math.pi * 2;
      final bump = 1 + bumpiness * math.pow(math.sin(a * bumps / 2).abs(), 0.6);
      pts.add(c + Offset(math.cos(a) * rx * bump, math.sin(a) * ry * bump));
    }
    return blob(pts);
  }

  /// Pointed leaf from [base] toward [tip], [width] at its widest.
  static Path leaf(Offset base, Offset tip, double width, {double bend = 0}) {
    final d = tip - base;
    final len = d.distance;
    final dir = d / len;
    final perp = Offset(-dir.dy, dir.dx);
    final mid = base + d * 0.45 + perp * (bend * len);
    final l = mid + perp * (width / 2);
    final r = mid - perp * (width / 2);
    return Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(l.dx, l.dy, tip.dx, tip.dy)
      ..quadraticBezierTo(r.dx, r.dy, base.dx, base.dy)
      ..close();
  }

  /// Teardrop / water drop pointing up.
  static Path drop(Offset c, double r) {
    return Path()
      ..moveTo(c.dx, c.dy - r * 1.7)
      ..cubicTo(c.dx + r * 0.4, c.dy - r * 1.0, c.dx + r, c.dy - r * 0.4,
          c.dx + r, c.dy + r * 0.2)
      ..arcToPoint(Offset(c.dx - r, c.dy + r * 0.2),
          radius: Radius.circular(r), clockwise: true)
      ..cubicTo(c.dx - r, c.dy - r * 0.4, c.dx - r * 0.4, c.dy - r * 1.0,
          c.dx, c.dy - r * 1.7)
      ..close();
  }

  static Path heart(Offset c, double s) {
    return Path()
      ..moveTo(c.dx, c.dy + s * 0.9)
      ..cubicTo(c.dx - s * 1.3, c.dy + s * 0.1, c.dx - s * 0.9, c.dy - s * 1.0,
          c.dx, c.dy - s * 0.35)
      ..cubicTo(c.dx + s * 0.9, c.dy - s * 1.0, c.dx + s * 1.3, c.dy + s * 0.1,
          c.dx, c.dy + s * 0.9)
      ..close();
  }

  /// Rounded star (stars, sparkles, calyx).
  static Path star(Offset c, double outer, double inner,
      {int points = 5, double rotation = -math.pi / 2}) {
    final pts = <Offset>[];
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outer : inner;
      final a = rotation + i * math.pi / points;
      pts.add(c + Offset(math.cos(a) * r, math.sin(a) * r));
    }
    return blob(pts, tension: 0.35);
  }

  static Path polygon(List<Offset> pts) => Path()..addPolygon(pts, true);

  /// Ring segment used for wheels and hoses.
  static Path ring(Offset c, double outer, double inner) => Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Rect.fromCircle(center: c, radius: outer))
    ..addOval(Rect.fromCircle(center: c, radius: inner));

  /// Rounded triangle (roofs, cheese wedge).
  static Path triangle(Offset a, Offset b, Offset c) =>
      blob([a, b, c], tension: 0.15);
}
