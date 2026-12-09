import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/services/portfolio_calculator.dart';

/// Selected sort for the holdings list (default: P&L, high to low).
class HoldingsSortCubit extends Cubit<HoldingsSort> {
  HoldingsSortCubit() : super(HoldingsSort.initial);

  void select(HoldingsSortField field) => emit(state.select(field));
}
