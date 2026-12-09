import 'package:get_it/get_it.dart';

import '../../features/market/di/market_injection.dart';
import '../../features/portfolio/di/portfolio_injection.dart';
import '../../features/trading/di/trading_injection.dart';
import '../../features/watchlist/di/watchlist_injection.dart';
import '../storage/hive_storage.dart';
import '../utils/id_generator.dart';

/// Global service locator. Resolve from it only at the edges
/// (BlocProvider `create`); classes receive their dependencies through
/// constructors and never call `sl` themselves.
final GetIt sl = GetIt.instance;

/// Builds the whole dependency graph. Call once from `main` before `runApp`.
///
/// Every feature owns its bindings in `features/<feature>/di/`; this file
/// only orders them. Each module registers concrete classes against
/// *interfaces*, so features depend on each other's abstractions only.
///
/// What's registered:
///
/// | Layer        | Binding                                   | Lifetime        |
/// |--------------|-------------------------------------------|-----------------|
/// | Core         | HiveStorage, IdGenerator                  | singleton       |
/// | Data         | MarketSettingsLocalDataSource, MockMarketFeed | lazy singleton |
/// | Data         | Market/Watchlist/Holdings/Wallet/Order repositories | lazy singleton |
/// | Domain       | PlaceOrder                                | lazy singleton  |
/// | Presentation | MarketBloc, WatchlistBloc, HoldingsCubit, WalletCubit, OrdersCubit | factory |
/// | Presentation | HoldingsSortCubit                         | factory         |
/// | Presentation | OrderTicketCubit(symbol, side)            | factory (param) |
Future<void> initDependencies() async {
  final storage = await HiveStorage.open();
  registerCore(storage: storage);
  registerData();
  registerDomainAndPresentation();
}

/// Shared services every feature may depend on.
void registerCore({
  required HiveStorage storage,
  IdGenerator idGenerator = const UuidIdGenerator(),
}) {
  sl
    ..registerSingleton<HiveStorage>(storage, dispose: (s) => s.close())
    ..registerSingleton<IdGenerator>(idGenerator);
}

/// Data layer of every feature (data sources + repository implementations).
void registerData() {
  MarketInjection.registerData(sl);
  WatchlistInjection.registerData(sl);
  PortfolioInjection.registerData(sl);
  TradingInjection.registerData(sl);
}

/// Use cases and blocs. They depend only on repository interfaces, so tests
/// register fake repositories (instead of calling [registerData]) and reuse
/// this real wiring.
void registerDomainAndPresentation() {
  TradingInjection.registerDomain(sl);

  MarketInjection.registerPresentation(sl);
  WatchlistInjection.registerPresentation(sl);
  PortfolioInjection.registerPresentation(sl);
  TradingInjection.registerPresentation(sl);
}
