import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/tick_rate.dart';
import '../bloc/market_bloc.dart';

/// Debug control for the mock feed's tick rate.
class TickRateSheet extends StatelessWidget {
  const TickRateSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => BlocProvider.value(
          value: context.read<MarketBloc>(),
          child: const TickRateSheet(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<MarketBloc, MarketState>(
      buildWhen: (a, b) =>
          a.ticksPerSecondPerStock != b.ticksPerSecondPerStock ||
          a.isLive != b.isLive,
      builder: (context, state) {
        final overall = state.ticksPerSecondPerStock * state.stocks.length;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Feed tick rate', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                '${state.ticksPerSecondPerStock} ticks/sec per stock '
                '≈ $overall ticks/sec overall',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final rate in TickRate.supported)
                    ChoiceChip(
                      label: Text('$rate/s'),
                      selected: rate == state.ticksPerSecondPerStock,
                      onSelected: (_) => context
                          .read<MarketBloc>()
                          .add(MarketTickRateChanged(rate)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Feed running'),
                value: state.isLive,
                onChanged: (on) => context
                    .read<MarketBloc>()
                    .add(on ? const MarketStarted() : const MarketPaused()),
              ),
            ],
          ),
        );
      },
    );
  }
}
