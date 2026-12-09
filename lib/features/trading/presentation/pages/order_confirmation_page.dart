import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/entities/order.dart';
import '../bloc/orders_cubit.dart';

/// Shown after an order fills.
///
/// Receives only the order id (via the route) and looks the order up in the
/// history, so the route is a plain URL that also works for deep links.
class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final order = context.select(
      (OrdersCubit c) => c.state.where((o) => o.id == orderId).firstOrNull,
    );

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(AppStrings.orderExecuted),
      ),
      body: order == null
          ? const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: AppStrings.orderNotFound,
            )
          : _OrderDetails(order: order),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.space16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimens.primaryButtonVerticalPadding,
                ),
              ),
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(RoutePaths.watchlist),
              child: const Text(AppStrings.done),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderDetails extends StatelessWidget {
  const _OrderDetails({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final sideColor = order.side == OrderSide.buy ? colors.up : colors.down;
    final realized = order.realizedPnl;

    return ListView(
      padding: const EdgeInsets.all(AppDimens.space24),
      children: [
        Icon(
          Icons.check_circle,
          size: AppDimens.iconConfirmation,
          color: sideColor,
        ),
        const SizedBox(height: AppDimens.space12),
        Text(
          AppStrings.orderHeadline(
            order.side.label,
            Formatters.quantity(order.quantity),
            order.symbol,
          ),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: AppDimens.space4),
        Text(
          AppStrings.filledAt(Formatters.rupees(order.price)),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: AppDimens.space24),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space16,
              vertical: AppDimens.space8,
            ),
            child: Column(
              children: [
                _Row(AppStrings.orderValue, Formatters.rupees(order.value)),
                _Row(AppStrings.price, Formatters.rupees(order.price)),
                _Row(AppStrings.quantity, Formatters.quantity(order.quantity)),
                if (realized != null)
                  _Row(
                    AppStrings.realisedPnl,
                    Formatters.signedRupees(realized),
                    color: colors.forSign(realized.paise.sign),
                  ),
                _Row(
                  AppStrings.balanceAfter,
                  Formatters.rupees(order.balanceAfter),
                ),
                _Row(AppStrings.time, Formatters.dateTime(order.executedAt)),
                _Row(AppStrings.orderId, _shortId(order.id)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

String _shortId(String id) =>
    (id.length > AppDimens.shortIdLength
            ? id.substring(0, AppDimens.shortIdLength)
            : id)
        .toUpperCase();

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimens.space6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(
            value,
            style: numericStyle(
              context,
              base: theme.textTheme.bodyMedium,
            ).copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
