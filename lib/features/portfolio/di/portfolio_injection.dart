import 'package:get_it/get_it.dart';

import '../../../core/storage/hive_storage.dart';
import '../data/repositories/holdings_repository_impl.dart';
import '../domain/repositories/holdings_repository.dart';
import '../presentation/bloc/holdings_cubit.dart';
import '../presentation/bloc/holdings_sort_cubit.dart';

/// Portfolio (holdings) feature bindings.
abstract final class PortfolioInjection {
  static void registerData(GetIt sl) {
    sl.registerLazySingleton<HoldingsRepository>(
      () => HoldingsRepositoryImpl(sl<HiveStorage>().holdings),
    );
  }

  static void registerPresentation(GetIt sl) {
    sl
      ..registerFactory<HoldingsCubit>(() => HoldingsCubit(sl()))
      // Per-screen: a fresh sort state each time the Holdings tab mounts.
      ..registerFactory<HoldingsSortCubit>(HoldingsSortCubit.new);
  }
}
