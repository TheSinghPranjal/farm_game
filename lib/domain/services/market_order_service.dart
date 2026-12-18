import '../catalog/definitions.dart';
import '../core/action_result.dart';
import '../core/farm_event.dart';
import '../core/json.dart';
import '../state/farm_state.dart';
import 'farm_services.dart';

/// Picture-based customer orders (MARKET_ORDER_SPECIFICATION.md). Coins are
/// never deducted; every reward is claimed at most once.
class MarketOrderService {
  MarketOrderService(this._f);
  final FarmServices _f;

  static const orderBonus = 5;
  static const deliveryBonus = 10;

  // ------------------------------------------------------------- creation

  /// Creates the [levelId] mission's scripted orders that are not open yet.
  ActionResult createScripted(FarmState s, int levelId) {
    final level = _f.catalog.levels[levelId];
    if (level == null) return _f.reject(s, Rejection.unknown);
    final tx = Tx(s);
    for (var i = 0; i < level.orders.length; i++) {
      final id = 'L${levelId}_$i';
      if (tx.state.orders.containsKey(id)) continue;
      final o = level.orders[i];
      tx.state = tx.state.withOrder(MarketOrder(
        orderId: id,
        customerId: o.customerId,
        lines: o.lines,
        basket: [for (final _ in o.lines) const <String, int>{}],
        delivery: o.delivery,
        sorting: o.sorting,
        levelId: levelId,
      ));
      tx.emit(FarmEvent(EventType.orderCreated, target: o.customerId, id: id));
    }
    return tx.result(s);
  }

  /// Open customer spots for generated orders: 1, or 3 with the market square.
  int customerSpots(FarmState s) => _f.unlocks.effectMax(s, 'marketSpots', 1);

  Iterable<MarketOrder> generatedOpen(FarmState s) => s.orders.values.where((o) => o.levelId == null && o.isOpen);

  /// Market Day / free play order, built only from items in stock and
  /// deterministic for a given `marketDay.counter`.
  ActionResult generate(FarmState s, {bool delivery = false}) {
    if (!s.isUnlocked(UnlockKind.mode, 'marketDay')) return ActionResult.rejected(s, Rejection.locked);
    if (generatedOpen(s).length >= customerSpots(s)) return ActionResult.rejected(s, Rejection.full);
    final tx = Tx(s);
    final seed = s.marketDay.counter;
    var rng = stableHash('market:$seed');
    int next(int n) {
      rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF;
      return n <= 0 ? 0 : rng % n;
    }

    // Reserve what other open orders still need so orders never compete.
    final stock = {...s.inventory};
    for (final o in s.orders.values.where((o) => o.isOpen)) {
      for (var i = 0; i < o.lines.length; i++) {
        final missing = o.lines[i].quantity - o.filledOf(i);
        if (missing > 0 && stock.containsKey(o.lines[i].want)) stock[o.lines[i].want] = stock[o.lines[i].want]! - missing;
      }
    }
    stock.removeWhere((k, v) => v <= 0 || !_f.catalog.items.containsKey(k));
    if (stock.length < 2) {
      // Farmer Grandpa brings a gift crate so there is something to sell.
      final raw = [
        for (final c in _f.catalog.crops.values)
          if (s.isUnlocked(UnlockKind.crop, c.id)) c.harvestItem,
        for (final f in _f.catalog.fruits.values)
          if (s.isUnlocked(UnlockKind.fruit, f.id)) f.id,
      ];
      final gift = {for (final i in raw.take(2)) i: 3};
      if (gift.isEmpty) return ActionResult.rejected(s, Rejection.missingItems);
      tx.apply(_f.inventory.add(tx.state, gift, source: 'grandpa'));
      tx.emit(FarmEvent(EventType.giftCrate, target: 'grandpa', amount: 3));
      gift.forEach((k, v) => stock[k] = (stock[k] ?? 0) + v);
    }

    final hard = s.missions.highestCompleted >= 80;
    final maxLines = hard ? 4 : 2;
    final maxQty = hard ? 5 : 3;
    final customers = _f.catalog.customers.values.where((c) => c.id != 'grandpa').toList();
    final customer = customers[next(customers.length)];
    // Favourites in stock first, then the rest; deterministic order.
    final pool = [
      ...customer.favourites.where(stock.containsKey),
      ...(stock.keys.toList()..sort()).where((k) => !customer.favourites.contains(k)),
    ];
    final lineCount = 1 + next(maxLines < pool.length ? maxLines : pool.length);
    final lines = <OrderLineDef>[];
    for (var i = 0; i < lineCount && pool.isNotEmpty; i++) {
      final item = pool.removeAt(i == 0 ? 0 : next(pool.length));
      final cap = stock[item]! < maxQty ? stock[item]! : maxQty;
      lines.add(OrderLineDef(item, 1 + next(cap)));
    }
    final coins = lines.fold(0, (a, l) => a + _f.catalog.sellPrice(l.want) * l.quantity) + orderBonus + (delivery ? deliveryBonus : 0);
    final id = 'M${s.orderCounter + 1}';
    tx.state = tx.state
        .copyWith(orderCounter: tx.state.orderCounter + 1, marketDay: tx.state.marketDay.copyWith(counter: seed + 1))
        .withOrder(MarketOrder(orderId: id, customerId: customer.id, lines: lines, basket: [for (final _ in lines) const <String, int>{}], reward: Reward(coins: coins), delivery: delivery));
    tx.emit(FarmEvent(EventType.orderCreated, target: customer.id, id: id));
    return tx.result(s);
  }

