import 'dart:async';

/// A current value plus a change stream that replays the current value to new
/// subscribers. Repositories use it to expose `watch()` streams over an
/// in-memory cache of persisted data.
class ValueStore<T> {
  ValueStore(this._value);

  T _value;
  final _controller = StreamController<T>.broadcast();

  T get value => _value;

  set value(T next) {
    _value = next;
    if (!_controller.isClosed) _controller.add(next);
  }

  /// Emits the current value on listen, then every subsequent change.
  ///
  /// The upstream subscription is made synchronously in `onListen`, so no
  /// change can slip in between the replayed value and the live stream.
  Stream<T> watch() {
    StreamSubscription<T>? upstream;
    late final StreamController<T> out;
    out = StreamController<T>(
      onListen: () {
        out.add(_value);
        upstream = _controller.stream.listen(out.add, onDone: out.close);
      },
      onCancel: () => upstream?.cancel(),
    );
    return out.stream;
  }

  Future<void> close() => _controller.close();
}
