import 'dart:async';

/// Serializes destructive local writes with profile/workspace transitions.
/// It does not authenticate callers; authorization is checked inside the lock.
class LocalMutationLock {
  static Future<void>? _tail;
  static Future<T> run<T>(Future<T> Function() action) async {
    final previous = _tail;
    final done = Completer<void>();
    _tail = done.future;
    if (previous != null) await previous;
    try {
      return await action();
    } finally {
      if (identical(_tail, done.future)) _tail = null;
      done.complete();
    }
  }
}
