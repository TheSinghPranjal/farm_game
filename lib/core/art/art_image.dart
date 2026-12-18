import 'package:flutter/widgets.dart';

import 'art_registry.dart';
import 'raster_cache.dart';

/// Displays a painted asset by id, rasterised and cached at the right
/// resolution for the device. The asset keeps its aspect ratio inside the
/// given box (contain), aligned to [alignment].
class ArtImage extends StatelessWidget {
  const ArtImage(
    this.assetId, {
    super.key,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.opacity = 1.0,
    this.flipX = false,
  });

  final String assetId;
  final double? width;
  final double? height;
  final Alignment alignment;
  final double opacity;
  final bool flipX;

  @override
  Widget build(BuildContext context) {
    final asset = ArtRegistry.instance.asset(assetId);
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final aspect = asset.size.width / asset.size.height;
    double? w = width, h = height;
    if (w == null && h != null) w = h * aspect;
    if (h == null && w != null) h = w / aspect;
    return RepaintBoundary(
      child: SizedBox(
        width: w,
        height: h,
        child: CustomPaint(
          painter: _ArtImagePainter(assetId, dpr, alignment, opacity, flipX),
        ),
      ),
    );
  }
}

class _ArtImagePainter extends CustomPainter {
  _ArtImagePainter(this.id, this.dpr, this.alignment, this.opacity, this.flipX);

  final String id;
  final double dpr;
  final Alignment alignment;
  final double opacity;
  final bool flipX;

  @override
  void paint(Canvas canvas, Size size) {
    final asset = ArtRegistry.instance.asset(id);
    final fit = applyBoxFit(BoxFit.contain, asset.size, size).destination;
    if (fit.isEmpty) return;
    final scale = fit.width / asset.size.width * dpr;
    final img = ArtRasterCache.instance.image(asset, scale);
    final dst = alignment.inscribe(fit, Offset.zero & size);
    final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(0, 0, 0, opacity);
    if (flipX) {
      canvas.save();
      canvas.translate(dst.center.dx, 0);
      canvas.scale(-1, 1);
      canvas.translate(-dst.center.dx, 0);
    }
    canvas.drawImageRect(img, src, dst, paint);
    if (flipX) canvas.restore();
  }

  @override
  bool shouldRepaint(_ArtImagePainter old) =>
      old.id != id ||
      old.dpr != dpr ||
      old.alignment != alignment ||
      old.opacity != opacity ||
      old.flipX != flipX;
}
