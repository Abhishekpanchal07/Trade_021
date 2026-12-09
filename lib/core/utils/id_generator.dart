import 'package:uuid/uuid.dart';

/// Produces unique ids for orders and watchlists. Injected so tests can use
/// deterministic ids.
abstract interface class IdGenerator {
  String next();
}

class UuidIdGenerator implements IdGenerator {
  const UuidIdGenerator();

  static const _uuid = Uuid();

  @override
  String next() => _uuid.v4();
}
