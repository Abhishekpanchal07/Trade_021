import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/money/money.dart';
import '../../../../core/router/app_navigation.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../market/presentation/widgets/quote_figures.dart';
import '../../domain/entities/order.dart';
import '../bloc/order_ticket_cubit.dart';

/// Simulated market order ticket for a single stock.
class OrderTicketPage extends StatelessWidget {
  const OrderTicketPage({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  final String symbol;
  final OrderSide initialSide;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<OrderTicketCubit>(param1: symbol, param2: initialSide),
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
        appBar: AppBar(title: const Text(AppStrings.orderTitle)),
        body: EmptyState(
          icon: Icons.error_outline,
          title: AppStrings.unknownStockTitle(symbol),
          message: AppStrings.instrumentUnavailable,
        ),
      );
    }

    return BlocListener<OrderTicketCubit, OrderTicketState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        final order = state.placedOrder;
        if (state.status == TicketStatus.success && order != null) {
          context.showOrderConfirmation(order.id);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(symbol)),
        // Tapping outside the field or scrolling closes the keyboard. Neither
        // (nor the keyboard's done key) ever submits: only the button does.
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppDimens.space16),
            children: [
              const _QuoteHeader(),
              const SizedBox(height: AppDimens.space16),
              const _SideSelector(),
              const SizedBox(height: AppDimens.space16),
              _QuantityField(controller: _quantity, onSet: _setQuantity),
              const SizedBox(height: AppDimens.space16),
              const _OrderSummary(),
              const SizedBox(height: AppDimens.space8),
              Text(
                AppStrings.marketOrderNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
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
        padding: const EdgeInsets.all(AppDimens.space16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                LtpText(quote: quote, style: theme.textTheme.headlineSmall),
                Padding(
                  padding: const EdgeInsets.only(right: AppDimens.space6),
                  child: SignedChangeText.forQuote(
                    quote,
                    style: theme.textTheme.bodyMedium,
                  ),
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
    final sideColor = side == OrderSide.buy ? colors.up : colors.down;
    return SegmentedButton<OrderSide>(
      segments: const [
        ButtonSegment(value: OrderSide.buy, label: Text(AppStrings.buy)),
        ButtonSegment(value: OrderSide.sell, label: Text(AppStrings.sell)),
      ],
      selected: {side},
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: sideColor.withAlpha(AppColors.sideTintAlpha),
        selectedForegroundColor: sideColor,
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
      // Whole shares only: the keyboard offers digits and the formatter
      // drops anything else (letters, '-', '.', ',', spaces, pasted text).
      keyboardType: const TextInputType.numberWithOptions(
        signed: false,
        decimal: false,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(AppDimens.quantityInputMaxLength),
      ],
      textInputAction: TextInputAction.done,
      style: numericStyle(context),
      decoration: InputDecoration(
        labelText: AppStrings.quantityLabel,
        errorText: error,
        errorMaxLines: AppDimens.errorMaxLines,
        helperText: AppStrings.maxQuantityHelper(Formatters.quantity(max)),
        prefixIcon: IconButton(
          tooltip: AppStrings.decrease,
          icon: const Icon(Icons.remove),
          onPressed: enabled && quantity > 1 ? () => onSet(quantity - 1) : null,
        ),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: AppStrings.increase,
              icon: const Icon(Icons.add),
              onPressed: enabled ? () => onSet(quantity + 1) : null,
            ),
            TextButton(
              onPressed: enabled && max > 0 ? () => onSet(max) : null,
              child: const Text(AppStrings.max),
            ),
          ],
        ),
      ),
      onChanged: context.read<OrderTicketCubit>().quantityChanged,
      // The keyboard's done/✓ key only closes the keyboard; placing an order
      // always requires tapping the BUY/SELL button.
      onSubmitted: (_) => FocusScope.of(context).unfocus(),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OrderTicketCubit>().state;
    final isBuy = state.side == OrderSide.buy;
    String money(Money? m) =>
        m == null ? AppStrings.placeholder : Formatters.rupees(m);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space16,
          vertical: AppDimens.space8,
        ),
        child: Column(
          children: [
            _SummaryRow(AppStrings.marketPriceLtp, money(state.ltp)),
            _SummaryRow(
              AppStrings.orderValue,
              money(state.orderValue),
              emphasize: true,
            ),
            const Divider(),
            _SummaryRow(AppStrings.availableBalance, money(state.balance)),
            _SummaryRow(
              AppStrings.sharesHeld,
              Formatters.quantity(state.heldQuantity),
            ),
            _SummaryRow(
              isBuy ? AppStrings.balanceAfterBuy : AppStrings.balanceAfterSell,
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
      padding: const EdgeInsets.symmetric(vertical: AppDimens.space6),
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
        : AppStrings.submitLabel(side.label, Formatters.quantity(qty));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimens.space16,
          AppDimens.space8,
          AppDimens.space16,
          AppDimens.space12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppDimens.space8),
                child: Text(
                  error,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppDimens.primaryButtonVerticalPadding,
                  ),
                ),
                onPressed: canSubmit
                    ? () => context.read<OrderTicketCubit>().submit()
                    : null,
                // The label keeps its space while submitting so the button's
                // padding-derived height never jumps.
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Visibility(
                      visible: !submitting,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: Text(label),
                    ),
                    if (submitting)
                      const SizedBox.square(
                        dimension: AppDimens.iconProgress,
                        child: CircularProgressIndicator(
                          strokeWidth: AppDimens.progressStroke,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
