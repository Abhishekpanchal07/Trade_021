import '../entities/order.dart';

abstract interface class OrderRepository {
  /// Order history, newest first.
  List<Order> get orders;

  /// Emits the history on listen and after every new order.
  Stream<List<Order>> watch();

  Future<void> add(Order order);
}
