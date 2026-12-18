// Renders contact sheets of every painted asset family to build/art_gallery/
// for visual review, and checks every asset rasterises without errors.
//
//   flutter test test/art/art_gallery_test.dart
//   ART_FAMILY=crop flutter test test/art/art_gallery_test.dart   (one family)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:farm_game/core/art/art_asset.dart';
import 'package:farm_game/core/art/art_registry.dart';
import 'package:farm_game/core/art/paper_texture.dart';
import 'package:farm_game/core/art/raster_cache.dart';
import 'package:farm_game/core/constants/palette.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _writeSheet(String name, List<ArtAsset> assets, {double cell = 220}) async {
  const cols = 8;
  final rows = (assets.length / cols).ceil();
  final w = cols * cell, h = rows * cell;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(ui.Rect.fromLTWH(0, 0, w, h), ui.Paint()..color = Palette.paper);
  for (var i = 0; i < assets.length; i++) {
    final a = assets[i];
    final cellRect = ui.Rect.fromLTWH((i % cols) * cell, (i ~/ cols) * cell, cell, cell).deflate(8);
    final scale = math.min(cellRect.width / a.size.width, cellRect.height / a.size.height);
    final img = ArtRasterCache.rasterize(a, scale);
    final dst = ui.Rect.fromCenter(
      center: cellRect.center,
      width: a.size.width * scale,
      height: a.size.height * scale,
    );
    canvas.drawRect(cellRect, ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..color = const ui.Color(0x22000000));
    canvas.drawImageRect(img, ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst, ui.Paint());
    img.dispose();
  }
  PaperTexture.paintOver(canvas, ui.Rect.fromLTWH(0, 0, w, h));
  final picture = recorder.endRecording();
  final image = await picture.toImage(w.round(), h.round());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final dir = Directory('build/art_gallery')..createSync(recursive: true);
  File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('render art gallery', () async {
    await PaperTexture.load();
    final only = Platform.environment['ART_FAMILY'];
    final match = Platform.environment['ART_MATCH'];
    final reg = ArtRegistry.instance;
    final families = <String, List<ArtAsset>>{};
    for (final a in reg.assets) {
      families.putIfAbsent(a.family, () => []).add(a);
    }
    for (final entry in families.entries) {
      if (only != null && entry.key != only) continue;
      final list = match == null ? entry.value : entry.value.where((a) => RegExp(match).hasMatch(a.id)).toList();
      if (list.isEmpty) continue;
      // Large sheets are split in chunks of 64 for readability.
      for (var start = 0; start < list.length; start += 64) {
        final chunk = list.sublist(start, math.min(list.length, start + 64));
        final cell = chunk.first.size.longestSide > 900 ? 480.0 : 220.0;
        await _writeSheet('${entry.key}_${start ~/ 64}', chunk, cell: cell);
      }
    }
    expect(reg.assets, isNotEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
