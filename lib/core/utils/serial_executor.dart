import 'dart:async';

/// Runs async tasks one at a time, in submission order.
///
/// Used to make read-validate-write sequences (like placing an order against
/// a wallet balance) atomic with respect to each other, so two rapid taps
/// can never both pass the same balance check.
class SerialExecutor {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        completer.complete(await task());
      } catch (e, s) {
        completer.completeError(e, s);
      }
    });
    return completer.future;
  }
}
