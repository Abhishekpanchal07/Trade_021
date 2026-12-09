import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trade_021/core/di/injection_container.dart';
import 'package:trade_021/core/storage/hive_storage.dart';
import 'package:trade_021/core/utils/id_generator.dart';
import 'package:trade_021/features/market/data/datasources/market_settings_local_data_source.dart';
import 'package:trade_021/features/market/data/datasources/mock_market_feed.dart';
import 'package:trade_021/features/market/domain/repositories/market_repository.dart';
import 'package:trade_021/features/market/presentation/bloc/market_bloc.dart';
import 'package:trade_021/features/portfolio/domain/repositories/holdings_repository.dart';
import 'package:trade_021/features/portfolio/presentation/bloc/holdings_cubit.dart';
import 'package:trade_021/features/portfolio/presentation/bloc/holdings_sort_cubit.dart';
import 'package:trade_021/features/trading/domain/entities/order.dart';
import 'package:trade_021/features/trading/domain/repositories/order_repository.dart';
import 'package:trade_021/features/trading/domain/repositories/wallet_repository.dart';
import 'package:trade_021/features/trading/domain/usecases/place_order.dart';
import 'package:trade_021/features/trading/presentation/bloc/order_ticket_cubit.dart';
import 'package:trade_021/features/trading/presentation/bloc/orders_cubit.dart';
import 'package:trade_021/features/trading/presentation/bloc/wallet_cubit.dart';
import 'package:trade_021/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trade_021/features/watchlist/presentation/bloc/watchlist_bloc.dart';

void main() {
  late Directory dir;

  setUp(() async {
    await sl.reset();
    dir = await Directory.systemTemp.createTemp('trade_021_di');
    registerCore(storage: await HiveStorage.open(path: dir.path));
    registerData();
    registerDomainAndPresentation();
  });

  tearDown(() async {
    await sl.reset(); // runs dispose callbacks (feed, Hive)
    await dir.delete(recursive: true);
  });

  test('every binding is registered and resolves', () async {
    // Core + data: singletons resolve to the same instance.
    expect(sl<IdGenerator>(), same(sl<IdGenerator>()));
    expect(sl<MarketSettingsLocalDataSource>(), isNotNull);
    expect(sl<MockMarketFeed>(), isNotNull);
    expect(sl<MarketRepository>(), same(sl<MarketRepository>()));
    expect(sl<WatchlistRepository>(), isNotNull);
    expect(sl<HoldingsRepository>(), isNotNull);
    expect(sl<WalletRepository>(), isNotNull);
    expect(sl<OrderRepository>(), isNotNull);

    // Domain: one shared PlaceOrder (its serial executor must be shared).
    expect(sl<PlaceOrder>(), same(sl<PlaceOrder>()));

    // Presentation: factories give a new instance each time.
    final blocs = [
      sl<MarketBloc>(),
      sl<WatchlistBloc>(),
      sl<HoldingsCubit>(),
      sl<HoldingsSortCubit>(),
      sl<WalletCubit>(),
      sl<OrdersCubit>(),
    ];
    expect(sl<MarketBloc>(), isNot(same(blocs.first)));

    final ticket =
        sl<OrderTicketCubit>(param1: 'INFY', param2: OrderSide.sell);
    expect(ticket.state.symbol, 'INFY');
    expect(ticket.state.side, OrderSide.sell);

    for (final b in [...blocs, ticket]) {
      await b.close();
    }
  });
}
