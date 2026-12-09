import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/order.dart';
import '../../domain/repositories/order_repository.dart';

/// App-wide order history, newest first.
class OrdersCubit extends Cubit<List<Order>> {
  OrdersCubit(OrderRepository repository) : super(repository.orders) {
    _subscription = repository.watch().listen(emit);
  }

  late final StreamSubscription<List<Order>> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
