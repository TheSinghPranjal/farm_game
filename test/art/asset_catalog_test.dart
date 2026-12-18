import 'dart:io';

import 'package:farm_game/core/art/art_registry.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regenerates docs/ASSET_CATALOG.md from the registry and fails if the
/// committed copy is stale. Run with WRITE_CATALOG=1 to update it.
void main() {
  test('asset catalog is up to date', () {
    final reg = ArtRegistry.instance;
    final byFamily = <String, List<String>>{};
    for (final a in reg.assets) {
      byFamily.putIfAbsent(a.family, () => []).add('${a.id} (${a.size.width.round()}×${a.size.height.round()})');
    }
    final b = StringBuffer()
      ..writeln('# Asset Catalog')
      ..writeln()
      ..writeln('Generated from `ArtRegistry` by `test/art/asset_catalog_test.dart` — do not edit by hand.')
      ..writeln('Run `WRITE_CATALOG=1 flutter test test/art/asset_catalog_test.dart` after adding art.')
      ..writeln()
      ..writeln('Total: ${reg.ids.length} painted assets, ${reg.rigs.length} rigs.')
      ..writeln()
      ..writeln('| Family | Count |')
      ..writeln('|---|---|');
    final families = byFamily.keys.toList()..sort();
    for (final f in families) {
      b.writeln('| $f | ${byFamily[f]!.length} |');
    }
    b
      ..writeln()
      ..writeln('## Rigs')
      ..writeln();
    for (final r in reg.rigs) {
      b.writeln('- `${r.id}` — slots: ${r.parts.map((p) => p.name).join(', ')}');
    }
    for (final f in families) {
      b
        ..writeln()
        ..writeln('## $f')
        ..writeln();
      for (final line in byFamily[f]!..sort()) {
        b.writeln('- `$line`');
      }
    }
    final file = File('docs/ASSET_CATALOG.md');
    if (Platform.environment['WRITE_CATALOG'] == '1') file.writeAsStringSync(b.toString());
    expect(file.readAsStringSync(), b.toString(), reason: 'Catalog stale: rerun with WRITE_CATALOG=1');
  });
}
