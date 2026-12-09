import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../bloc/market_bloc.dart';

/// Debug control for the mock feed's tick rate.
class TickRateSheet extends StatelessWidget {
  const TickRateSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const TickRateSheet(),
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
          padding: const EdgeInsets.fromLTRB(
            AppDimens.space16,
            0,
            AppDimens.space16,
            AppDimens.space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.feedTickRateTitle,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppDimens.space4),
              Text(
                AppStrings.tickRateSummary(
                  state.ticksPerSecondPerStock,
                  overall,
                ),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppDimens.space16),
              Wrap(
                spacing: AppDimens.space8,
                runSpacing: AppDimens.space8,
                children: [
                  for (final rate in AppConfig.supportedTickRates)
                    ChoiceChip(
                      label: Text(AppStrings.tickRateChip(rate)),
                      selected: rate == state.ticksPerSecondPerStock,
                      onSelected: (_) => context.read<MarketBloc>().add(
                        MarketTickRateChanged(rate),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppDimens.space16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(AppStrings.feedRunning),
                value: state.isLive,
                onChanged: (on) => context.read<MarketBloc>().add(
                  on ? const MarketStarted() : const MarketPaused(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
