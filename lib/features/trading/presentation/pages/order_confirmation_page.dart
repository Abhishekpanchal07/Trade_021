import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/order.dart';

/// Shown after an order fills.
class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final sideColor = order.side == OrderSide.buy ? colors.up : colors.down;
    final realized = order.realizedPnl;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Order executed'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.check_circle, size: 64, color: sideColor),
          const SizedBox(height: 12),
          Text(
            '${order.side.label} ${Formatters.quantity(order.quantity)} '
            '${order.symbol}',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Filled at ${Formatters.rupees(order.price)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  _Row('Order value', Formatters.rupees(order.value)),
                  _Row('Price', Formatters.rupees(order.price)),
                  _Row('Quantity', Formatters.quantity(order.quantity)),
                  if (realized != null)
                    _Row('Realised P&L', Formatters.signedRupees(realized),
                        color: colors.forSign(realized.paise.sign)),
                  _Row('Balance after', Formatters.rupees(order.balanceAfter)),
                  _Row('Time', Formatters.dateTime(order.executedAt)),
                  _Row('Order ID', _shortId(order.id)),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ),
      ),
    );
  }
}

String _shortId(String id) =>
    (id.length > 8 ? id.substring(0, 8) : id).toUpperCase();

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value,
              style: numericStyle(context, base: theme.textTheme.bodyMedium)
                  .copyWith(color: color)),
        ],
      ),
    );
  }
}
