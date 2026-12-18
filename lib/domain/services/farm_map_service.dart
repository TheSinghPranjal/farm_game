import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Badge shown over a map location ("something to do here").
enum MapBadge { none, readyCrop, thirstyPlant, fruit, bloom, hungryAnimal, product, honey, workshop, customer }

/// Map availability, visits, settings and profile.
class FarmMapService {
  FarmMapService(this._f);
  final FarmServices _f;

  bool isUnlocked(FarmState s, String locationId) => s.isUnlocked(UnlockKind.location, locationId);

  /// Location ids in map order with their unlocked flag.
  List<({String id, bool unlocked})> locations(FarmState s) => [
        for (final l in _f.catalog.locations.values) (id: l.id, unlocked: isUnlocked(s, l.id)),
      ];

  MapBadge badge(FarmState s, String locationId) {
    if (!isUnlocked(s, locationId)) return MapBadge.none;
    switch (locationId) {
      case 'vegetable_field':
        if (s.cropPlots.values.any((p) => p.stage == PlotStage.ready)) return MapBadge.readyCrop;
      case 'orchard':
        if (s.orchard.values.any((p) => p.stage == TreeStage.fruiting && s.isUnlocked(UnlockKind.fruit, p.fruitId))) return MapBadge.fruit;
      case 'flower_garden':
        if (s.flowerBeds.values.any((b) => !b.isBeeBed && b.stage == FlowerStage.bloom)) return MapBadge.bloom;
      case 'barn':
        if (s.animals.values.any((a) => a.mood == AnimalMood.productReady)) return MapBadge.product;
        if (s.animals.values.any((a) => a.mood == AnimalMood.hungry && a.step == 0 && a.reps == 0)) return MapBadge.hungryAnimal;
      case 'pond_bees':
        if (s.hives.values.any((h) => h.ready)) return MapBadge.honey;
      case 'workshop':
        if (s.processing != null) return MapBadge.workshop;
      case 'market':
        if (s.orders.values.any((o) => o.isOpen && !o.delivery)) return MapBadge.customer;
      case 'tractor_field':
        if (s.fieldRows.values.any((r) => r.stage == RowStage.ready)) return MapBadge.readyCrop;
    }
    return MapBadge.none;
  }

  /// The active story mission's location (pulsing glow on the map).
  String? missionTarget(FarmState s) => _f.progression.active(s)?.location;

  ActionResult visit(FarmState s, String locationId) {
    if (!_f.catalog.locations.containsKey(locationId)) return _f.reject(s, Rejection.unknown);
    if (!isUnlocked(s, locationId)) return ActionResult.rejected(s, Rejection.locked);
    return ActionResult(s.copyWith(session: s.session.copyWith(lastLocation: locationId)), [FarmEvent(EventType.locationVisited, target: locationId)]);
  }

  ActionResult setMode(FarmState s, GameMode mode) {
    final needs = switch (mode) {
      GameMode.marketDay => 'mode:marketDay',
      GameMode.tractor => 'location:tractor_field',
      GameMode.animals => 'location:barn',
      _ => null,
    };
    if (needs != null && !s.unlocks.contains(needs)) return ActionResult.rejected(s, Rejection.locked);
    return ActionResult(s.copyWith(session: s.session.copyWith(mode: mode)));
  }

  ActionResult updateSettings(FarmState s, Settings settings) =>
      ActionResult(s.copyWith(settings: settings), const [FarmEvent(EventType.settingsChanged)]);

  ActionResult setLook(FarmState s, AvatarLook look) => ActionResult(s.copyWith(look: look), const [FarmEvent(EventType.avatarChanged)]);

  ActionResult setName(FarmState s, String? name) {
    final clean = name?.trim();
    return ActionResult(s.copyWith(playerName: (clean == null || clean.isEmpty) ? null : (clean.length > 16 ? clean.substring(0, 16) : clean)));
  }

  /// Marks a tutorial hint as seen.
  ActionResult markTutorial(FarmState s, String flag) =>
      s.tutorial.contains(flag) ? ActionResult.rejected(s, Rejection.alreadyDone) : ActionResult(s.copyWith(tutorial: {...s.tutorial, flag}));
}
