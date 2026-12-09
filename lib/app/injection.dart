import 'package:uuid/uuid.dart';

import '../core/storage/hive_storage.dart';
import '../features/market/data/datasources/market_settings_local_data_source.dart';
import '../features/market/data/datasources/mock_market_feed.dart';
import '../features/market/data/datasources/stock_catalog.dart';
import '../features/market/data/repositories/market_repository_impl.dart';
import '../features/market/domain/repositories/market_repository.dart';
import '../features/portfolio/data/repositories/holdings_repository_impl.dart';
import '../features/portfolio/domain/repositories/holdings_repository.dart';
import '../features/trading/data/repositories/order_repository_impl.dart';
import '../features/trading/data/repositories/wallet_repository_impl.dart';
import '../features/trading/domain/repositories/order_repository.dart';
import '../features/trading/domain/repositories/wallet_repository.dart';
import '../features/trading/domain/usecases/place_order.dart';
import '../features/watchlist/data/repositories/watchlist_repository_impl.dart';
import '../features/watchlist/domain/repositories/watchlist_repository.dart';

/// Composition root: the only place that knows concrete implementations.
class AppDependencies {
  AppDependencies({
    required this.market,
    required this.wallet,
    required this.holdings,
    required this.orders,
    required this.watchlists,
    required this.placeOrder,
    required this.newId,
  });

  final MarketRepository market;
  final WalletRepository wallet;
  final HoldingsRepository holdings;
  final OrderRepository orders;
  final WatchlistRepository watchlists;
  final PlaceOrder placeOrder;
  final String Function() newId;

  Set<String> get knownSymbols => {for (final s in market.stocks) s.symbol};

  static Future<AppDependencies> create() async {
    final storage = await HiveStorage.open();
    const uuid = Uuid();
    String newId() => uuid.v4();

    final stocks = StockCatalog.all;
    final market = MarketRepositoryImpl(
      feed: MockMarketFeed(stocks: stocks),
      stocks: stocks,
      settings: MarketSettingsLocalDataSource(storage.settings),
    );
    final wallet = WalletRepositoryImpl(storage.wallet);
    final holdings = HoldingsRepositoryImpl(storage.holdings);
    final orders = OrderRepositoryImpl(storage.orders);

    return AppDependencies(
      market: market,
      wallet: wallet,
      holdings: holdings,
      orders: orders,
      watchlists: WatchlistRepositoryImpl(
        box: storage.watchlists,
        settings: storage.settings,
        knownSymbols: {for (final s in stocks) s.symbol},
        newId: newId,
      ),
      placeOrder: PlaceOrder(
        market: market,
        wallet: wallet,
        holdings: holdings,
        orders: orders,
        newId: newId,
      ),
      newId: newId,
    );
  }
}
