import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/market/presentation/bloc/market_bloc.dart';
import '../features/portfolio/presentation/bloc/holdings_cubit.dart';
import '../features/trading/presentation/bloc/orders_cubit.dart';
import '../features/trading/presentation/bloc/wallet_cubit.dart';
import '../features/watchlist/presentation/bloc/watchlist_bloc.dart';
import 'home_shell.dart';
import 'injection.dart';
import 'router.dart';

class TradeApp extends StatelessWidget {
  const TradeApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: deps.market),
        RepositoryProvider.value(value: deps.wallet),
        RepositoryProvider.value(value: deps.holdings),
        RepositoryProvider.value(value: deps.orders),
        RepositoryProvider.value(value: deps.placeOrder),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            lazy: false,
            create: (_) => MarketBloc(deps.market)..add(const MarketStarted()),
          ),
          BlocProvider(
            create: (_) => WatchlistBloc(
              repository: deps.watchlists,
              knownSymbols: deps.knownSymbols,
              newId: deps.newId,
            )..add(const WatchlistStarted()),
          ),
          BlocProvider(create: (_) => HoldingsCubit(deps.holdings)),
          BlocProvider(create: (_) => WalletCubit(deps.wallet)),
          BlocProvider(create: (_) => OrdersCubit(deps.orders)),
        ],
        child: _FeedLifecycle(
          child: MaterialApp(
            title: 'Trade 021',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            home: const HomeShell(),
            onGenerateRoute: AppRouter.onGenerateRoute,
          ),
        ),
      ),
    );
  }
}

/// Pauses the feed while the app is backgrounded (no point burning CPU on
/// invisible ticks) and resumes it, re-syncing the snapshot, on return.
class _FeedLifecycle extends StatefulWidget {
  const _FeedLifecycle({required this.child});

  final Widget child;

  @override
  State<_FeedLifecycle> createState() => _FeedLifecycleState();
}

class _FeedLifecycleState extends State<_FeedLifecycle> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    final market = context.read<MarketBloc>();
    _listener = AppLifecycleListener(
      onHide: () => market.add(const MarketPaused()),
      onShow: () => market.add(const MarketStarted()),
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
