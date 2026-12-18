import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../utilities/noise.dart';

/// Tileable paper-grain texture generated once at boot (ASSET_BIBLE.md §1)
/// and multiplied over scenes at low opacity.
class PaperTexture {
  PaperTexture._();

  static ui.Image? _image;
  static ui.Image? get image => _image;

  static const int size = 256;

  /// Grain values (0..255 grey) with fibres; tileable by wrapping the noise.
  static Uint8List pixels({int seed = 42}) {
    final noise = Noise(seed);
    final data = Uint8List(size * size * 4);
    const period = 16.0;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        // Tileable fbm: blend four wrapped samples.
        final fx = x / size, fy = y / size;
        double sample(double ox, double oy) =>
            noise.fbm((x + ox) / size * period, (y + oy) / size * period);
        final n = sample(0, 0) * (1 - fx) * (1 - fy) +
            sample(-size.toDouble(), 0) * fx * (1 - fy) +
            sample(0, -size.toDouble()) * (1 - fx) * fy +
            sample(-size.toDouble(), -size.toDouble()) * fx * fy;
        final speck = noise.hash2(x, y) > 0.985 ? -40 : 0;
        final v = (200 + (n - 0.5) * 110 + speck).clamp(0, 255).round();
        final i = (y * size + x) * 4;
        data[i] = v;
        data[i + 1] = v;
        data[i + 2] = (v - 6).clamp(0, 255);
        data[i + 3] = 255;
      }
    }
    return data;
  }

  static Future<ui.Image> load() async {
    if (_image != null) return _image!;
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels(),
      size,
      size,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    _image = await completer.future;
    return _image!;
  }

  /// Multiplies the paper grain over [rect].
  static void paintOver(Canvas canvas, Rect rect, {double opacity = 0.09}) {
    final img = _image;
    if (img == null) return;
    final paint = Paint()
      ..shader = ImageShader(
        img,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.identity().storage,
      )
      ..blendMode = BlendMode.multiply
      ..color = Color.fromRGBO(0, 0, 0, opacity);
    canvas.saveLayer(rect, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    canvas.drawRect(rect, paint..color = const Color(0xFF000000));
    canvas.restore();
  }
}

/// Overlay widget adding paper grain on top of its child.
class PaperGrain extends StatelessWidget {
  const PaperGrain({super.key, required this.child, this.opacity = 0.09});

  final Widget child;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(painter: _PaperPainter(opacity)),
          ),
        ),
      ],
    );
  }
}

class _PaperPainter extends CustomPainter {
  _PaperPainter(this.opacity);
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) =>
      PaperTexture.paintOver(canvas, Offset.zero & size, opacity: opacity);

  @override
  bool shouldRepaint(_PaperPainter old) => old.opacity != opacity;
}
