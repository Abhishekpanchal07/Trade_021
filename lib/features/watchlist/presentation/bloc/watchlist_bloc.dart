import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/watchlist.dart';
import '../../domain/repositories/watchlist_repository.dart';
import '../../domain/services/watchlist_rules.dart';

part 'watchlist_event.dart';
part 'watchlist_state.dart';

/// Manages all watchlists.
///
/// Changes are applied to state optimistically (so drag-reorder never
/// flickers) and then persisted. If persistence fails, state is reloaded from
/// storage, which is the source of truth, and an error message is shown.
class WatchlistBloc extends Bloc<WatchlistEvent, WatchlistState> {
  WatchlistBloc({
    required this._repository,
    required this._knownSymbols,
    required this._ids,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const WatchlistState()) {
    on<WatchlistStarted>(_onStarted);
    on<WatchlistCreated>(_onCreated);
    on<WatchlistRenamed>(_onRenamed);
    on<WatchlistDeleted>(_onDeleted);
    on<WatchlistSelected>(_onSelected);
    on<WatchlistSymbolAdded>(_onSymbolAdded);
    on<WatchlistSymbolRemoved>(_onSymbolRemoved);
    on<WatchlistSymbolMoved>(_onSymbolMoved);
  }

  final WatchlistRepository _repository;
  final Set<String> _knownSymbols;
  final IdGenerator _ids;
  final DateTime Function() _clock;

  Future<void> _onStarted(
    WatchlistStarted event,
    Emitter<WatchlistState> emit,
  ) async {
    try {
      final lists = await _repository.loadAll();
      final saved = _repository.selectedId;
      final selected = lists.any((w) => w.id == saved)
          ? saved
          : (lists.isEmpty ? null : lists.first.id);
      emit(
        WatchlistState(
          status: WatchlistStatus.ready,
          watchlists: lists,
          selectedId: selected,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(
        state
            .copyWith(status: WatchlistStatus.failure)
            .withMessage(AppStrings.loadWatchlistsFailed),
      );
    }
  }

  Future<void> _onCreated(
    WatchlistCreated event,
    Emitter<WatchlistState> emit,
  ) async {
    await _run(emit, () async {
      WatchlistRules.ensureCanCreate(state.watchlists);
      final name = WatchlistRules.validateName(event.name, state.watchlists);
      final created = Watchlist(
        id: _ids.next(),
        name: name,
        symbols: const [],
        createdAt: _clock(),
      );
      emit(
        state.copyWith(
          watchlists: [...state.watchlists, created],
          selectedId: created.id,
        ),
      );
      await _repository.save(created);
      await _repository.setSelectedId(created.id);
    });
  }

  Future<void> _onRenamed(
    WatchlistRenamed event,
    Emitter<WatchlistState> emit,
  ) async {
    await _run(emit, () async {
      final current = _require(event.id);
      final name = WatchlistRules.validateName(
        event.name,
        state.watchlists,
        excludingId: event.id,
      );
      if (name == current.name) return;
      await _replace(emit, current.renamed(name));
    });
  }

  Future<void> _onDeleted(
    WatchlistDeleted event,
    Emitter<WatchlistState> emit,
  ) async {
    await _run(emit, () async {
      final index = state.watchlists.indexWhere((w) => w.id == event.id);
      if (index < 0) return;
      final remaining = [...state.watchlists]..removeAt(index);
      String? nextSelected = state.selectedId;
      if (nextSelected == event.id) {
        nextSelected = remaining.isEmpty
            ? null
            : remaining[index.clamp(0, remaining.length - 1)].id;
      }
      emit(
        state.copyWith(
          watchlists: remaining,
          selectedId: nextSelected,
          clearSelected: nextSelected == null,
        ),
      );
      await _repository.delete(event.id);
      await _repository.setSelectedId(nextSelected);
    });
  }

  Future<void> _onSelected(
    WatchlistSelected event,
    Emitter<WatchlistState> emit,
  ) async {
    if (state.byId(event.id) == null || state.selectedId == event.id) return;
    emit(state.copyWith(selectedId: event.id));
    // Selection is a convenience; a failed write is not worth an error.
    try {
      await _repository.setSelectedId(event.id);
    } on Failure catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }

  Future<void> _onSymbolAdded(
    WatchlistSymbolAdded event,
    Emitter<WatchlistState> emit,
  ) async {
    await _run(emit, () async {
      if (!_knownSymbols.contains(event.symbol)) {
        throw NotFoundFailure(AppStrings.unknownStock(event.symbol));
      }
      final current = _require(event.watchlistId);
      if (current.contains(event.symbol)) return;
      await _replace(
        emit,
        current.withSymbol(event.symbol, index: event.index),
      );
    });
  }

  Future<void> _onSymbolRemoved(
    WatchlistSymbolRemoved event,
    Emitter<WatchlistState> emit,
  ) async {
    await _run(emit, () async {
      final current = _require(event.watchlistId);
      if (!current.contains(event.symbol)) return;
      await _replace(emit, current.withoutSymbol(event.symbol));
    });
  }

  Future<void> _onSymbolMoved(
    WatchlistSymbolMoved event,
    Emitter<WatchlistState> emit,
  ) async {
    await _run(emit, () async {
      final current = _require(event.watchlistId);
      if (event.oldIndex == event.newIndex) return;
      await _replace(emit, current.moved(event.oldIndex, event.newIndex));
    });
  }

  Watchlist _require(String id) =>
      state.byId(id) ??
      (throw const NotFoundFailure(AppStrings.watchlistNotFound));

  /// Emits [updated] in place of the watchlist with the same id, then saves.
  Future<void> _replace(Emitter<WatchlistState> emit, Watchlist updated) async {
    emit(
      state.copyWith(
        watchlists: [
          for (final w in state.watchlists) w.id == updated.id ? updated : w,
        ],
      ),
    );
    await _repository.save(updated);
  }

  /// Runs a mutation; validation failures become a message, storage failures
  /// additionally resync state from disk.
  Future<void> _run(
    Emitter<WatchlistState> emit,
    Future<void> Function() body,
  ) async {
    try {
      await body();
    } on Failure catch (f) {
      emit(state.withMessage(f.message));
      if (f is StorageFailure) await _resync(emit);
    }
  }

  Future<void> _resync(Emitter<WatchlistState> emit) async {
    try {
      final lists = await _repository.loadAll();
      final selected = lists.any((w) => w.id == state.selectedId)
          ? state.selectedId
          : null;
      emit(
        state.copyWith(
          watchlists: lists,
          selectedId: selected ?? (lists.isEmpty ? null : lists.first.id),
          clearSelected: selected == null && lists.isEmpty,
        ),
      );
    } catch (error, stackTrace) {
      // Keep the in-memory state; the user already saw the failure message.
      addError(error, stackTrace);
    }
  }
}
