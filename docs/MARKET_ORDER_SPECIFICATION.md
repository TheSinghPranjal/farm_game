# Market Order Specification

`MarketOrderManager` creates, validates and completes picture-based customer orders.

## 1. Order lifecycle

```mermaid
stateDiagram-v2
  [*] --> waiting: customer arrives (bell ding), picture bubble shows items
  waiting --> filling: first correct item placed in basket
  filling --> filling: correct item accepted (dot fills, count spoken)
  filling --> filled: every line satisfied → green check, basket bounce
  filled --> completed: hand basket to customer (on-site order)
  filled --> loaded: load onto truck (delivery order)
  loaded --> delivered: truck arrives (VehicleGameController)
  delivered --> completed: unload → customer happy
  completed --> [*]: RewardManager.grant('order:<id>') once
```

## 2. Order sources

| Source | When | Content rules |
|---|---|---|
| Scripted | Story missions with a `scriptedOrder` | Exact items and quantities from level data. `grantOnStart` tops up inventory if needed so the mission is always completable. |
| Market preview | Missions 46–50 | One stall, one customer, 1–2 lines |
| Generated (Market Day / Free play) | After mission 66 | 1–4 lines; quantity 1–5; chosen **only from items in stock** (weighted toward favourites); total requested ≤ stock. If fewer than 2 distinct items are in stock, Farmer Grandpa arrives with a gift crate (+3 of two unlocked raw items) first. |

The generator is deterministic given `(seed = marketDay.counter)`, so it is testable and the same order appears after a restart.

Difficulty (generated): chapter 6 uses 1–2 lines with quantities up to 3. Chapter 7 uses up to 4 lines with quantities up to 5, plus colour orders ("3 red things": a tomato, an apple and a strawberry are all accepted) and sorting orders.

## 3. Validation rules

```dart
class MarketOrderManager {
  ActionResult createScripted(FarmState s, int levelId);
  ActionResult generate(FarmState s);
  ActionResult placeItem(FarmState s, String orderId, ItemId item); // moves 1 item inventory → basket
  ActionResult removeItem(FarmState s, String orderId, ItemId item); // child drags back out
  ActionResult handOver(FarmState s, String orderId);                // on-site completion
  ActionResult markLoaded(FarmState s, String orderId);
  ActionResult markDelivered(FarmState s, String orderId);
  ActionResult complete(FarmState s, String orderId);                // grants reward once
}
```

| Case | Result | Feedback |
|---|---|---|
| Item requested and line not full | accept: inventory −1, basket +1 | item drops in basket, dot fills, voice counts "one, two…", soft "plop" |
| Item requested but line already full | `full`, item returns to shelf | customer shakes head kindly, "That's enough carrots!" |
| Item not requested | `wrongItem`, item returns to shelf | item hops back, customer points at bubble, "Little Panda wants apples!" |
| Item not in inventory | (can't happen; the shelf only shows held items. Empty shelves show a ghost icon with a pointer to the source location) | – |
| All lines satisfied | `filled` | green checkmark stamps the bubble, basket bounces |
| Leave mid-order | order persists with its basket. Items stay in the basket, not lost | – |
| Order abandoned (Market Day "new customer" button) | basket refunded to inventory | – |

**Coins are never deducted.** Rewards are only additive.

## 4. Rewards

`reward.coins = Σ(sellPrice(item) × qty) + 5 bonus`. Delivery orders get a +10 bonus. Scripted mission orders use the level reward instead, so they are not double-paid: the mission reward is the order reward. Rewards are keyed `order:<orderId>` in `rewardLedger`. Calling `complete` twice is a no-op.

Item sell prices: raw crops 2, fruits 3, flowers/bouquet 4, animal products 4, processed goods 8–12 (bread 10, cheese 12, jam 10, juice 9, flour 6, butter 9, milk_bottle 6, honey_jar 12, yarn 10).

## 5. Market scene

- A painted market square with up to 3 customer spots (1 before upgrade U16).
- **Shelf tray** along the bottom: one big item tile per held item (category tabs drawn as baskets: veg, fruit, animal, made), with a quantity badge.
- **Customer**: an animated rig with a speech bubble showing item pictures plus quantity dots (●●●○). Customers: Little Panda, Mrs. Hedgehog's regulars (Bunny Bea, Granny Goose, Tiny Turtle), and Mr. Fox (delivery).
- **Basket** (DragTarget) in front of each customer. It visibly fills with stacked produce art.
- **Crates & cart**: sorting missions show 2–3 labelled crates (picture labels) to drag items into. For delivery orders, the filled basket is dragged onto the pull cart or truck.
- Completion: the customer smiles and waves, a coin shower arcs into the wallet counter, and if the order unlocked something, the unlock card flips in.

## 6. Market Day mode

Endless loop of generated orders. Coins earned are capped at 200 per Market Day session to keep the upgrade pacing sane. After the cap the customers still come and pay in stickers and hearts. The mode is available after mission 66.
