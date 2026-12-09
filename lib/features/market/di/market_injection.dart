import 'package:get_it/get_it.dart';

import '../../../core/storage/hive_storage.dart';
import '../data/datasources/market_settings_local_data_source.dart';
import '../data/datasources/mock_market_feed.dart';
import '../data/datasources/stock_catalog.dart';
import '../data/repositories/market_repository_impl.dart';
import '../domain/repositories/market_repository.dart';
import '../presentation/bloc/market_bloc.dart';

/// Market feature bindings.
abstract final class MarketInjection {
  /// Data sources and the repository (the single source of prices).
  static void registerData(GetIt sl) {
    sl
      ..registerLazySingleton<MarketSettingsLocalDataSource>(
        () => MarketSettingsLocalDataSource(sl<HiveStorage>().settings),
      )
      ..registerLazySingleton<MockMarketFeed>(
        () => MockMarketFeed(stocks: StockCatalog.all),
      )
      ..registerLazySingleton<MarketRepository>(
        () => MarketRepositoryImpl(
          feed: sl(),
          stocks: StockCatalog.all,
          settings: sl(),
        ),
        dispose: (repository) => repository.dispose(),
      );
  }

  /// Blocs. Depend only on [MarketRepository], so a fake can stand in.
  static void registerPresentation(GetIt sl) {
    // Factory: the root BlocProvider creates (and closes) the one instance.
    sl.registerFactory<MarketBloc>(() => MarketBloc(sl()));
  }
}
