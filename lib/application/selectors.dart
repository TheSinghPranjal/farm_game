import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/catalog/definitions.dart';
import '../domain/services/farm_map_service.dart';
import '../domain/state/farm_state.dart';
import 'farm_game_controller.dart';

/// Granular slices so widgets rebuild only for what they show.
final plotProvider = Provider.family<CropPlot?, String>((ref, id) => ref.watch(farmGameControllerProvider.select((s) => s.cropPlots[id])));
final fieldRowProvider = Provider.family<FieldRow?, String>((ref, id) => ref.watch(farmGameControllerProvider.select((s) => s.fieldRows[id])));
final orchardPlantProvider = Provider.family<OrchardPlant?, String>((ref, id) => ref.watch(farmGameControllerProvider.select((s) => s.orchard[id])));
final flowerBedProvider = Provider.family<FlowerBed?, String>((ref, id) => ref.watch(farmGameControllerProvider.select((s) => s.flowerBeds[id])));
final animalProvider = Provider.family<FarmAnimal?, String>((ref, id) => ref.watch(farmGameControllerProvider.select((s) => s.animals[id])));
final itemQuantityProvider = Provider.family<int, ItemId>((ref, id) => ref.watch(farmGameControllerProvider.select((s) => s.qty(id))));
final walletProvider = Provider<Wallet>((ref) => ref.watch(farmGameControllerProvider.select((s) => s.wallet)));
final settingsProvider = Provider<Settings>((ref) => ref.watch(farmGameControllerProvider.select((s) => s.settings)));
final missionProgressProvider = Provider<MissionProgress>((ref) => ref.watch(farmGameControllerProvider.select((s) => s.missions)));

final activeMissionProvider = Provider<FarmLevel?>((ref) {
  final active = ref.watch(farmGameControllerProvider.select((s) => s.missions.active));
  return active == null ? null : ref.watch(farmServicesProvider).catalog.levels[active];
});

final locationUnlockedProvider = Provider.family<bool, String>((ref, id) => ref.watch(farmGameControllerProvider.select((s) => s.isUnlocked(UnlockKind.location, id))));

final mapBadgeProvider = Provider.family<MapBadge, String>((ref, id) {
  final services = ref.watch(farmServicesProvider);
  return ref.watch(farmGameControllerProvider.select((s) => services.map.badge(s, id)));
});
