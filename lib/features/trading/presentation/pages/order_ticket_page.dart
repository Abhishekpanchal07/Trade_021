import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/navigation/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../market/domain/repositories/market_repository.dart';
import '../../../market/presentation/widgets/quote_figures.dart';
import '../../../portfolio/domain/repositories/holdings_repository.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../domain/usecases/place_order.dart';
import '../bloc/order_ticket_cubit.dart';

/// Simulated market order ticket for a single stock.
class OrderTicketPage extends StatelessWidget {
  const OrderTicketPage({super.key, required this.args});

  final OrderTicketArgs args;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => OrderTicketCubit(
        symbol: args.symbol,
        initialSide:
            args.side == OrderSideArg.sell ? OrderSide.sell : OrderSide.buy,
        market: context.read<MarketRepository>(),
        wallet: context.read<WalletRepository>(),
        holdings: context.read<HoldingsRepository>(),
        placeOrder: context.read<PlaceOrder>(),
      ),
      child: const _OrderTicketView(),
    );
  }
}

class _OrderTicketView extends StatefulWidget {
  const _OrderTicketView();

  @override
  State<_OrderTicketView> createState() => _OrderTicketViewState();
}

class _OrderTicketViewState extends State<_OrderTicketView> {
  final _quantity = TextEditingController();

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _setQuantity(int value) {
    final text = value <= 0 ? '' : '$value';
    _quantity.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    context.read<OrderTicketCubit>().quantityChanged(text);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrderTicketCubit>();
    final known = context.select((OrderTicketCubit c) => c.state.isKnownSymbol);
    final symbol = cubit.state.symbol;

    if (!known) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order')),
        body: EmptyState(
          icon: Icons.error_outline,
          title: 'Unknown stock "$symbol"',
          message: 'This instrument is not available for trading.',
        ),
      );
    }

    return BlocListener<OrderTicketCubit, OrderTicketState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == TicketStatus.success && state.placedOrder != null) {
          Navigator.of(context).pushReplacementNamed(
            Routes.orderConfirmation,
            arguments: state.placedOrder,
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(symbol)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _QuoteHeader(),
            const SizedBox(height: 16),
            const _SideSelector(),
            const SizedBox(height: 16),
            _QuantityField(controller: _quantity, onSet: _setQuantity),
            const SizedBox(height: 16),
            const _OrderSummary(),
            const SizedBox(height: 8),
            Text(
              'Market order · fills at the live price at the moment you submit.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        bottomNavigationBar: const _SubmitBar(),
      ),
    );
  }
}

class _QuoteHeader extends StatelessWidget {
  const _QuoteHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = context.read<OrderTicketCubit>().state.stockName!;
    final quote = context.select((OrderTicketCubit c) => c.state.quote);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Text(name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                LtpText(quote: quote, style: theme.textTheme.headlineSmall),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: SignedChangeText.forQuote(quote,
                      style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SideSelector extends StatelessWidget {
  const _SideSelector();

  @override
  Widget build(BuildContext context) {
    final side = context.select((OrderTicketCubit c) => c.state.side);
    final colors = MarketColors.of(context);
    return SegmentedButton<OrderSide>(
      segments: const [
        ButtonSegment(value: OrderSide.buy, label: Text('BUY')),
        ButtonSegment(value: OrderSide.sell, label: Text('SELL')),
      ],
      selected: {side},
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor:
            (side == OrderSide.buy ? colors.up : colors.down).withAlpha(40),
        selectedForegroundColor:
            side == OrderSide.buy ? colors.up : colors.down,
      ),
      onSelectionChanged: (s) =>
          context.read<OrderTicketCubit>().sideChanged(s.first),
    );
  }
}

class _QuantityField extends StatelessWidget {
  const _QuantityField({required this.controller, required this.onSet});

  final TextEditingController controller;
  final ValueChanged<int> onSet;

  @override
  Widget build(BuildContext context) {
    final (error, quantity, max, enabled) = context.select(
      (OrderTicketCubit c) => (
        c.state.quantityError,
        c.state.quantity ?? 0,
        c.state.maxQuantity,
        c.state.status == TicketStatus.editing,
      ),
    );
    return TextField(
      controller: controller,
      enabled: enabled,
      autofocus: true,
      keyboardType: TextInputType.number,
      // Deliberately permissive: we accept '-', '.' etc. so we can explain
      // *why* the input is invalid instead of silently swallowing keys.
      inputFormatters: [LengthLimitingTextInputFormatter(12)],
      style: numericStyle(context),
      decoration: InputDecoration(
        labelText: 'Quantity (shares)',
        errorText: error,
        errorMaxLines: 2,
        helperText: 'Max ${Formatters.quantity(max)}',
        prefixIcon: IconButton(
          tooltip: 'Decrease',
          icon: const Icon(Icons.remove),
          onPressed: enabled && quantity > 1 ? () => onSet(quantity - 1) : null,
        ),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Increase',
              icon: const Icon(Icons.add),
              onPressed: enabled ? () => onSet(quantity + 1) : null,
            ),
            TextButton(
              onPressed: enabled && max > 0 ? () => onSet(max) : null,
              child: const Text('MAX'),
            ),
          ],
        ),
      ),
      onChanged: context.read<OrderTicketCubit>().quantityChanged,
      onSubmitted: (_) => context.read<OrderTicketCubit>().submit(),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OrderTicketCubit>().state;
    final isBuy = state.side == OrderSide.buy;
    String money(Money? m) => m == null ? '—' : Formatters.rupees(m);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            _SummaryRow('Market price (LTP)', money(state.ltp)),
            _SummaryRow(
              'Order value',
              money(state.orderValue),
              emphasize: true,
            ),
            const Divider(),
            _SummaryRow('Available balance', money(state.balance)),
            _SummaryRow('Shares held',
                Formatters.quantity(state.heldQuantity)),
            _SummaryRow(
              isBuy ? 'Balance after buy' : 'Balance after sell',
              money(state.projectedBalance),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value, {this.emphasize = false});

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasize
        ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)
        : theme.textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value, style: numericStyle(context, base: style)),
        ],
      ),
    );
  }
}

class _SubmitBar extends StatelessWidget {
  const _SubmitBar();

  @override
  Widget build(BuildContext context) {
    final (side, canSubmit, submitting, error, qty) = context.select(
      (OrderTicketCubit c) => (
        c.state.side,
        c.state.canSubmit,
        c.state.status == TicketStatus.submitting,
        c.state.submitError,
        c.state.quantity,
      ),
    );
    final colors = MarketColors.of(context);
    final color = side == OrderSide.buy ? colors.up : colors.down;
    final label = qty == null
        ? side.label
        : '${side.label} ${Formatters.quantity(qty)} @ MARKET';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  error,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: color),
                onPressed: canSubmit
                    ? () => context.read<OrderTicketCubit>().submit()
                    : null,
                child: submitting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(label),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
