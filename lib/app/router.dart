import 'package:material_ui/material_ui.dart';

import '../core/navigation/routes.dart';
import '../core/widgets/empty_state.dart';
import '../features/trading/domain/entities/order.dart';
import '../features/trading/presentation/pages/order_confirmation_page.dart';
import '../features/trading/presentation/pages/order_ticket_page.dart';

/// Named-route table. Bad or missing arguments show an error page instead of
/// crashing.
abstract final class AppRouter {
  static Route<void> onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    final Widget page = switch (settings.name) {
      Routes.orderTicket when args is OrderTicketArgs =>
        OrderTicketPage(args: args),
      Routes.orderConfirmation when args is Order =>
        OrderConfirmationPage(order: args),
      _ => const _RouteErrorPage(),
    };
    return MaterialPageRoute<void>(builder: (_) => page, settings: settings);
  }
}

class _RouteErrorPage extends StatelessWidget {
  const _RouteErrorPage();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.link_off,
          title: 'Page not found',
        ),
      );
}