  // -------------------------------------------------------------- basket

  /// Moves one [item] from inventory into the order's basket (or into crate
  /// [line] for sorting orders).
  ActionResult placeItem(FarmState s, String orderId, ItemId item, {int? line}) {
    final o = s.orders[orderId];
    if (o == null) return _f.reject(s, Rejection.unknown);
    if (o.status != OrderStatus.waiting && o.status != OrderStatus.filling) return ActionResult.rejected(s, Rejection.full);
    if (s.qty(item) < 1) return ActionResult.rejected(s, Rejection.missingItems);
    int? target;
    if (line != null) {
      if (line < 0 || line >= o.lines.length) return _f.reject(s, Rejection.unknown);
      if (!_f.catalog.matches(o.lines[line].want, item)) return ActionResult.rejected(s, Rejection.wrongItem);
      if (o.lineFull(line)) return ActionResult.rejected(s, Rejection.full);
      target = line;
    } else {
      final matching = [for (var i = 0; i < o.lines.length; i++) if (_f.catalog.matches(o.lines[i].want, item)) i];
      if (matching.isEmpty) return ActionResult.rejected(s, Rejection.wrongItem);
      target = matching.where((i) => !o.lineFull(i)).firstOrNull;
      if (target == null) return ActionResult.rejected(s, Rejection.full);
    }
    final basket = [for (final b in o.basket) {...b}];
    basket[target][item] = (basket[target][item] ?? 0) + 1;
    var next = o.copyWith(basket: basket, status: OrderStatus.filling);
    final tx = Tx(s);
    if (!tx.apply(_f.inventory.remove(s, {item: 1}))) return tx.result(s);
    tx.emit(FarmEvent(EventType.basketItemAccepted, target: item, id: orderId, amount: next.filledOf(target), data: {'line': target}));
    if (o.sorting) tx.emit(FarmEvent(EventType.itemSorted, target: item, id: orderId, data: {'line': target}));
    if (next.isFilled) {
      next = next.copyWith(status: OrderStatus.filled);
      tx.emit(FarmEvent(EventType.orderFilled, target: o.customerId, id: orderId));
    }
    tx.state = tx.state.withOrder(next);
    return tx.result(s);
  }

  /// The child drags an item back out of the basket.
  ActionResult removeItem(FarmState s, String orderId, ItemId item) {
    final o = s.orders[orderId];
    if (o == null) return _f.reject(s, Rejection.unknown);
    if (o.status == OrderStatus.loaded || o.status == OrderStatus.delivered || o.status == OrderStatus.completed) return ActionResult.rejected(s, Rejection.notReady);
    final line = [for (var i = 0; i < o.lines.length; i++) if ((o.basket[i][item] ?? 0) > 0) i].lastOrNull;
    if (line == null) return ActionResult.rejected(s, Rejection.wrongItem);
    final basket = [for (final b in o.basket) {...b}];
    basket[line][item] = basket[line][item]! - 1;
    if (basket[line][item] == 0) basket[line].remove(item);
    final empty = basket.every((b) => b.isEmpty);
    final tx = Tx(s.withOrder(o.copyWith(basket: basket, status: empty ? OrderStatus.waiting : OrderStatus.filling)));
    tx.apply(_f.inventory.add(tx.state, {item: 1}, source: 'basket'));
    tx.emit(FarmEvent(EventType.basketItemRemoved, target: item, id: orderId));
    return tx.result(s);
  }

