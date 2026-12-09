import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/entities/order.dart';
import '../bloc/orders_cubit.dart';
import '../bloc/wallet_cubit.dart';

/// Wallet balance and executed order history.
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: Column(
        children: [
          const _WalletHeader(),
          const Divider(height: 1),
          Expanded(
            child: BlocBuilder<OrdersCubit, List<Order>>(
              builder: (context, orders) {
                if (orders.isEmpty) {
                  return const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders yet',
                    message: 'Orders you place from the ticket appear here.',
                  );
                }
                return ListView.separated(
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) =>
                      _OrderRow(key: ValueKey(orders[i].id), order: orders[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletHeader extends StatelessWidget {
  const _WalletHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final balance = context.watch<WalletCubit>().state;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.account_balance_wallet_outlined,
              color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Available balance',
                style: theme.textTheme.bodyMedium),
          ),
          Text(
            Formatters.rupees(balance),
            style: numericStyle(context, base: theme.textTheme.titleLarge)
                .copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final sideColor = order.side == OrderSide.buy ? colors.up : colors.down;
    final Money? realized = order.realizedPnl;
    final small = numericStyle(context, base: theme.textTheme.bodySmall);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 2),
            decoration: BoxDecoration(
              color: sideColor.withAlpha(30),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(order.side.label,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: sideColor, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.symbol,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600)),
                Text(
                  '${Formatters.quantity(order.quantity)} × '
                  '${Formatters.rupees(order.price)} · '
                  '${Formatters.dateTime(order.executedAt)}',
                  style: small,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Formatters.rupees(order.value),
                  style: numericStyle(context,
                      base: theme.textTheme.bodyMedium)),
              if (realized != null)
                Text(
                  'P&L ${Formatters.signedRupees(realized)}',
                  style: small.copyWith(
                      color: colors.forSign(realized.paise.sign)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
