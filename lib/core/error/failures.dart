import 'package:equatable/equatable.dart';

/// Base class for expected, user-presentable failures crossing the
/// domain boundary. Unexpected errors (bugs) are left as exceptions.
sealed class Failure extends Equatable implements Exception {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];

  @override
  String toString() => '$runtimeType: $message';
}

/// Input failed a business rule (bad quantity, duplicate name, ...).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Buy order value exceeds the available wallet balance.
final class InsufficientFundsFailure extends Failure {
  const InsufficientFundsFailure(super.message);
}

/// Sell quantity exceeds the quantity held.
final class InsufficientHoldingsFailure extends Failure {
  const InsufficientHoldingsFailure(super.message);
}

/// No price is available for a symbol (feed not started / unknown symbol).
final class MarketDataFailure extends Failure {
  const MarketDataFailure(super.message);
}

/// Reading or writing local storage failed.
final class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

/// Referenced entity does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}
