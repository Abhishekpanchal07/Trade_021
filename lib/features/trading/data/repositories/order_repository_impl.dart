import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/value_store.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/order_repository.dart';
import '../models/order_model.dart';

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl(this._box) : _store = ValueStore(_load(_box));

  final Box<dynamic> _box;
  final ValueStore<List<Order>> _store;

  static List<Order> _load(Box<dynamic> box) {
    final orders = <Order>[];
    for (final key in box.keys) {
      final order = OrderModel.fromMap(box.get(key));
      if (order == null) {
        debugPrint(AppStrings.skippedRecord(AppStrings.recordOrder, key));
        continue;
      }
      orders.add(order);
    }
    orders.sort((a, b) => b.executedAt.compareTo(a.executedAt));
    return List.unmodifiable(orders);
  }

  @override
  List<Order> get orders => _store.value;

  @override
  Stream<List<Order>> watch() => _store.watch();

  @override
  Future<void> add(Order order) async {
    try {
      await _box.put(order.id, OrderModel.toMap(order));
    } catch (e) {
      throw StorageFailure(
        AppStrings.storageError(AppStrings.actionSaveOrder, e),
      );
    }
    _store.value = List.unmodifiable([order, ..._store.value]);
  }
}
