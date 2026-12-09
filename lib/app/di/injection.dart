import '../../core/di/service_locator.dart';
import '../../core/storage/hive_storage.dart';
import '../../core/utils/id_generator.dart';
import '../../features/market/data/datasources/market_settings_local_data_source.dart';
import '../../features/market/data/datasources/mock_market_feed.dart';
import '../../features/market/data/datasources/stock_catalog.dart';
import '../../features/market/data/repositories/market_repository_impl.dart';
import '../../features/market/domain/repositories/market_repository.dart';
import '../../features/market/presentation/bloc/market_bloc.dart';
import '../../features/portfolio/data/repositories/holdings_repository_impl.dart';
import '../../features/portfolio/domain/repositories/holdings_repository.dart';
import '../../features/portfolio/presentation/bloc/holdings_cubit.dart';
import '../../features/trading/data/repositories/order_repository_impl.dart';
import '../../features/trading/data/repositories/wallet_repository_impl.dart';
import '../../features/trading/domain/entities/order.dart';
import '../../features/trading/domain/repositories/order_repository.dart';
import '../../features/trading/domain/repositories/wallet_repository.dart';
import '../../features/trading/domain/usecases/place_order.dart';
import '../../features/trading/presentation/bloc/order_ticket_cubit.dart';
import '../../features/trading/presentation/bloc/orders_cubit.dart';
import '../../features/trading/presentation/bloc/wallet_cubit.dart';
import '../../features/watchlist/data/repositories/watchlist_repository_impl.dart';
import '../../features/watchlist/domain/repositories/watchlist_repository.dart';
import '../../features/watchlist/presentation/bloc/watchlist_bloc.dart';

/// Composition root: the only place that knows concrete implementations.
///
/// Call once from `main` before `runApp`.
Future<void> initDependencies() async {
  final storage = await HiveStorage.open();
  _registerData(storage);
  registerDomainAndPresentation();
}

/// Data layer: storage, the market feed and repository implementations.
void _registerData(HiveStorage storage) {
  final stocks = StockCatalog.all;
  sl
    ..registerSingleton<HiveStorage>(storage, dispose: (s) => s.close())
    ..registerLazySingleton<IdGenerator>(() => const UuidIdGenerator())
    ..registerLazySingleton<MarketRepository>(
      () => MarketRepositoryImpl(
        feed: MockMarketFeed(stocks: stocks),
        stocks: stocks,
        settings: MarketSettingsLocalDataSource(storage.settings),
      ),
      dispose: (r) => r.dispose(),
    )
    ..registerLazySingleton<WalletRepository>(
        () => WalletRepositoryImpl(storage.wallet))
    ..registerLazySingleton<HoldingsRepository>(
        () => HoldingsRepositoryImpl(storage.holdings))
    ..registerLazySingleton<OrderRepository>(
        () => OrderRepositoryImpl(storage.orders))
    ..registerLazySingleton<WatchlistRepository>(
      () => WatchlistRepositoryImpl(
        box: storage.watchlists,
        settings: storage.settings,
        knownSymbols: {for (final s in stocks) s.symbol},
        ids: sl(),
      ),
    );
}

/// Use cases and blocs. These depend only on repository *interfaces*, so
/// tests can register fakes for the data layer and then call this.
void registerDomainAndPresentation() {
  sl
    // Use cases
    ..registerLazySingleton<PlaceOrder>(
      () => PlaceOrder(
        market: sl(),
        wallet: sl(),
        holdings: sl(),
        orders: sl(),
        ids: sl(),
      ),
    )
    // App-wide blocs: factories, because the root BlocProviders own (and
    // close) the instances they create.
    ..registerFactory<MarketBloc>(() => MarketBloc(sl()))
    ..registerFactory<WatchlistBloc>(
      () => WatchlistBloc(
        repository: sl(),
        knownSymbols: {
          for (final s in sl<MarketRepository>().stocks) s.symbol,
        },
        ids: sl(),
      ),
    )
    ..registerFactory<HoldingsCubit>(() => HoldingsCubit(sl()))
    ..registerFactory<WalletCubit>(() => WalletCubit(sl()))
    ..registerFactory<OrdersCubit>(() => OrdersCubit(sl()))
    // Per-screen cubit: one per ticket, parameterised by symbol and side.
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
