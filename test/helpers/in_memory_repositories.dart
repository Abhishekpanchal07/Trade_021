import 'package:trade_021/core/money/money.dart';
import 'package:trade_021/core/utils/value_store.dart';
import 'package:trade_021/features/portfolio/domain/entities/holding.dart';
import 'package:trade_021/features/portfolio/domain/repositories/holdings_repository.dart';
import 'package:trade_021/features/trading/domain/entities/order.dart';
import 'package:trade_021/features/trading/domain/repositories/order_repository.dart';
import 'package:trade_021/features/trading/domain/repositories/wallet_repository.dart';
import 'package:trade_021/features/watchlist/domain/entities/watchlist.dart';
import 'package:trade_021/features/watchlist/domain/repositories/watchlist_repository.dart';

// In-memory repositories for widget tests (no file IO inside FakeAsync).

class InMemoryWalletRepository implements WalletRepository {
  InMemoryWalletRepository(Money initial) : _store = ValueStore(initial);
  final ValueStore<Money> _store;

  @override
  Money get balance => _store.value;
  @override
  Stream<Money> watch() => _store.watch();
  @override
  Future<void> setBalance(Money balance) async => _store.value = balance;
}

class InMemoryHoldingsRepository implements HoldingsRepository {
  final _store = ValueStore<Map<String, Holding>>(const {});

  @override
  Map<String, Holding> get holdings => _store.value;
  @override
  Holding? holdingFor(String symbol) => _store.value[symbol];
  @override
  Stream<Map<String, Holding>> watch() => _store.watch();
  @override
  Future<void> upsert(Holding h) async =>
      _store.value = {..._store.value, h.symbol: h};
  @override
  Future<void> remove(String symbol) async =>
      _store.value = {..._store.value}..remove(symbol);
}

class InMemoryOrderRepository implements OrderRepository {
  final _store = ValueStore<List<Order>>(const []);

  @override
  List<Order> get orders => _store.value;
  @override
  Stream<List<Order>> watch() => _store.watch();
  @override
  Future<void> add(Order order) async =>
      _store.value = [order, ..._store.value];
}

class InMemoryWatchlistRepository implements WatchlistRepository {
  InMemoryWatchlistRepository(List<Watchlist> initial)
    : _lists = {for (final w in initial) w.id: w};

  final Map<String, Watchlist> _lists;
  String? _selected;

  @override
  Future<List<Watchlist>> loadAll() async =>
      _lists.values.toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  @override
  Future<void> save(Watchlist w) async => _lists[w.id] = w;
  @override
  Future<void> delete(String id) async => _lists.remove(id);
  @override
  String? get selectedId => _selected;
  @override
  Future<void> setSelectedId(String? id) async => _selected = id;
}