  /// On-site order: hand the filled basket to the customer.
  ActionResult handOver(FarmState s, String orderId) {
    final o = s.orders[orderId];
    if (o == null) return ActionResult.rejected(s, Rejection.alreadyDone);
    if (o.delivery || o.status != OrderStatus.filled) return ActionResult.rejected(s, Rejection.notReady);
    return complete(s, orderId);
  }

  ActionResult markLoaded(FarmState s, String orderId) {
    final o = s.orders[orderId];
    if (o == null) return _f.reject(s, Rejection.unknown);
    if (o.status != OrderStatus.filled) return ActionResult.rejected(s, Rejection.notReady);
    return ActionResult(s.withOrder(o.copyWith(status: OrderStatus.loaded)), [FarmEvent(EventType.orderLoaded, target: o.customerId, id: orderId)]);
  }

  ActionResult markDelivered(FarmState s, String orderId) {
    final o = s.orders[orderId];
    if (o == null) return _f.reject(s, Rejection.unknown);
    if (o.status != OrderStatus.loaded) return ActionResult.rejected(s, Rejection.notReady);
    return ActionResult(s.withOrder(o.copyWith(status: OrderStatus.delivered)), [FarmEvent(EventType.orderDelivered, target: o.customerId, id: orderId)]);
  }

  /// Completes a filled (on-site) or delivered order and grants its reward
  /// once. Completed orders leave the board; a second call is a no-op.
  ActionResult complete(FarmState s, String orderId) {
    final o = s.orders[orderId];
    if (o == null || o.status == OrderStatus.completed) return ActionResult.rejected(s, Rejection.alreadyDone);
    final ready = o.delivery ? o.status == OrderStatus.delivered : o.status == OrderStatus.filled;
    if (!ready) return ActionResult.rejected(s, Rejection.notReady);
    final tx = Tx(s.copyWith(orders: {...s.orders}..remove(orderId)));
    tx.emit(FarmEvent(EventType.orderCompleted, target: o.customerId, id: orderId, data: {'lines': o.lines.length, 'levelId': o.levelId}));
    if (o.levelId == null) {
      // Market Day cap: past 200 coins per session customers pay in hearts.
      final md = tx.state.marketDay;
      final room = MarketDayState.coinCap - md.sessionCoins;
      final coins = o.reward.coins.clamp(0, room < 0 ? 0 : room);
      final reward = Reward(coins: coins, stars: o.reward.stars, stickerId: coins < o.reward.coins ? 'market_heart' : o.reward.stickerId);
      tx.state = tx.state.copyWith(marketDay: md.copyWith(sessionCoins: md.sessionCoins + coins));
      tx.apply(_f.rewards.grant(tx.state, 'order:$orderId', reward));
    }
    return tx.result(s);
  }

  /// Generated orders only: the basket returns to inventory.
  ActionResult abandon(FarmState s, String orderId) {
    final o = s.orders[orderId];
    if (o == null) return ActionResult.rejected(s, Rejection.alreadyDone);
    if (o.status == OrderStatus.loaded || o.status == OrderStatus.delivered) return ActionResult.rejected(s, Rejection.notReady);
    final tx = Tx(s.copyWith(orders: {...s.orders}..remove(orderId)));
    tx.apply(_f.inventory.add(tx.state, o.basketTotals, source: 'basket'));
    tx.emit(FarmEvent(EventType.orderAbandoned, target: o.customerId, id: orderId));
    return tx.result(s);
  }

  /// A new Market Day session resets the coin cap.
  ActionResult startMarketDay(FarmState s) {
    if (!s.isUnlocked(UnlockKind.mode, 'marketDay')) return ActionResult.rejected(s, Rejection.locked);
    return ActionResult(s.copyWith(marketDay: s.marketDay.copyWith(sessionCoins: 0), session: s.session.copyWith(mode: GameMode.marketDay)));
  }
}
