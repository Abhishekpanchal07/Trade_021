import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/constants.dart';
import '../core/di/injection_container.dart';
import '../core/theme/app_theme.dart';
import '../features/market/presentation/bloc/market_bloc.dart';
import '../features/portfolio/presentation/bloc/holdings_cubit.dart';
import '../features/trading/presentation/bloc/orders_cubit.dart';
import '../features/trading/presentation/bloc/wallet_cubit.dart';
import '../features/watchlist/presentation/bloc/watchlist_bloc.dart';
import 'router/app_router.dart';

class TradeApp extends StatefulWidget {
  const TradeApp({super.key, this.initialLocation = RoutePaths.watchlist});

  final String initialLocation;

  @override
  State<TradeApp> createState() => _TradeAppState();
}

class _TradeAppState extends State<TradeApp> {
  late final GoRouter _router = AppRouter.create(
    initialLocation: widget.initialLocation,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // App-wide blocs, resolved from get_it and owned (closed) by the tree.
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          lazy: false,
          create: (_) => sl<MarketBloc>()..add(const MarketStarted()),
        ),
        BlocProvider(
          create: (_) => sl<WatchlistBloc>()..add(const WatchlistStarted()),
        ),
        BlocProvider(create: (_) => sl<HoldingsCubit>()),
        BlocProvider(create: (_) => sl<WalletCubit>()),
        BlocProvider(create: (_) => sl<OrdersCubit>()),
      ],
      child: _FeedLifecycle(
        child: MaterialApp.router(
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          routerConfig: _router,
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
