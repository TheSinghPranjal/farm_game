import 'dart:math' as math;
import 'dart:ui';

import '../constants/palette.dart';
import '../utilities/noise.dart';

/// Returns a hand-drawn version of [src]: every contour is resampled and its
/// points displaced along the normal by smooth seeded noise. Closed contours
/// are made seamless by blending the noise across the start/end point.
Path wobblePath(
  Path src, {
  required int seed,
  double amplitude = 2.0,
  double wavelength = 26,
  double step = 4,
}) {
  if (amplitude <= 0) return src;
  final noise = Noise(seed);
  final out = Path();
  var contour = 0;
  for (final m in src.computeMetrics()) {
    contour++;
    final len = m.length;
    if (len < 1) continue;
    final n = math.max(4, (len / step).ceil());
    final phase = contour * 17.3;
    for (var i = 0; i <= n; i++) {
      if (m.isClosed && i == n) break;
      final d = len * i / n;
      final tan = m.getTangentForOffset(d);
      if (tan == null) continue;
      final normal = Offset(-tan.vector.dy, tan.vector.dx);
      double off;
      if (m.isClosed) {
        final t = d / len;
        off = noise.at(d / wavelength + phase) * (1 - t) +
            noise.at((d - len) / wavelength + phase) * t;
      } else {
        // Open strokes taper the wobble at their ends.
        final edge = math.min(1.0, math.min(d, len - d) / 10);
        off = noise.at(d / wavelength + phase) * edge;
      }
      final p = tan.position + normal * (off * amplitude);
      if (i == 0) {
        out.moveTo(p.dx, p.dy);
      } else {
        out.lineTo(p.dx, p.dy);
      }
    }
    if (m.isClosed) out.close();
  }
  return out;
}

/// The "Storybook Brush": watercolor washes, coloured-pencil outlines and
/// soft shadows. Every call advances an internal counter so each shape gets
/// its own deterministic seed while the whole asset stays reproducible.
class Brush {
  Brush(this.canvas, {int seed = 1}) : _seed = seed * 7919;

  final Canvas canvas;
  int _seed;
  int get _next => _seed += 101;

  /// Global line weight multiplier (assets drawn very small can thin lines).
  double lineScale = 1.0;

  /// Watercolor-filled shape with an optional pencil outline.
  void shape(
    Path path,
    Color fill, {
    Color? line,
    double lineWidth = 2.2,
    double wobble = 1.6,
    bool outline = true,
    bool bloom = true,
    double blotches = 1.0,
    Offset light = const Offset(-0.35, -0.45),
  }) {
    wash(path, fill,
        wobble: wobble, bloom: bloom, blotches: blotches, light: light);
    if (outline) {
      pencil(path, line ?? fill.pencil, width: lineWidth);
    }
  }

