import 'package:get_it/get_it.dart';

import '../../../core/storage/hive_storage.dart';
import '../data/repositories/order_repository_impl.dart';
import '../data/repositories/wallet_repository_impl.dart';
import '../domain/entities/order.dart';
import '../domain/repositories/order_repository.dart';
import '../domain/repositories/wallet_repository.dart';
import '../domain/usecases/place_order.dart';
import '../presentation/bloc/order_ticket_cubit.dart';
import '../presentation/bloc/orders_cubit.dart';
import '../presentation/bloc/wallet_cubit.dart';

/// Trading feature bindings: wallet, order history, PlaceOrder and the ticket.
///
/// [PlaceOrder] needs the market and holdings repositories; it receives them
/// as interfaces from the container, so this feature never touches their
/// implementations.
abstract final class TradingInjection {
  static void registerData(GetIt sl) {
    sl
      ..registerLazySingleton<WalletRepository>(
        () => WalletRepositoryImpl(sl<HiveStorage>().wallet),
      )
      ..registerLazySingleton<OrderRepository>(
        () => OrderRepositoryImpl(sl<HiveStorage>().orders),
      );
  }

  static void registerDomain(GetIt sl) {
    // Singleton: its internal SerialExecutor must be shared by every caller
    // so concurrent submits are serialised.
    sl.registerLazySingleton<PlaceOrder>(
      () => PlaceOrder(
        market: sl(),
        wallet: sl(),
        holdings: sl(),
        orders: sl(),
        ids: sl(),
      ),
    );
  }

  static void registerPresentation(GetIt sl) {
    sl
      ..registerFactory<WalletCubit>(() => WalletCubit(sl()))
      ..registerFactory<OrdersCubit>(() => OrdersCubit(sl()))
      // One cubit per opened ticket, parameterised by symbol and side.
      ..registerFactoryParam<OrderTicketCubit, String, OrderSide>(
        (symbol, side) => OrderTicketCubit(
          symbol: symbol,
          initialSide: side,
          market: sl(),
          wallet: sl(),
          holdings: sl(),
          placeOrder: sl(),
        ),
      );
  }
}
