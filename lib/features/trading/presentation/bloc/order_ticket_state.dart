part of 'order_ticket_cubit.dart';

enum TicketStatus { editing, submitting, success }

/// Immutable ticket state.
///
/// Derived values (parsed quantity, validation, projected value, max quantity)
/// are computed lazily and cached per instance with `late final`. Several
/// widgets read them on every price tick, so each state does the parsing and
/// capacity checks at most once instead of once per read.
class OrderTicketState extends Equatable {
  OrderTicketState({
    required this.symbol,
    required this.stockName,
    required this.side,
    required this.quote,
    required this.balance,
    required this.heldQuantity,
    this.quantityText = '',
    this.quantityTouched = false,
    this.status = TicketStatus.editing,
    this.submitError,
    this.placedOrder,
  });

  final String symbol;

  /// Null when [symbol] isn't a known instrument.
  final String? stockName;
  final OrderSide side;
  final Quote? quote;
  final Money balance;
  final int heldQuantity;
  final String quantityText;

  /// Errors are hidden until the user has interacted with the field.
  final bool quantityTouched;
  final TicketStatus status;

  /// Rejection from the last submit attempt (e.g. price moved, funds short).
  final String? submitError;
  final Order? placedOrder;

  bool get isKnownSymbol => stockName != null;
  Money? get ltp => quote?.ltp;

  // ── Derived (cached) ────────────────────────────────────────────────────

  late final ({int? quantity, ValidationFailure? failure}) _parsed =
      OrderValidator.parseQuantity(quantityText);

  /// Valid share count, or null while the input is empty/invalid.
  int? get quantity => _parsed.quantity;

  /// Funds (buy) or holdings (sell) rejection for a valid quantity.
  late final Failure? _capacityFailure = _computeCapacityFailure();

  Failure? _computeCapacityFailure() {
    final q = quantity;
    final price = ltp;
    if (q == null || price == null) return null;
    return OrderValidator.checkCapacity(
      symbol: symbol,
      side: side,
      quantity: q,
      ltp: price,
      balance: balance,
      heldQuantity: heldQuantity,
    );
  }

  /// Projected order value at the current LTP; null until quantity is valid.
  late final Money? orderValue = (quantity != null && ltp != null)
      ? ltp!.times(quantity!)
      : null;

  /// Balance after the order, at the current LTP.
  late final Money? projectedBalance = switch (orderValue) {
    null => null,
    final value => side == OrderSide.buy ? balance - value : balance + value,
  };

  /// The single inline error to show under the quantity field, if any.
  late final String? quantityError = !quantityTouched
      ? null
      : (_parsed.failure ?? _capacityFailure)?.message;

  /// Largest quantity that currently passes validation (for the MAX button).
  late final int maxQuantity = ltp == null
      ? 0
      : OrderValidator.maxAllowed(
          side: side,
          ltp: ltp!,
          balance: balance,
          heldQuantity: heldQuantity,
        );

  late final bool canSubmit =
      isKnownSymbol &&
      status == TicketStatus.editing &&
      quantity != null &&
      ltp != null &&
      _capacityFailure == null;

  OrderTicketState copyWith({
    OrderSide? side,
    Quote? quote,
    Money? balance,
    int? heldQuantity,
    String? quantityText,
    bool? quantityTouched,
    TicketStatus? status,
    String? submitError,
    bool clearSubmitError = false,
    Order? placedOrder,
  }) => OrderTicketState(
    symbol: symbol,
    stockName: stockName,
    side: side ?? this.side,
    quote: quote ?? this.quote,
    balance: balance ?? this.balance,
    heldQuantity: heldQuantity ?? this.heldQuantity,
    quantityText: quantityText ?? this.quantityText,
    quantityTouched: quantityTouched ?? this.quantityTouched,
    status: status ?? this.status,
    submitError: clearSubmitError ? null : (submitError ?? this.submitError),
    placedOrder: placedOrder ?? this.placedOrder,
  );

  @override
  List<Object?> get props => [
    symbol,
    side,
    quote,
    balance,
    heldQuantity,
    quantityText,
    quantityTouched,
    status,
    submitError,
    placedOrder,
  ];
}
