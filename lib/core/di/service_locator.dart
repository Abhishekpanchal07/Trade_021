import 'package:get_it/get_it.dart';

/// Global service locator. Registrations live in `app/di/injection.dart`
/// (the composition root); everything else only *resolves* from here, and
/// only at the edges (BlocProvider `create`, route builders).
final GetIt sl = GetIt.instance;
