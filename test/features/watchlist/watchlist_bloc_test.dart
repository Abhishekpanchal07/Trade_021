import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:trade_021/core/constants/app_strings.dart';
import 'package:trade_021/features/market/data/datasources/stock_catalog.dart';
import 'package:trade_021/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trade_021/features/watchlist/presentation/bloc/watchlist_bloc.dart';

import '../../helpers/fakes.dart';

void main() {
  final hive = TestHive();
  final known = {for (final s in StockCatalog.all) s.symbol};
  late Box<dynamic> listsBox, settingsBox;
  final ids = FakeIdGenerator('w');

  WatchlistBloc buildBloc() => WatchlistBloc(
        repository: WatchlistRepositoryImpl(
          box: listsBox,
          settings: settingsBox,
          knownSymbols: known,
          ids: ids,
        ),
        knownSymbols: known,
        ids: ids,
      );

  /// Adds [event] and waits until the bloc has processed it and persisted.
  Future<WatchlistState> send(WatchlistBloc bloc, WatchlistEvent event) async {
    bloc.add(event);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return bloc.state;
  }

  Future<WatchlistBloc> restart(WatchlistBloc old) async {
    await old.close();
    listsBox = await hive.reopen(listsBox);
    settingsBox = await hive.reopen(settingsBox);
    final bloc = buildBloc();
    await send(bloc, const WatchlistStarted());
    return bloc;
  }

  setUp(() async {
    await hive.setUp();
    listsBox = await hive.box('lists');
    settingsBox = await hive.box('settings');
  });

  tearDown(hive.tearDown);

  test('first launch seeds a starter watchlist', () async {
    final bloc = buildBloc();
    final s = await send(bloc, const WatchlistStarted());
    expect(s.status, WatchlistStatus.ready);
    expect(s.watchlists.single.symbols, isNotEmpty);
    await bloc.close();
  });

  test('create, rename, add, reorder, remove persist across restart',
      () async {
    var bloc = buildBloc();
    await send(bloc, const WatchlistStarted());
    var s = await send(bloc, const WatchlistCreated('  Banks  '));
    final id = s.selectedId!;
    expect(s.selected!.name, 'Banks');

    await send(bloc, WatchlistSymbolAdded(id, 'SBIN'));
    await send(bloc, WatchlistSymbolAdded(id, 'AXISBANK'));
    await send(bloc, WatchlistSymbolAdded(id, 'ICICIBANK'));
    s = await send(bloc, WatchlistSymbolMoved(id, 2, 0));
    expect(s.byId(id)!.symbols, ['ICICIBANK', 'SBIN', 'AXISBANK']);

    await send(bloc, WatchlistSymbolRemoved(id, 'SBIN'));
    await send(bloc, WatchlistRenamed(id, 'PSU & Pvt Banks'));

    bloc = await restart(bloc);
    final restored = bloc.state.byId(id)!;
    expect(restored.name, 'PSU & Pvt Banks');
    expect(restored.symbols, ['ICICIBANK', 'AXISBANK']);
    expect(bloc.state.selectedId, id);
    await bloc.close();
  });

  test('duplicate and empty names are rejected with a message', () async {
    final bloc = buildBloc();
    await send(bloc, const WatchlistStarted());
    var s = await send(bloc, const WatchlistCreated('my watchlist'));
    expect(s.watchlists, hasLength(1));
    expect(s.message, contains('already exists'));

    s = await send(bloc, const WatchlistCreated('   '));
    expect(s.message, contains('empty'));

    s = await send(bloc, const WatchlistCreated('Tech 🚀'));
    expect(s.message, AppStrings.nameInvalidChars);
    expect(s.watchlists, hasLength(1));
    await bloc.close();
  });

  test('adding the same symbol twice or an unknown symbol is a no-op',
      () async {
    final bloc = buildBloc();
    var s = await send(bloc, const WatchlistStarted());
    final w = s.selected!;
    s = await send(bloc, WatchlistSymbolAdded(w.id, w.symbols.first));
    expect(s.byId(w.id)!.symbols, w.symbols);
    s = await send(bloc, WatchlistSymbolAdded(w.id, 'NOPE'));
    expect(s.byId(w.id)!.symbols, w.symbols);
    await bloc.close();
  });

  test('deleting all watchlists stays empty after restart', () async {
    var bloc = buildBloc();
    final s = await send(bloc, const WatchlistStarted());
    await send(bloc, WatchlistDeleted(s.selectedId!));
    expect(bloc.state.watchlists, isEmpty);
    expect(bloc.state.selected, isNull);

    bloc = await restart(bloc);
    expect(bloc.state.watchlists, isEmpty);
    await bloc.close();
  });
}
