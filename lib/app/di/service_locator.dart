import 'package:get_it/get_it.dart';
import '../../core/services/database_service.dart';
import '../../core/services/ml_service.dart';
import '../../core/services/auth_service.dart';

final GetIt getIt = GetIt.instance;

Future<void> setupServiceLocator() async {
  getIt.registerLazySingleton<DatabaseService>(() => DatabaseService());
  getIt.registerLazySingleton<MLService>(() => MLService());
  getIt.registerLazySingleton<AuthService>(() => AuthService());

  await getIt<DatabaseService>().init();
}