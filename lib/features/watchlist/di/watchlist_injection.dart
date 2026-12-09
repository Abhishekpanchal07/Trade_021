import 'package:get_it/get_it.dart';

import '../../../core/storage/hive_storage.dart';
import '../../market/domain/repositories/market_repository.dart';
import '../data/repositories/watchlist_repository_impl.dart';
import '../domain/repositories/watchlist_repository.dart';
import '../presentation/bloc/watchlist_bloc.dart';

/// Watchlist feature bindings.
abstract final class WatchlistInjection {
  static void registerData(GetIt sl) {
    sl.registerLazySingleton<WatchlistRepository>(
      () {
        final storage = sl<HiveStorage>();
        return WatchlistRepositoryImpl(
          box: storage.watchlists,
          settings: storage.settings,
          knownSymbols: _knownSymbols(sl),
          ids: sl(),
        );
      },
    );
  }

  static void registerPresentation(GetIt sl) {
    sl.registerFactory<WatchlistBloc>(
      () => WatchlistBloc(
        repository: sl(),
        knownSymbols: _knownSymbols(sl),
        ids: sl(),
      ),
    );
  }

  /// Tradable symbols come from the market feature's interface.
  static Set<String> _knownSymbols(GetIt sl) =>
      {for (final s in sl<MarketRepository>().stocks) s.symbol};
}
