import '../catalog/game_catalog.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../state/farm_state.dart';
import 'animal_care_service.dart';
import 'crop_growth_service.dart';
import 'decoration_service.dart';
import 'farm_map_service.dart';
import 'flower_garden_service.dart';
import 'inventory_service.dart';
import 'market_order_service.dart';
import 'orchard_service.dart';
import 'processing_service.dart';
import 'progression_service.dart';
import 'reward_service.dart';
import 'unlock_service.dart';
import 'vehicle_service.dart';

/// A command against the services — how the controller and tests act.
typedef FarmCommand = ActionResult Function(FarmServices f, FarmState s);

/// Every domain service over one catalog. Services are stateless and reach
/// siblings through this bundle.
class FarmServices {
  FarmServices(this.catalog) {
    inventory = InventoryService(this);
    rewards = RewardService(this);
    unlocks = UnlockService(this);
    crops = CropGrowthService(this);
    orchard = OrchardService(this);
    flowers = FlowerGardenService(this);
    animals = AnimalCareService(this);
    processing = ProcessingService(this);
    vehicles = VehicleService(this);
    market = MarketOrderService(this);
    progression = ProgressionService(this);
    decor = DecorationService(this);
    map = FarmMapService(this);
  }

  final GameCatalog catalog;
  late final InventoryService inventory;
  late final RewardService rewards;
  late final UnlockService unlocks;
  late final CropGrowthService crops;
  late final OrchardService orchard;
  late final FlowerGardenService flowers;
  late final AnimalCareService animals;
  late final ProcessingService processing;
  late final VehicleService vehicles;
  late final MarketOrderService market;
  late final ProgressionService progression;
  late final DecorationService decor;
  late final FarmMapService map;

  /// A brand-new farm from `farm.json`.
  FarmState newGame() {
    final g = catalog.newGame;
    var s = FarmState(wallet: Wallet(coins: g.coins));
    s = unlocks.ensurePlots(s, vegetablePlots: g.vegetablePlots, fieldRows: g.fieldRows, flowerBeds: g.flowerBeds);
    for (final u in g.unlocks) {
      s = unlocks.apply(s, u).state;
    }
    return s;
  }

  /// Runs [command]; on success bumps the action counter and feeds the
  /// events through progression (follow-up queue, no recursive dispatch).
  ActionResult run(FarmState s, FarmCommand command) {
    final r = command(this, s);
    if (!r.ok) return r;
    var state = r.state.copyWith(actionCounter: r.state.actionCounter + 1);
    final all = [...r.events];
    var queue = r.events;
    for (var pass = 0; pass < 8; pass++) {
      final p = progression.onEvents(state, queue);
      state = p.state;
      if (p.events.isEmpty) break;
      all.addAll(p.events);
      queue = p.events;
    }
    return ActionResult(state, all);
  }

  /// Boot/resume: interrupted animations resolve forward, never backward
  /// (SAVE_GAME_SPECIFICATION.md §4.6). Idempotent.
  FarmState resolveInterrupted(FarmState s) {
    s = crops.resolveInterrupted(s);
    s = orchard.resolveInterrupted(s);
    s = flowers.resolveInterrupted(s);
    s = animals.resolveInterrupted(s);
    s = vehicles.resolveInterrupted(s);
    return s;
  }

  /// Convenience for services: a rejection that also asserts in debug when
  /// the cause is a programming error.
  ActionResult reject(FarmState s, Rejection r) {
    assert(r != Rejection.unknown, 'Unknown id passed to a farm service');
    return ActionResult.rejected(s, r);
  }

  static FarmEvent rejected(Rejection r) => FarmEvent(EventType.rejected, target: r.name);
}
