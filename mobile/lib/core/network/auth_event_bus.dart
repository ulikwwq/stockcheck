import 'dart:async';

/// Global decoupled stream controller for 401 Unauthorized session expiration events.
final authUnauthorizedEventBus = StreamController<void>.broadcast();
