import 'package:path_provider/path_provider.dart';

import '../domain/services/farm_services.dart';
import '../domain/state/farm_state.dart';
import '../infrastructure/catalog/catalog_loader.dart';
import '../infrastructure/save/save_game_manager.dart';
import '../infrastructure/save/save_store.dart';

/// Everything the game needs before the first frame of gameplay.
class BootData {
  const BootData({required this.services, required this.saves, required this.initial, required this.source});

  final FarmServices services;
  final SaveGameManager saves;
  final FarmState initial;
  final LoadSource source;
}

/// Boot: load catalog → open storage → load save (or backup, or new game)
/// → migrate → sanitise → resolve interrupted sessions (ARCHITECTURE.md §11).
Future<BootData> bootGame({CatalogLoader loader = const CatalogLoader(), SaveStore? store, void Function(String)? log}) async {
  final catalog = await loader.load();
  final services = FarmServices(catalog);
  final s = store ?? await HiveSaveStore.open((await getApplicationSupportDirectory()).path);
  final saves = SaveGameManager(s, log: log);
  final loaded = saves.load(services);
  return BootData(services: services, saves: saves, initial: loaded.state, source: loaded.source);
}
