import 'dart:async';

/// Runs async tasks one at a time, in submission order.
///
/// Used to make read-validate-write sequences (like placing an order against
/// a wallet balance) atomic with respect to each other, so two rapid taps
/// can never both pass the same balance check.
class SerialExecutor {
  /// Completes when the most recently queued task has finished. Created on
  /// first use (not at construction) so the chain lives in the caller's zone.
  Future<void>? _tail;

  Future<T> run<T>(Future<T> Function() task) {
    final previous = _tail;
    final result = previous == null
        ? Future.sync(task)
        : previous.then((_) => task());
    // The chain must survive failures: the next task runs regardless.
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
