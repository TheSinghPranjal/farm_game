import 'dart:async';

import '../domain/core/farm_event.dart';

/// Broadcasts domain events to presentation (animations, audio, haptics).
class FarmEventBus {
  final _controller = StreamController<FarmEvent>.broadcast(sync: true);

  Stream<FarmEvent> get stream => _controller.stream;

  void publishAll(Iterable<FarmEvent> events) {
    if (_controller.isClosed) return;
    for (final e in events) {
      _controller.add(e);
    }
  }

  Future<void> dispose() => _controller.close();
}
