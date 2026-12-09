part of 'order_ticket_cubit.dart';

enum TicketStatus { editing, submitting, success }

class OrderTicketState extends Equatable {
  const OrderTicketState({
    required this.symbol,
    required this.stockName,
    required this.side,
    required this.quote,
    required this.balance,
    required this.heldQuantity,
    required this.quantityText,
    required this.quantityTouched,
    required this.status,
    this.submitError,
    this.placedOrder,
  });

  factory OrderTicketState.initial({
    required String symbol,
    required String? stockName,
    required OrderSide side,
    required Quote? quote,
    required Money balance,
    required int heldQuantity,
  }) =>
      OrderTicketState(
        symbol: symbol,
        stockName: stockName,
        side: side,
        quote: quote,
        balance: balance,
        heldQuantity: heldQuantity,
        quantityText: '',
        quantityTouched: false,
        status: TicketStatus.editing,
      );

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

  ({int? quantity, ValidationFailure? failure}) get _parsed =>
      OrderValidator.parseQuantity(quantityText);

  int? get quantity => _parsed.quantity;

  /// Projected order value at the current LTP; null until quantity is valid.
  Money? get orderValue {
    final q = quantity;
    final p = ltp;
    return (q == null || p == null) ? null : p.times(q);
  }

  /// The single inline error to show under the quantity field, if any.
  String? get quantityError {
    if (!quantityTouched) return null;
    final parsed = _parsed;
    if (parsed.failure != null) return parsed.failure!.message;
    final p = ltp;
    if (p == null) return null;
    return OrderValidator.checkCapacity(
      symbol: symbol,
      side: side,
      quantity: parsed.quantity!,
      ltp: p,
      balance: balance,
      heldQuantity: heldQuantity,
    )?.message;
  }

  int get maxQuantity => ltp == null
      ? 0
      : OrderValidator.maxAllowed(
          side: side, ltp: ltp!, balance: balance, heldQuantity: heldQuantity);

  /// Balance after the order, at the current LTP.
  Money? get projectedBalance {
    final v = orderValue;
    if (v == null) return null;
    return side == OrderSide.buy ? balance - v : balance + v;
  }

  bool get canSubmit {
    if (!isKnownSymbol || ltp == null || status != TicketStatus.editing) {
      return false;
    }
    final q = quantity;
    if (q == null) return false;
    return OrderValidator.checkCapacity(
          symbol: symbol,
          side: side,
          quantity: q,
          ltp: ltp!,
          balance: balance,
          heldQuantity: heldQuantity,
        ) ==
        null;
  }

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
  }) =>
      OrderTicketState(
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
