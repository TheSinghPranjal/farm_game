import 'package:farm_game/core/art/art_registry.dart';
import 'package:farm_game/core/art/raster_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final reg = ArtRegistry.instance;

  test('asset ids are well formed', () {
    final ids = reg.ids.toList();
    for (final id in ids) {
      expect(RegExp(r'^[a-z0-9_]+(/[a-z0-9_@#]+)+$').hasMatch(id), isTrue, reason: id);
    }
  });

  test('every rig part variant is a registered asset', () {
    expect(reg.rigs, isNotEmpty);
    for (final rig in reg.rigs) {
      for (final part in rig.parts) {
        expect(part.variants.containsKey('default'), isTrue, reason: '${rig.id}/${part.name}');
        for (final assetId in part.variants.values) {
          expect(reg.has(assetId), isTrue, reason: '${rig.id}/${part.name} → $assetId');
        }
      }
    }
  });

  testWidgets('every asset rasterises at a small scale', (tester) async {
    for (final id in reg.ids) {
      final img = ArtRasterCache.rasterize(reg.asset(id), 0.1);
      expect(img.width, greaterThan(0), reason: id);
      img.dispose();
    }
  });

  test('ids referenced by gameplay exist', () {
    const required = [
      'crop/carrot/mature', 'fruit/apple/plant_fruiting', 'flower/tulip/bloom', 'product/milk',
      'animal/cow/idle', 'character/farmer/idle', 'vehicle/small_tractor/idle',
      'building/farmhouse_old', 'decoration/golden_tractor', 'prop/workshop/oven_glowing',
      'prop/market/speech_bubble', 'icon/home', 'ui/button_round', 'particle/sparkle',
      'bg/home_panorama', 'bg/map_ground',
    ];
    for (final id in required) {
      expect(reg.has(id), isTrue, reason: id);
    }
  });
}