  /// Watercolor wash: an opaque light base, two translucent pigment passes
  /// that drift apart at the edges, a darker pigment rim, inner blotches and a
  /// sunlight bloom from the top-left.
  void wash(
    Path path,
    Color color, {
    double wobble = 1.6,
    bool bloom = true,
    double blotches = 1.0,
    Offset light = const Offset(-0.35, -0.45),
  }) {
    final base = wobblePath(path, seed: _next, amplitude: wobble * 0.6);
    final bounds = path.getBounds();
    if (bounds.isEmpty) return;
    canvas.drawPath(base, Paint()..color = color.tint(0.18));

    final passA = wobblePath(path, seed: _next, amplitude: wobble);
    final passB = wobblePath(path, seed: _next, amplitude: wobble * 1.2);
    canvas.drawPath(passA, Paint()..color = color.op(0.55));
    canvas.drawPath(passB, Paint()..color = color.op(0.45));

    final minSide = math.min(bounds.width, bounds.height);
    canvas.save();
    canvas.clipPath(base);
    // Pigment pooling at the edges.
    canvas.drawPath(
      passA,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, minSide * 0.06)
        ..color = color.shade(0.25).op(0.38)
        ..maskFilter =
            MaskFilter.blur(BlurStyle.normal, math.max(1.2, minSide * 0.02)),
    );
    // Soft irregular blotches of deeper pigment.
    if (blotches > 0 && minSide > 18) {
      final rnd = SeededRandom(_next);
      final count = (3 * blotches).round();
      for (var i = 0; i < count; i++) {
        final c = Offset(
          bounds.left + bounds.width * rnd.range(0.15, 0.85),
          bounds.top + bounds.height * rnd.range(0.2, 0.9),
        );
        final r = minSide * rnd.range(0.12, 0.28);
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..color = color.shade(0.14).op(0.22)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.6),
        );
      }
    }
    if (bloom) {
      final center = bounds.center;
      final lightPos = Offset(
        center.dx + light.dx * bounds.width,
        center.dy + light.dy * bounds.height,
      );
      final radius = math.max(bounds.width, bounds.height) * 0.75;
      canvas.drawRect(
        bounds.inflate(4),
        Paint()
          ..shader = Gradient.radial(lightPos, radius, [
            Palette.cream.op(0.42),
            Palette.cream.op(0.0),
          ]),
      );
      final shadePos = Offset(
        center.dx - light.dx * bounds.width * 1.1,
        center.dy - light.dy * bounds.height * 1.1,
      );
      canvas.drawRect(
        bounds.inflate(4),
        Paint()
          ..shader = Gradient.radial(shadePos, radius * 0.9, [
            color.shade(0.3).op(0.28),
            color.shade(0.3).op(0.0),
          ]),
      );
    }
    canvas.restore();
  }

  /// Coloured-pencil outline: two independent jittered strokes.
  void pencil(Path path, Color color, {double width = 2.2, double alpha = 1}) {
    final w = width * lineScale;
    final a = wobblePath(path, seed: _next, amplitude: 1.0, wavelength: 18);
    final b = wobblePath(path, seed: _next, amplitude: 1.4, wavelength: 14);
    canvas.drawPath(
      a,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.op(0.82 * alpha),
    );
    canvas.drawPath(
      b,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.55
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.op(0.45 * alpha),
    );
  }

  /// A single pencil stroke along an open path (details, veins, stitches).
  void stroke(Path path, Color color, {double width = 2.0, double alpha = 1}) {
    final p = wobblePath(path, seed: _next, amplitude: 0.8, wavelength: 16);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * lineScale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.op(0.85 * alpha),
    );
  }

  void line(Offset a, Offset b, Color color, {double width = 2.0}) =>
      stroke(Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy), color, width: width);

  /// Soft contact shadow on the ground.
  void shadow(Rect oval, {double opacity = 0.2}) {
    canvas.drawOval(
      oval,
      Paint()
        ..color = Palette.foliageDark.op(opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, oval.height * 0.35),
    );
  }

  /// Rosy cheek blush.
  void blush(Offset c, double r) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Palette.blush.op(0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.5),
    );
  }

  /// Simple flat soft dot (eyes, seeds, speckles) without wash passes.
  void dot(Offset c, double r, Color color, {double opacity = 1}) {
    canvas.drawCircle(c, r, Paint()..color = color.op(opacity));
  }

  /// Cartoon eye: dark oval with a white highlight.
  void eye(Offset c, double r, {double squash = 1.15}) {
    canvas.drawOval(
      Rect.fromCenter(center: c, width: r * 2, height: r * 2 * squash),
      Paint()..color = Palette.ink,
    );
    canvas.drawCircle(
      c + Offset(-r * 0.32, -r * 0.4),
      r * 0.36,
      Paint()..color = Palette.cream,
    );
  }

  /// Closed happy eye (upward arc).
  void happyEye(Offset c, double r) {
    stroke(
      Path()
        ..moveTo(c.dx - r, c.dy + r * 0.3)
        ..quadraticBezierTo(c.dx, c.dy - r * 0.9, c.dx + r, c.dy + r * 0.3),
      Palette.ink,
      width: math.max(2.0, r * 0.45),
    );
  }

  /// Closed sleepy eye (downward arc).
  void closedEye(Offset c, double r) {
    stroke(
      Path()
        ..moveTo(c.dx - r, c.dy - r * 0.1)
        ..quadraticBezierTo(c.dx, c.dy + r * 0.7, c.dx + r, c.dy - r * 0.1),
      Palette.ink,
      width: math.max(2.0, r * 0.4),
    );
  }

  /// Small smile.
  void smile(Offset c, double w, {double depth = 0.45, Color? color}) {
    stroke(
      Path()
        ..moveTo(c.dx - w / 2, c.dy)
        ..quadraticBezierTo(c.dx, c.dy + w * depth, c.dx + w / 2, c.dy),
      color ?? Palette.ink,
      width: math.max(1.8, w * 0.12),
    );
  }

  /// Translucent glaze over a region (used for wet soil, shading, tints).
  void glaze(Path path, Color color, {double opacity = 0.3, double blur = 0}) {
    canvas.drawPath(
      wobblePath(path, seed: _next, amplitude: 1.5),
      Paint()
        ..color = color.op(opacity)
        ..maskFilter =
            blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null,
    );
  }

  /// Coloured-pencil hatching clipped to [clip].
  void hatch(Path clip, Color color,
      {double spacing = 7, double angle = -0.8, double opacity = 0.25}) {
    final b = clip.getBounds();
    canvas.save();
    canvas.clipPath(clip);
    final diag = b.longestSide * 1.5;
    final dir = Offset(math.cos(angle), math.sin(angle));
    final perp = Offset(-dir.dy, dir.dx);
    for (var t = -diag; t < diag; t += spacing) {
      final c = b.center + perp * t;
      stroke(
        Path()
          ..moveTo((c - dir * diag).dx, (c - dir * diag).dy)
          ..lineTo((c + dir * diag).dx, (c + dir * diag).dy),
        color,
        width: 1.2,
        alpha: opacity,
      );
    }
    canvas.restore();
  }
}
