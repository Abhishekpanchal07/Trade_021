import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/router/app_navigation.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../market/presentation/bloc/market_bloc.dart';
import '../../../market/presentation/widgets/stock_quote_row.dart';
import '../../domain/entities/watchlist.dart';
import '../bloc/watchlist_bloc.dart';
import '../widgets/stock_picker_sheet.dart';
import '../widgets/watchlist_name_dialog.dart';

class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<WatchlistBloc, WatchlistState>(
      listenWhen: (a, b) => a.messageId != b.messageId && b.message != null,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.message!))),
      child: BlocBuilder<WatchlistBloc, WatchlistState>(
        buildWhen: (a, b) =>
            a.status != b.status ||
            a.watchlists != b.watchlists ||
            a.selectedId != b.selectedId,
        builder: (context, state) {
          final selected = state.selected;
          return Scaffold(
            appBar: AppBar(
              title: const Text(AppStrings.watchlistTitle),
              actions: [
                if (selected != null)
                  IconButton(
                    tooltip: AppStrings.addStocks,
                    icon: const Icon(Icons.playlist_add),
                    onPressed: () =>
                        StockPickerSheet.show(context, selected.id),
                  ),
                _WatchlistMenu(selected: selected, all: state.watchlists),
              ],
            ),
            body: Column(
              children: [
                if (state.watchlists.isNotEmpty)
                  _WatchlistTabs(
                    watchlists: state.watchlists,
                    selectedId: selected?.id,
                  ),
                Expanded(child: _body(context, state, selected)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WatchlistState state,
    Watchlist? selected,
  ) {
    return switch (state.status) {
      WatchlistStatus.loading => const Center(
        child: CircularProgressIndicator(),
      ),
      WatchlistStatus.failure => EmptyState(
        icon: Icons.error_outline,
        title: AppStrings.loadWatchlistsFailed,
        action: FilledButton(
          onPressed: () =>
              context.read<WatchlistBloc>().add(const WatchlistStarted()),
          child: const Text(AppStrings.retry),
        ),
      ),
      WatchlistStatus.ready =>
        selected == null
            ? EmptyState(
                icon: Icons.list_alt,
                title: AppStrings.noWatchlists,
                message: AppStrings.noWatchlistsMessage,
                action: FilledButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text(AppStrings.newWatchlist),
                  onPressed: () => _create(context, state.watchlists),
                ),
              )
            : _WatchlistBody(watchlist: selected),
    };
  }
}

Future<void> _create(BuildContext context, List<Watchlist> all) async {
  final bloc = context.read<WatchlistBloc>();
  final name = await WatchlistNameDialog.show(
    context,
    title: AppStrings.newWatchlist,
    existing: all,
  );
  if (name != null) bloc.add(WatchlistCreated(name));
}

class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({required this.watchlists, required this.selectedId});

  final List<Watchlist> watchlists;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    // Sized by its chips + padding (no fixed height).
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space12,
        vertical: AppDimens.space6,
      ),
      child: Row(
        children: [
          for (final w in watchlists) ...[
            ChoiceChip(
              label: Text(AppStrings.watchlistChip(w.name, w.symbols.length)),
              selected: w.id == selectedId,
              onSelected: (_) =>
                  context.read<WatchlistBloc>().add(WatchlistSelected(w.id)),
            ),
            const SizedBox(width: AppDimens.space8),
          ],
          ActionChip(
            avatar: const Icon(Icons.add, size: AppDimens.iconChip),
            label: const Text(AppStrings.newChip),
            onPressed: () => _create(context, watchlists),
          ),
        ],
      ),
    );
  }
}

enum _MenuAction { create, rename, delete }

class _WatchlistMenu extends StatelessWidget {
  const _WatchlistMenu({required this.selected, required this.all});

  final Watchlist? selected;
  final List<Watchlist> all;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MenuAction>(
      onSelected: (action) => _handle(context, action),
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: _MenuAction.create,
          child: Text(AppStrings.newWatchlist),
        ),
        if (selected != null) ...[
          const PopupMenuItem(
            value: _MenuAction.rename,
            child: Text(AppStrings.rename),
          ),
          const PopupMenuItem(
            value: _MenuAction.delete,
            child: Text(AppStrings.delete),
          ),
        ],
      ],
    );
  }

  Future<void> _handle(BuildContext context, _MenuAction action) async {
    final bloc = context.read<WatchlistBloc>();
    final current = selected;
    switch (action) {
      case _MenuAction.create:
        await _create(context, all);
      case _MenuAction.rename:
        if (current == null) return;
        final name = await WatchlistNameDialog.show(
          context,
          title: AppStrings.renameWatchlist,
          existing: all,
          initialName: current.name,
          excludingId: current.id,
        );
        if (name != null) bloc.add(WatchlistRenamed(current.id, name));
      case _MenuAction.delete:
        if (current == null) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(AppStrings.deleteWatchlistTitle(current.name)),
            content: Text(
              current.symbols.isEmpty
                  ? AppStrings.emptyWatchlistOnDelete
                  : AppStrings.deleteWatchlistMessage(current.symbols.length),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text(AppStrings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(AppStrings.delete),
              ),
            ],
          ),
        );
        if (confirmed == true) bloc.add(WatchlistDeleted(current.id));
    }
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody({required this.watchlist});

  final Watchlist watchlist;

  void _remove(BuildContext context, String symbol) {
    final bloc = context.read<WatchlistBloc>();
    final index = watchlist.symbols.indexOf(symbol);
    bloc.add(WatchlistSymbolRemoved(watchlist.id, symbol));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(AppStrings.symbolRemoved(symbol, watchlist.name)),
          action: SnackBarAction(
            label: AppStrings.undo,
            onPressed: () => bloc.add(
              WatchlistSymbolAdded(watchlist.id, symbol, index: index),
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (watchlist.symbols.isEmpty) {
      return EmptyState(
        icon: Icons.star_outline,
        title: AppStrings.emptyWatchlistTitle(watchlist.name),
        message: AppStrings.emptyWatchlistMessage,
        action: FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text(AppStrings.addStocks),
          onPressed: () => StockPickerSheet.show(context, watchlist.id),
        ),
      );
    }

    final market = context.read<MarketBloc>().state;
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: watchlist.symbols.length,
      onReorderItem: (oldIndex, newIndex) => context.read<WatchlistBloc>().add(
        WatchlistSymbolMoved(watchlist.id, oldIndex, newIndex),
      ),
      itemBuilder: (context, index) {
        final symbol = watchlist.symbols[index];
        // Key by watchlist + symbol (never by index): the row's widget state
        // and its price subscription follow the stock when it moves.
        final key = ValueKey('${watchlist.id}/$symbol');
        return Dismissible(
          key: key,
          direction: DismissDirection.endToStart,
          background: Container(
            color: Theme.of(context).colorScheme.errorContainer,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: AppDimens.space20),
            child: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
          ),
          onDismissed: (_) => _remove(context, symbol),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: AppDimens.hairline,
                ),
              ),
            ),
            child: StockQuoteRow(
              symbol: symbol,
              name: market.stockFor(symbol)?.name,
              onTap: () => context.openOrderTicket(symbol),
              trailing: ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.only(left: AppDimens.space8),
                  child: Icon(Icons.drag_handle),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
