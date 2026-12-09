import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/navigation/routes.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../market/domain/repositories/market_repository.dart';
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
              title: const Text('Watchlist'),
              actions: [
                if (selected != null)
                  IconButton(
                    tooltip: 'Add stocks',
                    icon: const Icon(Icons.playlist_add),
                    onPressed: () =>
                        StockPickerSheet.show(context, selected.id),
                  ),
                _WatchlistMenu(selected: selected, all: state.watchlists),
              ],
              bottom: state.watchlists.isEmpty
                  ? null
                  : PreferredSize(
                      preferredSize: const Size.fromHeight(48),
                      child: _WatchlistTabs(
                        watchlists: state.watchlists,
                        selectedId: selected?.id,
                      ),
                    ),
            ),
            body: switch (state.status) {
              WatchlistStatus.loading =>
                const Center(child: CircularProgressIndicator()),
              WatchlistStatus.failure => EmptyState(
                  icon: Icons.error_outline,
                  title: 'Could not load watchlists',
                  action: FilledButton(
                    onPressed: () => context
                        .read<WatchlistBloc>()
                        .add(const WatchlistStarted()),
                    child: const Text('Retry'),
                  ),
                ),
              WatchlistStatus.ready => selected == null
                  ? EmptyState(
                      icon: Icons.list_alt,
                      title: 'No watchlists',
                      message: 'Create a watchlist to track stocks.',
                      action: FilledButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('New watchlist'),
                        onPressed: () => _create(context, state.watchlists),
                      ),
                    )
                  : _WatchlistBody(watchlist: selected),
            },
          );
        },
      ),
    );
  }
}

Future<void> _create(BuildContext context, List<Watchlist> all) async {
  final bloc = context.read<WatchlistBloc>();
  final name = await WatchlistNameDialog.show(context,
      title: 'New watchlist', existing: all);
  if (name != null) bloc.add(WatchlistCreated(name));
}

class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({required this.watchlists, required this.selectedId});

  final List<Watchlist> watchlists;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          for (final w in watchlists) ...[
            ChoiceChip(
              label: Text('${w.name} (${w.symbols.length})'),
              selected: w.id == selectedId,
              onSelected: (_) =>
                  context.read<WatchlistBloc>().add(WatchlistSelected(w.id)),
            ),
            const SizedBox(width: 8),
          ],
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('New'),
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
            value: _MenuAction.create, child: Text('New watchlist')),
        if (selected != null) ...[
          const PopupMenuItem(value: _MenuAction.rename, child: Text('Rename')),
          const PopupMenuItem(value: _MenuAction.delete, child: Text('Delete')),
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
          title: 'Rename watchlist',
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
            title: Text('Delete "${current.name}"?'),
            content: Text(current.symbols.isEmpty
                ? 'This watchlist is empty.'
                : 'Its ${current.symbols.length} stock(s) will be removed '
                    'from this list. Holdings are not affected.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete'),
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
      ..showSnackBar(SnackBar(
        content: Text('$symbol removed from ${watchlist.name}'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () => bloc.add(
              WatchlistSymbolAdded(watchlist.id, symbol, index: index)),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    if (watchlist.symbols.isEmpty) {
      return EmptyState(
        icon: Icons.star_outline,
        title: '${watchlist.name} is empty',
        message: 'Add stocks to see their live prices here.',
        action: FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Add stocks'),
          onPressed: () => StockPickerSheet.show(context, watchlist.id),
        ),
      );
    }

    final market = context.read<MarketRepository>();
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: watchlist.symbols.length,
      onReorderItem: (oldIndex, newIndex) => context
          .read<WatchlistBloc>()
          .add(WatchlistSymbolMoved(watchlist.id, oldIndex, newIndex)),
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
            padding: const EdgeInsets.only(right: 20),
            child: Icon(Icons.delete_outline,
                color: Theme.of(context).colorScheme.onErrorContainer),
          ),
          onDismissed: (_) => _remove(context, symbol),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                  bottom:
                      BorderSide(color: Theme.of(context).dividerColor, width: 0.5)),
            ),
            child: StockQuoteRow(
              symbol: symbol,
              name: market.stockFor(symbol)?.name,
              onTap: () => context.openOrderTicket(symbol),
              trailing: ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.only(left: 8),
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
