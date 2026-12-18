import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/catalog/game_catalog.dart';

/// Loads the catalog and level files from the asset bundle.
class CatalogLoader {
  const CatalogLoader([this.bundle]);

  final AssetBundle? bundle;

  static const catalogDir = 'assets/data/catalog';
  static const levelsDir = 'assets/data/levels/';

  Future<GameCatalog> load() async {
    final b = bundle ?? rootBundle;
    final sources = {
      for (final name in GameCatalog.sections) name: await b.loadString('$catalogDir/$name.json'),
    };
    final manifest = await AssetManifest.loadFromAssetBundle(b);
    final levelFiles = manifest.listAssets().where((a) => a.startsWith(levelsDir) && a.endsWith('.json')).toList()..sort();
    final levels = [for (final f in levelFiles) await b.loadString(f)];
    final catalog = GameCatalog.fromSources(sources, levelSources: levels);
    if (kDebugMode) {
      final issues = catalog.validate();
      assert(issues.isEmpty, 'Catalog problems:\n${issues.join('\n')}');
    }
    return catalog;
  }
}
