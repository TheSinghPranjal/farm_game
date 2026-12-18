import 'package:farm_game/core/art/art_registry.dart';
import 'package:farm_game/domain/catalog/definitions.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final c = loadCatalog();

  test('catalog references are consistent', () {
    expect(c.validate(), isEmpty);
  });

  test('catalog has the designed content counts', () {
    expect(c.crops.length, 12);
    expect(c.fruits.length, 8);
    expect(c.flowers.length, 5);
    expect(c.animals.length, 8);
    expect(c.recipes.length, 10);
    expect(c.vehicles.length, 4);
    expect(c.locations.length, 9);
    expect(c.upgrades.length, 18);
    expect(c.decorations.length, 24);
    expect(c.slots.length, 24);
  });

  test('every item has painted art', () {
    for (final i in c.items.values) {
      expect(ArtRegistry.instance.has(i.assetId), isTrue, reason: '${i.id} → ${i.assetId}');
    }
  });

  test('every decoration has painted art', () {
    for (final d in c.decorations.keys) {
      expect(ArtRegistry.instance.has('decoration/$d'), isTrue, reason: d);
    }
  });

  test('order line matching: ids, colours, categories, sizes', () {
    expect(c.matches('carrot', 'carrot'), isTrue);
    expect(c.matches('carrot', 'apple'), isFalse);
    expect(c.matches('colour:red', 'tomato'), isTrue);
    expect(c.matches('colour:red', 'apple'), isTrue);
    expect(c.matches('colour:red', 'carrot'), isFalse);
    expect(c.matches('category:fruit', 'banana'), isTrue);
    expect(c.matches('category:veg', 'potato'), isTrue);
    expect(c.matches('size:big', 'pumpkin'), isTrue);
    expect(c.matches('size:big', 'radish'), isFalse);
    expect(c.matches('carrot', 'not_an_item'), isFalse);
  });

  test('recipes produce items and use 2–4 steps', () {
    for (final r in c.recipes.values) {
      expect(c.items[r.output]?.category, ItemCategory.processed, reason: r.id);
      expect(r.steps.length, inInclusiveRange(2, 4));
    }
  });
}
