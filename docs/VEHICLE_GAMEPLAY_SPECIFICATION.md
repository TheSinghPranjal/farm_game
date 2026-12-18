# Vehicle Gameplay Specification

`VehicleGameController` is split into a pure-Dart domain service (`VehicleService`: rules, progress, effects) and a presentation controller (`DriveSceneController`: gesture → progress, animation).

## 1. Vehicles and attachments

| vehicleId | Name | Unlock lvl | Attachments | Tasks |
|---|---|---|---|---|
| small_tractor | Little Red Tractor | 51 | plough, seeder, trailer | plough, seed, transport |
| water_tanker | Water Tanker | 53 | (built-in sprinkler bar) | water |
| harvester | Harvesting Tractor | 55 | (built-in header) + trailer | harvest |
| farm_truck | Farm Truck | 59 | crates bed | deliver |

The **delivery vehicle** in the spec is the farm truck (and, in the market, a pull cart for on-site orders). Total: 4 vehicles, 3 attachments, satisfying "3+ farming vehicles".

## 2. Session flow

```mermaid
stateDiagram-v2
  [*] --> shed
  shed --> selected: tap vehicle (engine putt-putt, headlights blink)
  selected --> equipped: drag correct attachment onto hitch (wrong one bounces)
  equipped --> driving: tap a glowing row/road start
  driving --> driving: drag along path (progress 0→1)
  driving --> rowDone: progress ≥ 0.97
  rowDone --> driving: next highlighted row
  rowDone --> complete: all target rows done
  complete --> [*]: celebration + RowCompleted events
```

Tasks needing no attachment (water tanker, harvester, truck) skip `equipped`.

## 3. Driving model (no physics)

- Each row or road is a **polyline path** in scene space (catalog `paths.json`). It is highlighted with a soft dotted glow and arrows.
- The child drags the vehicle (a large touch target, about 260 px) or anywhere near it. The finger position is **projected onto the path**, and the vehicle snaps to the projection with critically damped smoothing (no overshoot).
- **Monotonic progress:** progress = max(progress, projected arc length / total length). Dragging backwards never undoes work.
- **Tolerance:** a finger up to 140 px from the path still counts. Further away, the vehicle simply waits with a gentle "beep beep" and the path pulses. There are no crashes, no damage and no fail state.
- **Assist:** after 6 s idle the vehicle crawls forward on its own at slow speed, so a 2-year-old who just taps still finishes. Tapping the vehicle also nudges it 10%.
- Orientation follows the path tangent. Wheel rotation = distance / wheel radius. Engine sound pitch rises slightly with speed.
- Paths are left-to-right or serpentine (row 1 left→right, row 2 right→left), matching how fields are worked.

## 4. Task effects

| Task | Per-progress visual | On row complete (domain) |
|---|---|---|
| plough | Grass behind the plough turns to brown furrows (reveal mask follows progress) | `FieldRow.stage = ploughed` |
| seed | Little seed puffs drop and soil pats behind the seeder | `seeded` (crop chosen from seed sack picker before driving) |
| water | Sprinkler spray arcs; soil darkens | `watered` → scene plays 3 s time-lapse → `ready` |
| harvest | Crops ahead are pulled into the header, then pop into the trailer (trailer fill meter rises) | `harvested`, trailer cargo += qty |
| transport | Trailer drives the farm road to the barn storage | `unloadTrailer` → inventory |
| deliver | Truck drives road route farm → market or neighbour house; crates bounce | `DeliveryArrived` → MarketOrderManager.markDelivered |

## 5. Delivery missions

1. **Load:** in the truck scene, the crate shelf shows inventory items needed for the target order. Drag them into crates on the truck bed. This uses the same basket validation as the market (wrong items bounce back, nothing deducted until loaded).
2. **Drive:** follow the highlighted road (3 segments with a gentle hill, a little bridge and the market gate). Ambient actors: a duck crossing (the truck waits politely), butterflies.
3. **Unload:** at the destination, tap each crate and it slides to the customer, who reacts happily. Coins burst.

Delivery orders are created by `MarketOrderManager` with `needsDelivery = true`. Order status goes `filled → loaded → delivered → completed`.

## 6. Domain API

```dart
class VehicleService {
  ActionResult select(FarmState s, String vehicleId);
  ActionResult attach(FarmState s, String attachmentId);          // wrongTool if incompatible
  ActionResult startTask(FarmState s, VehicleTask task, {String? rowId, String? routeId, String? cropId, String? orderId});
  ActionResult reportProgress(FarmState s, double progress);       // monotonic clamp, throttled to 10 Hz by UI
  ActionResult completeRow(FarmState s);                           // applies FieldRow effect / cargo
  ActionResult loadCargo(FarmState s, ItemId item);                // moves from inventory → truck cargo
  ActionResult arrive(FarmState s);                                // delivery hand-off
  ActionResult endSession(FarmState s);                            // unloads remaining cargo back to inventory
}
```

`endSession` and boot recovery always return cargo to inventory, so nothing is ever lost when leaving mid-drive.

## 7. Scenes

- **Tractor Shed:** wide barn-door interior. Vehicles parked in bays and attachments hung on the wall.
- **Field Drive scene:** a top-down three-quarter view of the 4-row field (rows drawn as wide strips). The camera pans smoothly to keep the vehicle in the middle third.
- **Road Drive scene:** side-scrolling painted countryside. The road is a gently undulating spline and the background parallaxes on 3 layers.
