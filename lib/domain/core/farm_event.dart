/// Every gameplay event. Missions, rewards, audio, haptics and animations
/// react to these (ARCHITECTURE.md §3).
enum EventType {
  // crops
  soilPrepared, soilRubbed, seedPlanted, plotWatered, cropGrew, weedAppeared, weedRemoved, cropReady, cropHarvested, plotCleared,
  // orchard
  treeWatered, dryLeafRemoved, treeBlossomed, fruitRipened, fruitPicked, treeReset,
  // flowers
  flowerPlanted, flowerWatered, flowerGrew, flowerBloomed, bloomCut, bouquetCollected,
  // animals
  careRep, animalFed, careAction, productReady, productCollected, cycleCompleted, shelterCleaned,
  fishFeedScooped, fishFed, hiveTicked, hiveFilled, honeyCollected,
  // inventory
  itemsAdded, itemsRemoved, itemDiscovered,
  // processing
  processingStarted, processingRep, processingStepDone, productMade, processingCancelled,
  // vehicles
  vehicleSelected, attachmentFitted, taskStarted, vehicleProgress, rowCompleted, rowGrew, cargoLoaded,
  trailerUnloaded, deliveryArrived, sessionEnded,
  // market
  orderCreated, basketItemAccepted, basketItemRemoved, itemSorted, orderFilled, orderLoaded,
  orderDelivered, orderCompleted, orderAbandoned, giftCrate,
  // progression & rewards
  missionStarted, objectiveProgressed, missionCompleted, contentUnlocked, locationUnlocked,
  rewardGranted, stickerEarned, grandpaHelped,
  // farm
  upgradeBuilt, decorationPlaced, decorationRemoved, locationVisited, settingsChanged, avatarChanged,
  // ui only
  rejected,
}

/// A single event. [target] is *what* (crop id, species, item, recipe,
/// order id…); [id] is *which instance* (plot, animal, slot…).
class FarmEvent {
  const FarmEvent(this.type, {this.target, this.id, this.amount = 1, this.data = const {}});

  final EventType type;
  final String? target;
  final String? id;
  final int amount;
  final Map<String, Object?> data;

  @override
  String toString() => 'FarmEvent(${type.name}${target != null ? ' $target' : ''}${id != null ? ' #$id' : ''}${amount != 1 ? ' x$amount' : ''}${data.isNotEmpty ? ' $data' : ''})';

  @override
  bool operator ==(Object other) =>
      other is FarmEvent && other.type == type && other.target == target && other.id == id && other.amount == amount;

  @override
  int get hashCode => Object.hash(type, target, id, amount);
}
